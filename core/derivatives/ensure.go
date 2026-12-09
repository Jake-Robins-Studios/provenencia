// Package derivatives generates disposable File derivatives (thumbnails, etc.).
package derivatives

import (
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"log"
	"os"
	"strings"
	"sync"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/filederivatives"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/ingest"
	"github.com/Jake-Robins-Studios/provenencia/core/objectstore"
	"github.com/Jake-Robins-Studios/provenencia/core/raster"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"github.com/google/uuid"
)

// errDerivativeLinkExists is returned from the insert closure on a
// file_derivatives unique conflict. Commit looks the link up after that returns.
var errDerivativeLinkExists = errors.New("derivatives: derivative link already stored")

var ErrInvalid = apperr.New(apperr.CodeFileDerivativesInvalid, apperr.KindUser)

// ErrUnprocessable means the source image cannot be decoded safely
// (byte size or declared pixel dimensions over budget, or bytes that are
// not an allowlisted raster format). The File itself remains valid.
var ErrUnprocessable = apperr.New(apperr.CodeFileDerivativesUnprocessable, apperr.KindUser)

// refusals holds, for this process, the derivatives whose source bytes cannot
// be decoded, keyed by the source checksum and the derivative type. The bytes
// behind a checksum never change, so neither does the answer until the
// decoder does, which takes an app update. Only ErrUnprocessable is held: a
// corrupt or missing object is repaired by importing the file again.
var refusals sync.Map // refusalKey → struct{}

type refusalKey struct{ checksum, derivativeType string }

// refuse records that the derivative of checksum is unprocessable, logs why
// the first time, and returns ErrUnprocessable.
func refuse(checksum, derivativeType string, why error) error {
	if _, held := refusals.LoadOrStore(refusalKey{checksum, derivativeType}, struct{}{}); !held {
		log.Printf("provenencia: no %s for file %s: %v", derivativeType, checksum, why)
	}
	return ErrUnprocessable
}

// corruptObjects holds, for this process, the objects whose bytes did not
// match their checksum, keyed by checksum, each with the fs.FileInfo of the
// file that was hashed. The read and hash of up to raster.MaxDecodeBytes is the
// cost it spares: a held object is refused again while the file on disk is the
// same file (os.SameFile) with the same size and modification time. Any repair
// (an ingest's rename into place, a restore) changes that identity. Only a
// mismatch is held: an open error costs nothing and the researcher may fix it.
var corruptObjects sync.Map // checksum → fs.FileInfo

// corruptHeld reports whether the object of checksum is held as corrupt and st,
// the file now on disk, is still the file that was hashed. A held entry whose
// identity differs is dropped.
func corruptHeld(checksum string, st fs.FileInfo) bool {
	v, ok := corruptObjects.Load(checksum)
	if !ok {
		return false
	}
	held := v.(fs.FileInfo)
	if os.SameFile(held, st) && held.Size() == st.Size() && held.ModTime().Equal(st.ModTime()) {
		return true
	}
	corruptObjects.Delete(checksum)
	return false
}

// holdCorrupt records that the object of checksum, as st describes it, did not
// match its checksum, and logs it.
func holdCorrupt(checksum string, st fs.FileInfo) {
	corruptObjects.Store(checksum, st)
	log.Printf("provenencia: object for file %s does not match its checksum; not read again until it changes", checksum)
}

// ErrCorruptObject means the object-store bytes do not match the checksum
// recorded in the catalog, so they were refused before decode.
var ErrCorruptObject = apperr.New(apperr.CodeFileDerivativesCorruptObject, apperr.KindInternal)

// Spec describes one derivative to ensure. Type is the file_derivatives.derivative_type key
// (unique per source). Raster holds encode parameters; add Spec helpers (Medium, …) as needed.
type Spec struct {
	Type   string
	Raster raster.Options
}

// ThumbnailSpec is the default small preview: JPEG, longest edge ≤ 256.
func ThumbnailSpec() Spec {
	return Spec{
		Type: filederivatives.TypeThumbnail,
		Raster: raster.Options{
			MaxEdge: 256,
			Quality: raster.DefaultQuality,
		},
	}
}

