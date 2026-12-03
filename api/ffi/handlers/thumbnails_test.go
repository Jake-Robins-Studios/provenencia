package handlers

import (
	"bytes"
	"errors"
	"image"
	"image/color"
	"image/draw"
	"image/jpeg"
	"image/png"
	"io/fs"
	"log"
	"os"
	"path/filepath"
	"strings"
	"syscall"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/derivatives"
	"github.com/Jake-Robins-Studios/provenencia/core/ingest"
	"github.com/Jake-Robins-Studios/provenencia/core/raster/rastertest"
	"google.golang.org/protobuf/proto"
)

// writeCrop writes a w x h JPEG filled with opaque gray shade to a temp folder
// as crop.jpg and returns its absolute path. A JPEG, so the PNG Go stores
// cannot be the crop's own bytes.
func writeCrop(t *testing.T, w, h int, shade uint8) string {
	t.Helper()
	img := image.NewRGBA(image.Rect(0, 0, w, h))
	draw.Draw(img, img.Bounds(), image.NewUniform(color.Gray{Y: shade}), image.Point{}, draw.Src)
	var buf bytes.Buffer
	if err := jpeg.Encode(&buf, img, &jpeg.Options{Quality: 90}); err != nil {
		t.Fatal(err)
	}
	path := filepath.Join(t.TempDir(), "crop.jpg")
	if err := os.WriteFile(path, buf.Bytes(), 0o644); err != nil {
		t.Fatal(err)
	}
	return path
}

func writePDF(t *testing.T, path string) {
	t.Helper()
	// Minimal bytes that http.DetectContentType reports as application/pdf.
	const body = "%PDF-1.1\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF\n"
	if err := os.WriteFile(path, []byte(body), 0o644); err != nil {
		t.Fatal(err)
	}
}

