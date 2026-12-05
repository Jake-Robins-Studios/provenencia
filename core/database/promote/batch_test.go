package promote_test

import (
	"bytes"
	"database/sql"
	"errors"
	"reflect"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/autoreconciler/autoreconcilertest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer/evidencelayertest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/identityclaims"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote/promotetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects/subjectstest"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue/namevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

type batchFixture struct {
	*evidencelayertest.Records
	graph []byte // the Source's one Evidence graph
}

func newBatchFixture(t *testing.T) *batchFixture {
	t.Helper()
	r := evidencelayertest.New(t)
	return &batchFixture{Records: r, graph: r.Graph(r.Source)}
}

func (f *batchFixture) revision() int64 {
	f.T.Helper()
	db, err := f.C.DB()
	if err != nil {
		f.T.Fatal(err)
	}
	var rev int64
	if err := db.QueryRow(`SELECT COALESCE(MAX(revision), 0) FROM audit_transactions`).Scan(&rev); err != nil {
		f.T.Fatal(err)
	}
	return rev
}

func (f *batchFixture) save(in promote.Batch) {
	f.T.Helper()
	_, err := writes.RunChanges(f.C, writes.Op{Action: "promote_batch", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return promote.SaveBatch(tx, userID, in)
	})
	if err != nil {
		f.T.Fatal(err)
	}
}

func (f *batchFixture) bridgeClaims(kind string) int {
	f.T.Helper()
	db, err := f.C.DB()
	if err != nil {
		f.T.Fatal(err)
	}
	var n int
	err = db.QueryRow(`SELECT COUNT(*) FROM identity_claims ic
		JOIN subjects s ON s.id = ic.subject_id AND s.source_id = ?
		JOIN subject_types st ON st.id = s.subject_type_id AND st.key = ? AND st.origin = 'provenencia'
		WHERE ic.status = 'accepted'`, f.Source.ID, kind).Scan(&n)
	if err != nil {
		f.T.Fatal(err)
	}
	return n
}

func (f *batchFixture) hasClaim(subjectID []byte) bool {
	f.T.Helper()
	_, err := identityclaims.AcceptedEntityForSubject(f.C, subjectID)
	if errors.Is(err, sql.ErrNoRows) {
		return false
	}
	if err != nil {
		f.T.Fatal(err)
	}
	return true
}

func TestSaveBatchFilesBothEndsOnce(t *testing.T) {
	f := newBatchFixture(t)
	person := f.Bare(f.Source, "person")
	event := f.Bare(f.Source, "event")
	f.Participation(f.Source, f.Artifact, person, event, "subject")

	f.save(promote.Batch{
		GraphID: f.graph, SeenRevision: f.revision(),
		Rows: []promote.BatchRow{
			{SubjectID: person.ID, Target: promote.TargetNew},
			{SubjectID: event.ID, Target: promote.TargetNew},
		},
	})
	if !f.hasClaim(person.ID) || !f.hasClaim(event.ID) {
		t.Fatal("both ends were not filed")
	}
	if f.bridgeClaims("participation") != 1 {
		t.Fatalf("participation claims %d, want 1", f.bridgeClaims("participation"))
	}
	db, err := f.C.DB()
	if err != nil {
		t.Fatal(err)
	}
	var n int
	if err := db.QueryRow(`SELECT COUNT(*) FROM audit_transactions WHERE action_type = 'promote_batch'`).Scan(&n); err != nil {
		t.Fatal(err)
	}
	if n != 1 {
		t.Fatalf("promote_batch revisions %d", n)
	}
	autoreconcilertest.AssertCacheMatchesRebuild(t, f.C)
}

func TestSaveBatchFilesBridgeWhoseEndsWereAlreadyPromoted(t *testing.T) {
	f := newBatchFixture(t)
	person := f.Bare(f.Source, "person")
	event := f.Bare(f.Source, "event")
	f.Participation(f.Source, f.Artifact, person, event, "subject")
	per := promotetest.ClaimWithoutFiling(t, f.C, userID, person)
	evt := promotetest.ClaimWithoutFiling(t, f.C, userID, event)
	if f.bridgeClaims("participation") != 0 {
		t.Fatal("bridge filed before the batch")
	}

	f.save(promote.Batch{
		GraphID: f.graph, SeenRevision: f.revision(),
		Rows: []promote.BatchRow{
			{SubjectID: person.ID, Target: promote.TargetHandle, EntityID: per},
			{SubjectID: event.ID, Target: promote.TargetHandle, EntityID: evt},
		},
	})
	if f.bridgeClaims("participation") != 1 {
		t.Fatalf("participation claims %d, want 1", f.bridgeClaims("participation"))
	}
}

func TestSaveBatchLeavesBridgeWithASkippedEndUnfiled(t *testing.T) {
	f := newBatchFixture(t)
	person := f.Bare(f.Source, "person")
	event := f.Bare(f.Source, "event")
	f.Participation(f.Source, f.Artifact, person, event, "subject")
	f.save(promote.Batch{
		GraphID: f.graph, SeenRevision: f.revision(),
		Rows: []promote.BatchRow{
			{SubjectID: person.ID, Target: promote.TargetNew},
			{SubjectID: event.ID, Target: promote.TargetSkip},
		},
	})
	if n := f.bridgeClaims("participation"); n != 0 {
		t.Fatalf("bridge with a skipped end filed %d claims", n)
	}
	if !f.hasClaim(person.ID) {
		t.Fatal("person was not filed")
	}
}

func TestSaveBatchStaleWritesNothing(t *testing.T) {
	f := newBatchFixture(t)
	person := f.Bare(f.Source, "person")
	seen := f.revision()
	_ = f.Bare(f.Source, "place") // a later write advances the revision
	_, err := writes.RunChanges(f.C, writes.Op{Action: "promote_batch", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return promote.SaveBatch(tx, userID, promote.Batch{
			GraphID: f.graph, SeenRevision: seen,
			Rows: []promote.BatchRow{{SubjectID: person.ID, Target: promote.TargetNew}},
		})
	})
	if !errors.Is(err, promote.ErrStale) {
		t.Fatalf("err %v, want promote.ErrStale", err)
	}
	if f.hasClaim(person.ID) {
		t.Fatal("stale batch filed a claim")
	}
}

// A Done files the chosen rows' claims and their connections and nothing else:
// no other member's claim changes.
func TestSaveBatchFilesClaimsAndBridgesOnly(t *testing.T) {
	f := newBatchFixture(t)
	b := f.Bare(f.Source, "person")
	f.Cite(f.Artifact, b, observations.Input{PropertyID: f.Prop("name").ID, Name: namevaluetest.Western("Mary Smith")})
	e1 := promotetest.Save(t, f.C, userID, promote.Input{SubjectID: b.ID})
	a := f.Bare(f.Source, "person")
	f.Cite(f.Artifact, a, observations.Input{PropertyID: f.Prop("name").ID, Name: namevaluetest.Western("Mary Smith")})
	c := f.Bare(f.Source, "event")
	d := f.Bare(f.Source, "place")
	f.Participation(f.Source, f.Artifact, a, c, "subject")
	memberBefore, err := identityclaims.Get(f.C, e1.Claim.ID)
	if err != nil {
		t.Fatal(err)
	}

	f.save(promote.Batch{
		GraphID: f.graph, SeenRevision: f.revision(),
		Rows: []promote.BatchRow{
			{SubjectID: a.ID, Target: promote.TargetHandle, EntityID: e1.Entity.ID},
			{SubjectID: c.ID, Target: promote.TargetNew},
			{SubjectID: d.ID, Target: promote.TargetSkip},
		},
	})
	joined, err := identityclaims.AcceptedEntityForSubject(f.C, a.ID)
	if err != nil || !bytes.Equal(joined.EntityID, e1.Entity.ID) {
		t.Fatalf("a joined %v on %x, want %x", err, joined.EntityID, e1.Entity.ID)
	}
	if !f.hasClaim(c.ID) {
		t.Fatal("c was not filed")
	}
	if f.hasClaim(d.ID) {
		t.Fatal("the skipped row was filed")
	}
	if n := f.bridgeClaims("participation"); n != 1 {
		t.Fatalf("participation claims %d, want 1", n)
	}
	memberAfter, err := identityclaims.Get(f.C, e1.Claim.ID)
	if err != nil {
		t.Fatal(err)
	}
	if !reflect.DeepEqual(memberBefore, memberAfter) {
		t.Fatalf("the member's claim changed:\nbefore %+v\nafter  %+v", memberBefore, memberAfter)
	}
}

// A row on the handle its Subject already belongs to is an anchor and writes
// nothing; on any other handle it is refused. A Skip carries no record.
func TestSaveBatchAnchorsARowOnItsOwnHandle(t *testing.T) {
	f := newBatchFixture(t)
	a := f.Bare(f.Source, "person")
	other := f.Bare(f.Source, "person")
	e1 := promotetest.Save(t, f.C, userID, promote.Input{SubjectID: a.ID})
	e2 := promotetest.Save(t, f.C, userID, promote.Input{SubjectID: other.ID})

	before := f.revision()
	f.save(promote.Batch{
		GraphID: f.graph, SeenRevision: before,
		Rows: []promote.BatchRow{{SubjectID: a.ID, Target: promote.TargetHandle, EntityID: e1.Entity.ID}},
	})
	if got := f.revision(); got != before {
		t.Fatalf("an anchor wrote: revision %d, want %d", got, before)
	}

	try := func(row promote.BatchRow) error {
		seen := f.revision()
		_, err := writes.RunChanges(f.C, writes.Op{Action: "promote_batch", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
			return promote.SaveBatch(tx, userID, promote.Batch{GraphID: f.graph, SeenRevision: seen, Rows: []promote.BatchRow{row}})
		})
		return err
	}
	if err := try(promote.BatchRow{SubjectID: a.ID, Target: promote.TargetHandle, EntityID: e2.Entity.ID}); !errors.Is(err, identityclaims.ErrAlreadyMember) {
		t.Fatalf("another handle: err %v, want identityclaims.ErrAlreadyMember", err)
	}
	if err := try(promote.BatchRow{SubjectID: a.ID, Target: promote.TargetSkip, EntityID: e1.Entity.ID}); !errors.Is(err, promote.ErrInvalid) {
		t.Fatalf("skip with a record: err %v, want promote.ErrInvalid", err)
	}
}

// A Done files the Subjects of its own graph and the bridges between them; a
// waiting bridge on another graph of the Source stays unfiled until that
// graph's own Done.
func TestSaveBatchFilesOnlyItsGraph(t *testing.T) {
	f := newBatchFixture(t)
	person := f.Bare(f.Source, "person")
	event := f.Bare(f.Source, "event")
	f.Participation(f.Source, f.Artifact, person, event, "subject")
	promotetest.ClaimWithoutFiling(f.T, f.C, userID, person)
	promotetest.ClaimWithoutFiling(f.T, f.C, userID, event)
	if n := f.bridgeClaims("participation"); n != 0 {
		t.Fatalf("participation claims %d before any Done, want 0", n)
	}
	def, jones, _ := artifactstest.Split(t, f.C, userID, f.Source.ID, "Jones")
	if !bytes.Equal(def.ID, f.graph) {
		t.Fatalf("Default graph %x, want %x", def.ID, f.graph)
	}
	j := subjectstest.On(t, f.C, userID, jones.ID, "person", "")

	f.save(promote.Batch{
		GraphID: jones.ID, SeenRevision: f.revision(),
		Rows: []promote.BatchRow{{SubjectID: j.ID, Target: promote.TargetNew}},
	})
	if !f.hasClaim(j.ID) {
		t.Fatal("the Jones person was not filed")
	}
	if n := f.bridgeClaims("participation"); n != 0 {
		t.Fatalf("participation claims %d after the Jones Done, want 0", n)
	}

	f.save(promote.Batch{GraphID: f.graph, SeenRevision: f.revision()})
	if n := f.bridgeClaims("participation"); n != 1 {
		t.Fatalf("participation claims %d after the Default Done, want 1", n)
	}

	refused := func(t *testing.T, f *batchFixture, in promote.Batch) {
		t.Helper()
		before := f.revision()
		_, err := writes.RunChanges(f.C, writes.Op{Action: "promote_batch", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
			return promote.SaveBatch(tx, userID, in)
		})
		if !errors.Is(err, promote.ErrInvalid) {
			t.Fatalf("err %v, want promote.ErrInvalid", err)
		}
		if got := f.revision(); got != before {
			t.Fatalf("revision %d, want %d: nothing is written", got, before)
		}
	}

	t.Run("a row on another graph is invalid", func(t *testing.T) {
		f := newBatchFixture(t)
		smith := f.Bare(f.Source, "person")
		_, jones, _ := artifactstest.Split(t, f.C, userID, f.Source.ID, "Jones")
		refused(t, f, promote.Batch{
			GraphID: jones.ID, SeenRevision: f.revision(),
			Rows: []promote.BatchRow{{SubjectID: smith.ID, Target: promote.TargetNew}},
		})
		if f.hasClaim(smith.ID) {
			t.Fatal("the Default person was filed")
		}
	})

	t.Run("a graph that does not exist is invalid", func(t *testing.T) {
		f := newBatchFixture(t)
		refused(t, f, promote.Batch{GraphID: make([]byte, 16), SeenRevision: f.revision()})
		refused(t, f, promote.Batch{GraphID: []byte{1, 2, 3}, SeenRevision: f.revision()})
	})
}

// A row naming an association Subject is unsupported even once its bridge is
// filed: the type is checked before membership.
func TestSaveBatchRefusesAnAssociationRowAlreadyFiled(t *testing.T) {
	f := newBatchFixture(t)
	person := f.Bare(f.Source, "person")
	event := f.Bare(f.Source, "event")
	bridge := f.Participation(f.Source, f.Artifact, person, event, "subject")
	promotetest.Save(t, f.C, userID, promote.Input{SubjectID: person.ID})
	promotetest.Save(t, f.C, userID, promote.Input{SubjectID: event.ID})
	entity, err := identityclaims.AcceptedEntityForSubject(f.C, bridge.ID)
	if err != nil {
		t.Fatal(err)
	}
	seen := f.revision()
	_, err = writes.RunChanges(f.C, writes.Op{Action: "promote_batch", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return promote.SaveBatch(tx, userID, promote.Batch{
			GraphID: f.graph, SeenRevision: seen,
			Rows: []promote.BatchRow{{SubjectID: bridge.ID, Target: promote.TargetHandle, EntityID: entity.EntityID}},
		})
	})
	if !errors.Is(err, promote.ErrUnsupportedType) {
		t.Fatalf("err %v, want promote.ErrUnsupportedType", err)
	}
}

// A bridge filed when it was drawn stays filed, once, through a Done.
func TestSaveBatchKeepsABridgeFiledOnCreate(t *testing.T) {
	f := newBatchFixture(t)
	person := f.Bare(f.Source, "person")
	event := f.Bare(f.Source, "event")
	promotetest.Save(t, f.C, userID, promote.Input{SubjectID: person.ID})
	promotetest.Save(t, f.C, userID, promote.Input{SubjectID: event.ID})
	f.Participation(f.Source, f.Artifact, person, event, "subject")
	if n := f.bridgeClaims("participation"); n != 1 {
		t.Fatalf("participation claims %d after the connect, want 1", n)
	}

	f.save(promote.Batch{GraphID: f.graph, SeenRevision: f.revision()})
	if n := f.bridgeClaims("participation"); n != 1 {
		t.Fatalf("participation claims %d after the Done, want 1", n)
	}
}

func TestSaveBatchWritesLabels(t *testing.T) {
	// batch runs one Done and returns its changes and error.
	batch := func(f *batchFixture, rows ...promote.BatchRow) ([]rowchange.Change, error) {
		var changes []rowchange.Change
		seen := f.revision()
		_, err := writes.RunChanges(f.C, writes.Op{Action: "promote_batch", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
			var err error
			changes, err = promote.SaveBatch(tx, userID, promote.Batch{GraphID: f.graph, SeenRevision: seen, Rows: rows})
			return changes, err
		})
		return changes, err
	}
	labelOf := func(f *batchFixture, subjectID []byte) string {
		f.T.Helper()
		claim, err := identityclaims.AcceptedEntityForSubject(f.C, subjectID)
		if err != nil {
			f.T.Fatal(err)
		}
		e, err := canonicalentities.Get(f.C, claim.EntityID)
		if err != nil {
			f.T.Fatal(err)
		}
		return e.Label
	}
	promoted := func(f *batchFixture, label string) []byte {
		f.T.Helper()
		s := f.Bare(f.Source, "person")
		id := promotetest.Save(f.T, f.C, userID, promote.Input{SubjectID: s.ID}).Entity.ID
		if label != "" {
			_, err := writes.RunChanges(f.C, writes.Op{Action: "set_label", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
				return canonicalentities.SetLabel(tx, userID, id, label)
			})
			if err != nil {
				f.T.Fatal(err)
			}
		}
		return id
	}
	revisions := func(f *batchFixture) int {
		f.T.Helper()
		db, err := f.C.DB()
		if err != nil {
			f.T.Fatal(err)
		}
		var n int
		if err := db.QueryRow(`SELECT COUNT(*) FROM audit_transactions WHERE action_type = 'promote_batch'`).Scan(&n); err != nil {
			f.T.Fatal(err)
		}
		return n
	}

	t.Run("a new row mints its handle with the trimmed label", func(t *testing.T) {
		f := newBatchFixture(t)
		s := f.Bare(f.Source, "organization")
		changes, err := batch(f, promote.BatchRow{SubjectID: s.ID, Target: promote.TargetNew, Label: " the Smith household "})
		if err != nil {
			t.Fatal(err)
		}
		if got := labelOf(f, s.ID); got != "the Smith household" {
			t.Fatalf("label %q", got)
		}
		var created bool
		for _, c := range changes {
			if c.EntityType == "canonical_entity" && c.Action == rowchange.ActionCreate && c.Fields["label"].New == database.NullString("the Smith household") {
				created = true
			}
		}
		if !created {
			t.Fatalf("no Created change carries the label: %+v", changes)
		}
	})

	t.Run("a join onto an unlabelled handle sets its label in the same revision", func(t *testing.T) {
		f := newBatchFixture(t)
		handle := promoted(f, "")
		s := f.Bare(f.Source, "person")
		before := revisions(f)
		changes, err := batch(f, promote.BatchRow{SubjectID: s.ID, Target: promote.TargetHandle, EntityID: handle, Label: "Mother of James"})
		if err != nil {
			t.Fatal(err)
		}
		if got := labelOf(f, s.ID); got != "Mother of James" {
			t.Fatalf("label %q", got)
		}
		var updated bool
		for _, c := range changes {
			if c.EntityType == "canonical_entity" && c.Action == rowchange.ActionUpdate {
				updated = true
			}
		}
		if !updated {
			t.Fatalf("no Updated change for the label: %+v", changes)
		}
		if got := revisions(f) - before; got != 1 {
			t.Fatalf("revisions %d, want 1", got)
		}
	})

	t.Run("a join onto a labelled handle keeps its label", func(t *testing.T) {
		f := newBatchFixture(t)
		handle := promoted(f, "X")
		s := f.Bare(f.Source, "person")
		if _, err := batch(f, promote.BatchRow{SubjectID: s.ID, Target: promote.TargetHandle, EntityID: handle, Label: "Y"}); err != nil {
			t.Fatal(err)
		}
		if got := labelOf(f, s.ID); got != "X" {
			t.Fatalf("label %q, want X", got)
		}
	})

	t.Run("the first of two rows joining one unlabelled handle names it", func(t *testing.T) {
		f := newBatchFixture(t)
		handle := promoted(f, "")
		a, b := f.Bare(f.Source, "person"), f.Bare(f.Source, "person")
		_, err := batch(f,
			promote.BatchRow{SubjectID: a.ID, Target: promote.TargetHandle, EntityID: handle, Label: "A"},
			promote.BatchRow{SubjectID: b.ID, Target: promote.TargetHandle, EntityID: handle, Label: "B"})
		if err != nil {
			t.Fatal(err)
		}
		if got := labelOf(f, b.ID); got != "A" {
			t.Fatalf("label %q, want A", got)
		}
	})

	t.Run("a blank label writes none", func(t *testing.T) {
		f := newBatchFixture(t)
		s := f.Bare(f.Source, "person")
		if _, err := batch(f, promote.BatchRow{SubjectID: s.ID, Target: promote.TargetNew, Label: "  "}); err != nil {
			t.Fatal(err)
		}
		if got := labelOf(f, s.ID); got != "" {
			t.Fatalf("label %q", got)
		}
	})

	t.Run("a skip row with a label is refused and writes nothing", func(t *testing.T) {
		f := newBatchFixture(t)
		s, other := f.Bare(f.Source, "person"), f.Bare(f.Source, "person")
		_, err := batch(f,
			promote.BatchRow{SubjectID: other.ID, Target: promote.TargetNew},
			promote.BatchRow{SubjectID: s.ID, Target: promote.TargetSkip, Label: "Y"})
		if !errors.Is(err, promote.ErrInvalid) {
			t.Fatalf("err %v, want ErrInvalid", err)
		}
		if f.hasClaim(other.ID) || f.hasClaim(s.ID) {
			t.Fatal("a claim was written")
		}
	})
}