// Result is the outcome of Ensure / EnsureThumbnail.
type Result struct {
	Link    filederivatives.Link
	Skipped bool // true when media type is not a supported raster image
}

// EnsureThumbnail creates or returns the default thumbnail derivative. Like
// Ensure it decodes inside the caller's catalog session, so it is for tests
// and fixtures only. See Ensure for the authorization contract on sourceFileID.
func EnsureThumbnail(c *database.Catalog, sourceFileID []byte) (Result, error) {
	return Ensure(c, sourceFileID, ThumbnailSpec())
}

// Job is the file work of one derivative that Plan found missing: the source
// File and its object, and the spec to make. Job.Stage does the decode and
// encode outside the catalog session; Commit stores the result inside it.
type Job struct {
	sourceFileID []byte
	spec         Spec
	rel          string // the source object's path
	checksum     string // the source File's checksum when planned
	staged       *ingest.Staged
}

// Plan is Ensure up to the decode. It returns a final Result and a nil Job
// when there is nothing to decode, or a Job whose Stage and Commit make the
// derivative. The order: a stored link is returned first, whatever the source
// row holds; with none, a missing source row is ErrInvalid, a media type that
// is not a supported raster is Skipped without error, and a source with no
// object path is ErrUnprocessable.
//
// Authorization: Plan trusts sourceFileID. Callers must first verify the
// requester may access that File (e.g. via its artifact/source chain).
func Plan(c *database.Catalog, sourceFileID []byte, spec Spec) (Result, *Job, error) {
	spec.Type = strings.TrimSpace(spec.Type)
	if len(sourceFileID) != 16 || spec.Type == "" ||
		spec.Raster.MaxEdge < 1 || spec.Raster.MaxEdge > raster.MaxEdgeLimit {
		return Result{}, nil, ErrInvalid
	}
	// A stored link is its own File and shows whatever the source row holds.
	if existing, err := filederivatives.Lookup(c, sourceFileID, spec.Type); err == nil {
		return Result{Link: existing}, nil, nil
	} else if !errors.Is(err, sql.ErrNoRows) {
		return Result{}, nil, err
	}

	src, err := files.Lookup(c, sourceFileID)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return Result{}, nil, ErrInvalid
		}
		return Result{}, nil, err
	}
	if !raster.Supported(src.MediaType) {
		return Result{Skipped: true}, nil, nil
	}

	if _, held := refusals.Load(refusalKey{src.ChecksumSHA256, spec.Type}); held {
		return Result{}, nil, ErrUnprocessable
	}
	if src.ByteSize > raster.MaxDecodeBytes {
		return Result{}, nil, refuse(src.ChecksumSHA256, spec.Type, raster.ErrTooLarge)
	}

	rel := files.ReadRelPath(src)
	if rel == "" {
		// A row whose type or checksum does not parse has no object path to read.
		return Result{}, nil, ErrUnprocessable
	}
	return Result{}, &Job{
		sourceFileID: append([]byte(nil), sourceFileID...),
		spec:         spec,
		rel:          rel,
		checksum:     src.ChecksumSHA256,
	}, nil
}

// Stage reads the source object (bounded and checksum-verified), decodes and
// encodes the derivative, and writes it to a temp file in the objects folder.
// It reads no catalog row, so it runs outside the catalog session. The stage
// is kept on the Job for Commit and returned so the caller can add it to its
// ingest.Stages.
func (j *Job) Stage(projectDir string) (*ingest.Staged, error) {
	derivedJPEG, err := generate(projectDir, j.rel, j.checksum, j.spec.Raster)
	if errors.Is(err, ErrUnprocessable) {
		return nil, refuse(j.checksum, j.spec.Type, err)
	} else if err != nil {
		return nil, err
	}
	s, err := ingest.StageBytes(projectDir, derivedJPEG, "image/jpeg")
	if err != nil {
		return nil, err
	}
	j.staged = s
	return s, nil
}