func TestListSourcesAndWorkspaceThumbnails(t *testing.T) {
	runRPC(t, ListSources, []rpcTest{
		{
			name: "list source thumb after explicit pin; workspace artifact has raster",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				if _, err := SetSourceCover(marshalProto(t, &engine.SetSourceCoverRequest{
					ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID,
					CoverMode: "artifact", PrimaryArtifactId: f.artifactID,
				})); err != nil {
					t.Fatal(err)
				}
				return &engine.ListSourcesRequest{ProjectDir: f.dir}
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var list engine.ListSourcesResponse
				if err := proto.Unmarshal(out, &list); err != nil {
					t.Fatal(err)
				}
				if len(list.Sources) != 1 || list.Sources[0].GetThumbnailRelPath() == "" {
					t.Fatalf("list thumbs %+v", list.Sources)
				}
				if list.Sources[0].GetCoverMode() != "artifact" {
					t.Fatalf("cover_mode %q", list.Sources[0].GetCoverMode())
				}
				if !list.Sources[0].GetHasArtifact() {
					t.Fatal("want has_artifact after pin")
				}
				lr := req.(*engine.ListSourcesRequest)
				wout, err := GetSourceWorkspace(marshalProto(t, &engine.GetSourceWorkspaceRequest{
					ProjectDir: lr.ProjectDir, SourceId: list.Sources[0].Id,
				}))
				if err != nil {
					t.Fatal(err)
				}
				var ws engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(wout, &ws); err != nil {
					t.Fatal(err)
				}
				if len(ws.Artifacts) != 1 || ws.Artifacts[0].GetThumbnailRelPath() == "" {
					t.Fatalf("workspace thumbs %+v", ws.Artifacts)
				}
			},
		},
		{
			name: "list does not regenerate missing cover thumbnail",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				if _, err := SetSourceCover(marshalProto(t, &engine.SetSourceCoverRequest{
					ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID,
					CoverMode: "artifact", PrimaryArtifactId: f.artifactID,
				})); err != nil {
					t.Fatal(err)
				}
				// Drop the derivative SetCover created so ListSources must not
				// regenerate it while holding the catalog session.
				damageCatalog(t, f.dir, "DELETE FROM file_derivatives")
				return &engine.ListSourcesRequest{ProjectDir: f.dir}
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var list engine.ListSourcesResponse
				if err := proto.Unmarshal(out, &list); err != nil {
					t.Fatal(err)
				}
				if len(list.Sources) != 1 {
					t.Fatalf("sources %+v", list.Sources)
				}
				s := list.Sources[0]
				if s.GetCoverMode() != "artifact" {
					t.Fatalf("cover_mode %q", s.GetCoverMode())
				}
				if s.GetThumbnailRelPath() != "" {
					t.Fatalf("list must not generate thumb on cache miss, got %q", s.GetThumbnailRelPath())
				}
				if !s.GetHasArtifact() {
					t.Fatal("want has_artifact even without derivative")
				}
				lr := req.(*engine.ListSourcesRequest)
				if err := catalogsession.Close(lr.ProjectDir); err != nil {
					t.Fatal(err)
				}
				c, err := database.Open(lr.ProjectDir)
				if err != nil {
					t.Fatal(err)
				}
				defer func() { _ = c.Close() }()
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				var n int
				if err := db.QueryRow(`SELECT COUNT(*) FROM file_derivatives`).Scan(&n); err != nil {
					t.Fatal(err)
				}
				if n != 0 {
					t.Fatalf("ListSources regenerated %d derivative row(s)", n)
				}
			},
		},
		{
			name: "fileless source has empty thumbnail",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID := sourceFixture(t)
				if _, err := CreateSource(marshalProto(t, &engine.CreateSourceRequest{
					ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Empty",
				})); err != nil {
					t.Fatal(err)
				}
				return &engine.ListSourcesRequest{ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var list engine.ListSourcesResponse
				if err := proto.Unmarshal(out, &list); err != nil {
					t.Fatal(err)
				}
				if len(list.Sources) != 1 || list.Sources[0].GetThumbnailRelPath() != "" {
					t.Fatalf("want empty thumb %+v", list.Sources)
				}
				if list.Sources[0].GetThumbnailMediaType() != "" {
					t.Fatalf("want empty media type %+v", list.Sources[0])
				}
				if list.Sources[0].GetHasArtifact() {
					t.Fatal("fileless source must not set has_artifact")
				}
			},
		},
		{
			name: "pdf-only source stays type icon with empty thumbs",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID := sourceFixture(t)
				cout, err := CreateSource(marshalProto(t, &engine.CreateSourceRequest{
					ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Deed",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var created engine.CreateSourceResponse
				if err := proto.Unmarshal(cout, &created); err != nil {
					t.Fatal(err)
				}
				aout, err := CreateArtifact(marshalProto(t, &engine.CreateArtifactRequest{
					ProjectDir: dir, UserId: userID, SourceId: created.Source.Id, Label: "Scan",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var art engine.CreateArtifactResponse
				if err := proto.Unmarshal(aout, &art); err != nil {
					t.Fatal(err)
				}
				path := filepath.Join(t.TempDir(), "deed.pdf")
				writePDF(t, path)
				if _, err := IngestArtifactFile(marshalProto(t, &engine.IngestArtifactFileRequest{
					ProjectDir: dir, UserId: userID, ArtifactId: art.Artifact.Id, Path: path,
				})); err != nil {
					t.Fatal(err)
				}
				return &engine.ListSourcesRequest{ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var list engine.ListSourcesResponse
				if err := proto.Unmarshal(out, &list); err != nil {
					t.Fatal(err)
				}
				if len(list.Sources) != 1 {
					t.Fatalf("sources %+v", list.Sources)
				}
				s := list.Sources[0]
				if s.GetCoverMode() != "type_icon" {
					t.Fatalf("cover_mode %q", s.GetCoverMode())
				}
				if s.GetThumbnailRelPath() != "" || s.GetThumbnailMediaType() != "" {
					t.Fatalf("want empty source thumbs %+v", s)
				}
				if !s.GetHasArtifact() {
					t.Fatal("pdf artifact still counts for has_artifact")
				}
			},
		},
		{
			name: "png ingest leaves type icon until set cover",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				return &engine.ListSourcesRequest{ProjectDir: f.dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var list engine.ListSourcesResponse
				if err := proto.Unmarshal(out, &list); err != nil {
					t.Fatal(err)
				}
				if len(list.Sources) != 1 {
					t.Fatalf("sources %+v", list.Sources)
				}
				s := list.Sources[0]
				if s.GetCoverMode() != "type_icon" || s.GetPrimaryArtifactId() != "" {
					t.Fatalf("want type_icon without auto-pin %+v", s)
				}
				if s.GetThumbnailRelPath() != "" {
					t.Fatalf("want empty raster until pin, got %q", s.GetThumbnailRelPath())
				}
				if !s.GetHasArtifact() {
					t.Fatal("want has_artifact after ingest")
				}
			},
		},
	})
}

// thumbSource is a Source for the thumbnail pass tests; addArtifact puts
// Artifacts on it.
type thumbSource struct {
	dir, userID, sourceID string
}

func newThumbSource(t *testing.T) thumbSource {
	t.Helper()
	dir, userID, typeID := sourceFixture(t)
	var created engine.CreateSourceResponse
	mustRPC(t, CreateSource, &engine.CreateSourceRequest{
		ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Scans",
	}, &created)
	return thumbSource{dir: dir, userID: userID, sourceID: created.Source.Id}
}

// addArtifact creates an Artifact holding the file at path and returns the
// ingest response.
func (s thumbSource) addArtifact(t *testing.T, label, path string) *engine.IngestArtifactFileResponse {
	t.Helper()
	var art engine.CreateArtifactResponse
	mustRPC(t, CreateArtifact, &engine.CreateArtifactRequest{
		ProjectDir: s.dir, UserId: s.userID, SourceId: s.sourceID, Label: label,
	}, &art)
	var ingested engine.IngestArtifactFileResponse
	mustRPC(t, IngestArtifactFile, &engine.IngestArtifactFileRequest{
		ProjectDir: s.dir, UserId: s.userID, ArtifactId: art.Artifact.Id, Path: path,
	}, &ingested)
	return &ingested
}

// addArtifactOnFile creates an Artifact on a File an Artifact already holds.
func (s thumbSource) addArtifactOnFile(t *testing.T, label, fileID string) {
	t.Helper()
	var art engine.CreateArtifactResponse
	mustRPC(t, CreateArtifact, &engine.CreateArtifactRequest{
		ProjectDir: s.dir, UserId: s.userID, SourceId: s.sourceID, Label: label, FileId: fileID,
	}, &art)
}

func (s thumbSource) workspace(t *testing.T) *engine.GetSourceWorkspaceResponse {
	t.Helper()
	var ws engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: s.dir, SourceId: s.sourceID}, &ws)
	return &ws
}

// count runs a COUNT(*) query on the project's catalog.
func (s thumbSource) count(t *testing.T, query string) int {
	t.Helper()
	var n int
	err := catalogsession.Do(s.dir, func(c *database.Catalog) error {
		db, err := c.DB()
		if err != nil {
			return err
		}
		return db.QueryRow(query).Scan(&n)
	})
	if err != nil {
		t.Fatal(err)
	}
	return n
}

// writeShadedPNG writes a w x h PNG whose pixels are shade, so each shade is a
// File of its own.
func writeShadedPNG(t *testing.T, path string, shade uint8) {
	t.Helper()
	img := image.NewRGBA(image.Rect(0, 0, 8, 8))
	draw.Draw(img, img.Bounds(), image.NewUniform(color.Gray{Y: shade}), image.Point{}, draw.Src)
	var buf bytes.Buffer
	if err := png.Encode(&buf, img); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(path, buf.Bytes(), 0o644); err != nil {
		t.Fatal(err)
	}
}

// writeLateFailingJPEG writes the oversized JPEG without its EOI marker: it
// decodes far enough to fail late, over the pixel budget.
func writeLateFailingJPEG(t *testing.T) string {
	t.Helper()
	raw := rastertest.OversizedJPEG(t)
	path := filepath.Join(t.TempDir(), "late.jpg")
	if err := os.WriteFile(path, raw[:len(raw)-2], 0o644); err != nil {
		t.Fatal(err)
	}
	return path
}

const (
	revisionCount   = `SELECT COUNT(*) FROM audit_transactions`
	derivativeCount = `SELECT COUNT(*) FROM file_derivatives`
)

func TestWorkspaceThumbnailPass(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })

	t.Run("two Artifacts with no derivatives get both paths and no revision", func(t *testing.T) {
		s := newThumbSource(t)
		for i := range 2 {
			p := filepath.Join(t.TempDir(), "p.png")
			writeShadedPNG(t, p, uint8(10+i))
			s.addArtifact(t, "Page", p)
		}
		damageCatalog(t, s.dir, "DELETE FROM file_derivatives")
		before := s.count(t, revisionCount)
		ws := s.workspace(t)
		if len(ws.Artifacts) != 2 {
			t.Fatalf("artifacts %d", len(ws.Artifacts))
		}
		for _, a := range ws.Artifacts {
			if a.GetThumbnailRelPath() == "" {
				t.Fatalf("no thumbnail for %q", a.GetLabel())
			}
		}
		if n := s.count(t, derivativeCount); n != 2 {
			t.Fatalf("derivative rows %d, want 2", n)
		}
		if after := s.count(t, revisionCount); after != before {
			t.Fatalf("revisions %d, was %d", after, before)
		}
	})

	t.Run("two Artifacts on one File decode once", func(t *testing.T) {
		s := newThumbSource(t)
		p := filepath.Join(t.TempDir(), "p.png")
		dbtest.WritePNG(t, p, 8, 8)
		first := s.addArtifact(t, "Page", p)
		s.addArtifactOnFile(t, "Again", first.File.Id)
		damageCatalog(t, s.dir, "DELETE FROM file_derivatives")
		ws := s.workspace(t)
		if len(ws.Artifacts) != 2 || ws.Artifacts[0].GetThumbnailRelPath() == "" ||
			ws.Artifacts[0].GetThumbnailRelPath() != ws.Artifacts[1].GetThumbnailRelPath() {
			t.Fatalf("thumbnails %q, %q", ws.Artifacts[0].GetThumbnailRelPath(), ws.Artifacts[1].GetThumbnailRelPath())
		}
		if n := s.count(t, derivativeCount); n != 1 {
			t.Fatalf("derivative rows %d, want 1", n)
		}
	})

	t.Run("a late-failing JPEG shows no thumbnail and writes no link", func(t *testing.T) {
		s := newThumbSource(t)
		ingested := s.addArtifact(t, "Late", writeLateFailingJPEG(t))
		if ingested.Artifact.GetThumbnailRelPath() != "" {
			t.Fatalf("ingest thumbnail %q", ingested.Artifact.GetThumbnailRelPath())
		}
		ws := s.workspace(t)
		if len(ws.Artifacts) != 1 || ws.Artifacts[0].GetThumbnailRelPath() != "" {
			t.Fatalf("workspace %+v", ws.Artifacts)
		}
		if n := s.count(t, derivativeCount); n != 0 {
			t.Fatalf("derivative rows %d, want 0", n)
		}
	})

	t.Run("17 Artifacts fill in two batches", func(t *testing.T) {
		s := newThumbSource(t)
		for i := range thumbnailBatch + 1 {
			p := filepath.Join(t.TempDir(), "p.png")
			writeShadedPNG(t, p, uint8(i*7))
			s.addArtifact(t, "Page", p)
		}
		damageCatalog(t, s.dir, "DELETE FROM file_derivatives")
		ws := s.workspace(t)
		if len(ws.Artifacts) != thumbnailBatch+1 {
			t.Fatalf("artifacts %d", len(ws.Artifacts))
		}
		for _, a := range ws.Artifacts {
			if a.GetThumbnailRelPath() == "" {
				t.Fatalf("no thumbnail for artifact %q", a.GetId())
			}
		}
		if n := s.count(t, derivativeCount); n != thumbnailBatch+1 {
			t.Fatalf("derivative rows %d, want %d", n, thumbnailBatch+1)
		}
	})

	t.Run("a stage that fails skips that thumbnail, logs it, and is tried again", func(t *testing.T) {
		s := newThumbSource(t)
		for i := range 2 {
			p := filepath.Join(t.TempDir(), "p.png")
			writeShadedPNG(t, p, uint8(10+i))
			s.addArtifact(t, "Page", p)
		}
		damageCatalog(t, s.dir, "DELETE FROM file_derivatives")
		logged := captureLog(t)
		calls := failStage(t, func(n int) error {
			if n == 1 {
				return &fs.PathError{Op: "openat", Path: "x", Err: syscall.EACCES}
			}
			return nil
		})
		for round := range 2 {
			*calls = 0
			ws := s.workspace(t)
			if len(ws.Artifacts) != 2 {
				t.Fatalf("round %d: artifacts %d", round, len(ws.Artifacts))
			}
			if ws.Artifacts[0].GetThumbnailRelPath() != "" || ws.Artifacts[1].GetThumbnailRelPath() == "" {
				t.Fatalf("round %d: thumbnails %q, %q", round, ws.Artifacts[0].GetThumbnailRelPath(), ws.Artifacts[1].GetThumbnailRelPath())
			}
			if *calls != 2 {
				t.Fatalf("round %d: stage calls %d, want 2 (the failed job is tried again)", round, *calls)
			}
			if out := logged.String(); !strings.Contains(out, "no thumbnail for file") || !strings.Contains(out, "permission denied") {
				t.Fatalf("round %d: log %q", round, out)
			}
			damageCatalog(t, s.dir, "DELETE FROM file_derivatives")
		}
	})

	t.Run("a session failure on the second batch fails no call", func(t *testing.T) {
		s := newThumbSource(t)
		for i := range thumbnailBatch + 3 {
			p := filepath.Join(t.TempDir(), "p.png")
			writeShadedPNG(t, p, uint8(i*5))
			s.addArtifact(t, "Page", p)
		}
		damageCatalog(t, s.dir, "DELETE FROM file_derivatives")
		logged := captureLog(t)
		failCommitSession(t, 2, errors.New("session closed"))
		ws := s.workspace(t)
		if len(ws.Artifacts) != thumbnailBatch+3 {
			t.Fatalf("artifacts %d", len(ws.Artifacts))
		}
		var set int
		for _, a := range ws.Artifacts {
			if a.GetThumbnailRelPath() != "" {
				set++
			}
		}
		if set != thumbnailBatch {
			t.Fatalf("thumbnails set %d, want %d", set, thumbnailBatch)
		}
		out := logged.String()
		if n := strings.Count(out, "thumbnails not made"); n != 1 || !strings.Contains(out, "3 thumbnails not made: session closed") {
			t.Fatalf("log %q", out)
		}
	})

	t.Run("every derivative present changes nothing", func(t *testing.T) {
		s := newThumbSource(t)
		p := filepath.Join(t.TempDir(), "p.png")
		dbtest.WritePNG(t, p, 8, 8)
		s.addArtifact(t, "Page", p)
		first := s.workspace(t)
		links, objects := s.count(t, derivativeCount), len(objectRelPaths(t, s.dir))
		second := s.workspace(t)
		if !proto.Equal(first, second) {
			t.Fatalf("workspace changed: %v vs %v", first, second)
		}
		if s.count(t, derivativeCount) != links || len(objectRelPaths(t, s.dir)) != objects {
			t.Fatal("a repeat read changed links or objects")
		}
		if temps := objectTemps(t, s.dir, "."); len(temps) != 0 {
			t.Fatalf("temps left: %v", temps)
		}
	})
}