// LogSkip logs why this Job made no derivative on this call, for a failure the
// caller skips and does not hold. A Refused error is not logged: it is the
// expected answer for a File that gets none.
func (j *Job) LogSkip(err error) {
	if err == nil || Refused(err) {
		return
	}
	log.Printf("provenencia: no %s for file %s on this call: %v", j.spec.Type, j.checksum, err)
}

// Commit stores a staged Job inside the catalog session, outside any write:
// the derived File row (unaudited) and the link in one Run, which reprojects
// the Source search documents the link moves in the same transaction. A source
// File that is gone or whose checksum changed since Plan is ErrInvalid; a link
// made meanwhile is returned and the stage is left unused. It purges nothing:
// the caller defers ingest.Stages.Settle inside the session.
func Commit(c *database.Catalog, j *Job) (Result, error) {
	if j == nil || j.staged == nil {
		return Result{}, ErrInvalid
	}
	src, err := files.Lookup(c, j.sourceFileID)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return Result{}, ErrInvalid
		}
		return Result{}, err
	}
	if src.ChecksumSHA256 != j.checksum {
		return Result{}, ErrInvalid
	}
	if existing, err := filederivatives.Lookup(c, j.sourceFileID, j.spec.Type); err == nil {
		return Result{Link: existing}, nil
	} else if !errors.Is(err, sql.ErrNoRows) {
		return Result{}, err
	}

	link, _, err := writes.Run(c, writes.Op{}, func(tx *database.Tx) (filederivatives.Link, []rowchange.Change, error) {
		// The derived File stays unaudited: InsertTx's file change is returned
		// marked, so a verify-mode write counts it and the audit skips it.
		derived, fileChanges, err := j.staged.InsertTx(tx.Tx)
		if err != nil {
			return filederivatives.Link{}, nil, err
		}
		link, linkChanges, err := insertDerivativeLink(tx, j.sourceFileID, derived.ID, j.spec.Type)
		if err != nil {
			return filederivatives.Link{}, nil, err
		}
		changes := make([]rowchange.Change, 0, len(fileChanges)+len(linkChanges))
		for _, ch := range fileChanges {
			changes = append(changes, rowchange.Unaudited(ch))
		}
		return link, append(changes, linkChanges...), nil
	})
	if errors.Is(err, errDerivativeLinkExists) {
		existing, lookupErr := filederivatives.Lookup(c, j.sourceFileID, j.spec.Type)
		if lookupErr != nil {
			return Result{}, lookupErr
		}
		return Result{Link: existing}, nil
	}
	if err != nil {
		return Result{}, err
	}
	return Result{Link: link}, nil
}

// Refused reports whether err means the File gets no derivative and the caller
// shows none: the image cannot be decoded safely, its object is corrupt, or
// the File is gone or not a valid source. It is the one "show no thumbnail"
// test.
func Refused(err error) bool {
	return errors.Is(err, ErrUnprocessable) || errors.Is(err, ErrCorruptObject) || errors.Is(err, ErrInvalid)
}

// Ensure creates or returns the derivative described by spec: Plan, Stage,
// Commit. Generation is not audited. It decodes inside the caller's catalog
// session, so it is for tests and fixtures only; a handler plans in one
// session, stages outside it, and commits in the next (thumbnailPass in
// api/ffi/handlers).
func Ensure(c *database.Catalog, sourceFileID []byte, spec Spec) (Result, error) {
	res, job, err := Plan(c, sourceFileID, spec)
	if err != nil || job == nil {
		return res, err
	}
	staged, err := job.Stage(c.Dir())
	if err != nil {
		return Result{}, err
	}
	stages := ingest.Stages{staged}
	defer stages.Settle(c)
	return Commit(c, job)
}