// captureLog sends the standard logger to the returned buffer for the test.
func captureLog(t *testing.T) *bytes.Buffer {
	t.Helper()
	var buf bytes.Buffer
	prev := log.Writer()
	log.SetOutput(&buf)
	t.Cleanup(func() { log.SetOutput(prev) })
	return &buf
}

// failStage replaces stageJob for the test: fail is asked, with the 1-based
// count of calls so far, whether this call fails; a call it passes runs the
// real Stage. It returns the count.
func failStage(t *testing.T, fail func(n int) error) *int {
	t.Helper()
	prev := stageJob
	t.Cleanup(func() { stageJob = prev })
	var calls int
	stageJob = func(j *derivatives.Job, dir string) (*ingest.Staged, error) {
		calls++
		if err := fail(calls); err != nil {
			return nil, err
		}
		return prev(j, dir)
	}
	return &calls
}

// failCommitSession replaces commitSession for the test: its nth call (1-based)
// returns err without opening a session; the others run the real one.
func failCommitSession(t *testing.T, n int, err error) {
	t.Helper()
	prev := commitSession
	t.Cleanup(func() { commitSession = prev })
	var calls int
	commitSession = func(dir string, stage func(string) (ingest.Stages, error), fn func(*database.Catalog) error) error {
		calls++
		if calls == n {
			return err
		}
		return prev(dir, stage, fn)
	}
}