// generate reads the source object (bounded and checksum-verified) and
// encodes the derivative JPEG. It opens the object once, before it takes a
// raster.Slot: a held corrupt object is refused without a slot or a read. It
// holds the slot for the whole read+decode+encode section to bound peak
// memory across goroutines.
func generate(projectDir, rel, wantChecksum string, opts raster.Options) ([]byte, error) {
	f, err := openSourceObject(projectDir, rel)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	st, statErr := f.Stat()
	if statErr == nil && corruptHeld(wantChecksum, st) {
		return nil, ErrCorruptObject
	}

	defer raster.Slot()()

	raw, err := readSourceObject(f, wantChecksum)
	if err != nil {
		if errors.Is(err, ErrCorruptObject) && statErr == nil {
			holdCorrupt(wantChecksum, st)
		}
		return nil, err
	}
	derivedJPEG, err := raster.EncodeJPEG(raw, opts)
	if err != nil {
		if errors.Is(err, raster.ErrTooLarge) || errors.Is(err, raster.ErrUnsupportedFormat) ||
			errors.Is(err, raster.ErrUndecodable) {
			return nil, fmt.Errorf("%w: %w", ErrUnprocessable, err)
		}
		return nil, err
	}
	return derivedJPEG, nil
}

// openSourceObject opens the object at rel. An object that is not a regular
// file, or a symlinked objects folder, is ErrCorruptObject. An object that is
// gone (its File was deleted after Plan) is ErrInvalid.
func openSourceObject(projectDir, rel string) (*os.File, error) {
	f, err := objectstore.OpenObject(projectDir, rel)
	if err != nil {
		if errors.Is(err, objectstore.ErrNotRegular) || errors.Is(err, objectstore.ErrUnsafeObjects) {
			return nil, ErrCorruptObject
		}
		if errors.Is(err, fs.ErrNotExist) {
			// The File was deleted and its object purged after Plan.
			return nil, ErrInvalid
		}
		return nil, err
	}
	return f, nil
}

// readSourceObject reads at most raster.MaxDecodeBytes from f and verifies the
// bytes against the catalog checksum before they reach any decoder.
func readSourceObject(f *os.File, wantChecksum string) ([]byte, error) {
	raw, err := io.ReadAll(io.LimitReader(f, raster.MaxDecodeBytes+1))
	if err != nil {
		return nil, err
	}
	if int64(len(raw)) > raster.MaxDecodeBytes {
		return nil, fmt.Errorf("%w: %w", ErrUnprocessable, raster.ErrTooLarge)
	}
	if sha256Hex(raw) != wantChecksum {
		return nil, ErrCorruptObject
	}
	return raw, nil
}

// insertDerivativeLink writes one file_derivatives row. file_derivatives stays
// unaudited; its change names the search documents it moves.
func insertDerivativeLink(tx *database.Tx, sourceFileID, derivedID []byte, derivativeType string) (filederivatives.Link, []rowchange.Change, error) {
	linkID, err := filederivatives.NewID()
	if err != nil {
		return filederivatives.Link{}, nil, err
	}
	link := filederivatives.Link{
		ID:             linkID,
		SourceFileID:   append([]byte(nil), sourceFileID...),
		DerivedFileID:  append([]byte(nil), derivedID...),
		DerivativeType: derivativeType,
	}
	if err := filederivatives.Insert(tx.Tx, link); err != nil {
		if filederivatives.IsUniqueConflict(err) {
			return filederivatives.Link{}, nil, errDerivativeLinkExists
		}
		return filederivatives.Link{}, nil, err
	}
	ch, err := fileDerivativeChange(link)
	if err != nil {
		return filederivatives.Link{}, nil, err
	}
	return link, []rowchange.Change{ch}, nil
}

func fileDerivativeChange(link filederivatives.Link) (rowchange.Change, error) {
	id, err := uuid.FromBytes(link.ID)
	if err != nil {
		return rowchange.Change{}, err
	}
	sourceID, err := uuid.FromBytes(link.SourceFileID)
	if err != nil {
		return rowchange.Change{}, err
	}
	derivedID, err := uuid.FromBytes(link.DerivedFileID)
	if err != nil {
		return rowchange.Change{}, err
	}
	return rowchange.Created("file_derivative", link.ID, map[string]any{
		"id":              id.String(),
		"source_file_id":  sourceID.String(),
		"derived_file_id": derivedID.String(),
		"derivative_type": link.DerivativeType,
	}), nil
}

func sha256Hex(data []byte) string {
	sum := sha256.Sum256(data)
	return hex.EncodeToString(sum[:])
}