// TestWriteAfterFailedThumbnail pins that a write that has committed reports
// success when the thumbnail its response shows cannot be made.
func TestWriteAfterFailedThumbnail(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	failing := func(int) error { return &fs.PathError{Op: "openat", Path: "x", Err: syscall.EACCES} }

	t.Run("a rename saves, returns its effects and shows no thumbnail", func(t *testing.T) {
		s := newThumbSource(t)
		p := filepath.Join(t.TempDir(), "p.png")
		dbtest.WritePNG(t, p, 8, 8)
		art := s.addArtifact(t, "Page", p).Artifact
		damageCatalog(t, s.dir, "DELETE FROM file_derivatives")
		failStage(t, failing)
		var resp engine.UpdateArtifactResponse
		if err := rpc(t, UpdateArtifact, &engine.UpdateArtifactRequest{
			ProjectDir: s.dir, UserId: s.userID, ArtifactId: art.Id, Label: "Renamed",
		}, &resp); err != nil {
			t.Fatalf("UpdateArtifact: %v", err)
		}
		if resp.GetEffects().GetRevision() == 0 {
			t.Fatalf("effects %v, want a revision", resp.GetEffects())
		}
		if resp.GetArtifact().GetLabel() != "Renamed" || resp.GetArtifact().GetThumbnailRelPath() != "" {
			t.Fatalf("artifact %v", resp.GetArtifact())
		}
		if got := artifactLabel(t, s.dir, s.sourceID, art.Id); got != "Renamed" {
			t.Fatalf("stored label %q", got)
		}
	})

	t.Run("a cover change to it is refused like one to an image that fails to decode", func(t *testing.T) {
		// sources.requireRasterCoverArtifact wants a thumbnail before the cover
		// is set, so a cover change is refused as for an image that fails to
		// decode (AC-2.2, as amended with the user).
		s := newThumbSource(t)
		p := filepath.Join(t.TempDir(), "p.png")
		dbtest.WritePNG(t, p, 8, 8)
		art := s.addArtifact(t, "Page", p).Artifact
		damageCatalog(t, s.dir, "DELETE FROM file_derivatives")
		failStage(t, failing)
		var resp engine.SetSourceCoverResponse
		err := rpc(t, SetSourceCover, &engine.SetSourceCoverRequest{
			ProjectDir: s.dir, UserId: s.userID, SourceId: s.sourceID, CoverMode: "artifact", PrimaryArtifactId: art.Id,
		}, &resp)
		if err == nil || !strings.Contains(err.Error(), "sources.cover_not_image") {
			t.Fatalf("SetSourceCover err = %v, want sources.cover_not_image", err)
		}
		if n := s.count(t, `SELECT COUNT(*) FROM sources WHERE cover_mode = 'artifact'`); n != 0 {
			t.Fatalf("%d Sources have an artifact cover", n)
		}
	})
}
