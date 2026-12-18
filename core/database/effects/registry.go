package effects

import (
	"slices"

	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
)

// SearchDoc is one reprojection: Kind says which document, Path says whose ids.
// Kind is the catalog Kind of the ids a projector takes, not the kind column of
// catalog_search_docs: KindCanonicalEntity ids are handles of four document
// kinds. Path ends at the table of Kind.
type SearchDoc struct {
	Kind catalogmodel.Kind
	Path Path
}

// SearchIDs is a resolved search reprojection: one document kind and its ids.
type SearchIDs struct {
	Kind catalogmodel.Kind
	IDs  [][]byte
}

// Read names a partial read the app keeps per key: a write that moves its
// rows reports the key ids (the rows of KeyTable), and the app refreshes only
// those: a cache follows an id by its own key, or by the ids its value holds
// (field_boards: the boards that hold the field). The values are the wire keys (WriteEffects.reads) and Swift's CatalogRead raw
// values.
type Read string

const (
	// ReadCitations: the citation counts and the citations by Artifact of a
	// graph.
	ReadCitations Read = "citations"
	// ReadCitationBoards: the Citation boards of a graph's Citations: their own
	// and inherited metadata values, and which of them the source list misses.
	ReadCitationBoards Read = "citation_boards"
	// ReadEvidenceGraphProgress: the Subject, filed and Observation counts of
	// a graph.
	ReadEvidenceGraphProgress Read = "evidence_graph_progress"
	// ReadFieldBoards: every board entry that embeds a metadata field, keyed by the
	// field: a field's own row was rewritten, so the app reloads the cached pages
	// and lists whose boards hold it, as it does for a deleted field.
	ReadFieldBoards Read = "field_boards"
	// ReadEvidenceGraphs: the graphs of a Source, with their linked Artifacts
	// (the graph list).
	ReadEvidenceGraphs Read = "evidence_graphs"
	// ReadSourceBoards: the metadata boards a Source's page holds: its own, each
	// Artifact's and each graph's. Moved when the Source's values change (the
	// boards below inherit them) or when the Source changes type.
	ReadSourceBoards Read = "source_boards"
	// ReadPropertyTerms: the terms of a Property (the term list).
	ReadPropertyTerms Read = "property_terms"
	// ReadSourceHoldings: what a Source holds: moved when an Artifact or an
	// Evidence graph joins or leaves it, or an Artifact's file changes.
	ReadSourceHoldings Read = "source_holdings"
	// ReadSourceRecords: the words of a Source: its row, its date, its Artifacts'
	// labels and files, its credibility (the Source records entry and the app's page
	// inputs). A table the record gains adds its path here.
	ReadSourceRecords Read = "source_records"
)

// KeyTable is the table whose ids key the read: Evidence graphs for
// citations, citation_boards and evidence_graph_progress, Sources for evidence_graphs,
// source_boards, source_holdings and source_records, metadata fields for
// field_boards, Properties for property_terms. "" for an unknown read.
func (r Read) KeyTable() string {
	switch r {
	case ReadCitations, ReadCitationBoards, ReadEvidenceGraphProgress:
		return "evidence_graphs"
	case ReadEvidenceGraphs, ReadSourceBoards, ReadSourceHoldings, ReadSourceRecords:
		return "sources"
	case ReadFieldBoards:
		return "source_metadata_fields"
	case ReadPropertyTerms:
		return "properties"
	}
	return ""
}

// Reads is every keyed read, in the order Set.Reads reports them.
var Reads = []Read{ReadCitations, ReadCitationBoards, ReadEvidenceGraphProgress, ReadEvidenceGraphs, ReadFieldBoards, ReadPropertyTerms, ReadSourceBoards, ReadSourceHoldings, ReadSourceRecords}

// DeletedEntities is every Entity that reports deleted ids (an entry with a
// non-zero Effect.Deleted), sorted: the wire keys of Set.Deleted.
func DeletedEntities() []string {
	var out []string
	for _, e := range registry {
		if !e.Deleted.zero() && !slices.Contains(out, e.Entity) {
			out = append(out, e.Entity)
		}
	}
	slices.Sort(out)
	return out
}

// ReadPath is one keyed read: Read says which, Path says whose key ids (it
// ends at Read.KeyTable()).
type ReadPath struct {
	Read Read
	Path Path
}

// ReadIDs is a resolved keyed read: one read and its key ids.
type ReadIDs struct {
	Read Read
	IDs  [][]byte
}

// DeletedIDs is the ids of one entity a batch deleted. Entity is the
// Effect.Entity of the table the rows were in.
type DeletedIDs struct {
	Entity string
	IDs    [][]byte
}

// List names a catalog-wide fact a write changed that no row id names: a list
// the app caches whole, or the sidebar counts. The values are the wire keys
// (WriteEffects.lists) and Swift's CatalogList raw values.
type List string

const (
	// ListSourceVocabulary: a Source type was created, or its `label`,
	// `description` or `icon_key` was written, or a metadata field was written (a
	// type delete reports Deleted and metadata_field_usage).
	ListSourceVocabulary List = "source_vocabulary"
	// ListPropertyVocabulary: a subject type, Property or Property term label,
	// or a subject type's Property binding, changed.
	ListPropertyVocabulary List = "property_vocabulary"
	// ListPropertyUsage: an Observation was created, deleted or moved to
	// another Property, or a Property term was written, so the Properties
	// page's used-by counts may have changed.
	ListPropertyUsage List = "property_usage"
	// ListMetadataFieldUsage: a metadata value was created or deleted on a
	// Source, Artifact, Evidence graph or Citation, or a Source type whose citation
	// formats can name fields was deleted or a Source type's `citation_full`,
	// `citation_short` or `citation_list` was written, so the field list's usedBy
	// counts changed. An edit of a held value moves no count.
	ListMetadataFieldUsage List = "metadata_field_usage"
	// ListSourceTypeUsage: a Source was created, deleted or moved to another
	// type, so a Source type's usedBy count changed.
	ListSourceTypeUsage List = "source_type_usage"
	// ListCounts: a Source or a handle (of any type) was created, deleted or
	// merged, so a sidebar count may have changed.
	ListCounts List = "counts"
	// ListNameRules: a name alias table or a name format profile changed (a
	// member, role, part, weight or default switch is reported as an update of
	// its parent). Nothing in the app follows it yet.
	ListNameRules List = "name_rules"
)

// Lists is every catalog-wide list, in the order Set.Lists reports them.
var Lists = []List{ListSourceVocabulary, ListPropertyVocabulary, ListPropertyUsage, ListMetadataFieldUsage, ListSourceTypeUsage, ListCounts, ListNameRules}

// ListPath names a catalog-wide list and the Path that moves it: a change
// moves List when Path returns an id for it.
type ListPath struct {
	List List
	Path Path
}

// Set is what a batch of changes touches. Empty Handles or Search means that
// job has nothing to do. Lists and Structure are the catalog-wide fields.
type Set struct {
	Handles [][]byte
	// Relabeled are the handles whose research label the batch changed
	// (Effect.Relabeled); a subset of Handles. No recompute moves it, yet the
	// rows composed from the handle show it, so they are treated as moved.
	Relabeled [][]byte
	// EvidenceGraphs are the Evidence graphs whose loaded rows changed
	// (Effect.EvidenceGraph): graphcache drops each.
	EvidenceGraphs [][]byte
	// PatchedEvidenceGraphs is the subset of EvidenceGraphs named only by
	// GraphRowsInReply changes: the write's reply carries their rows, so the
	// app patches its cached graph instead of reloading it.
	PatchedEvidenceGraphs [][]byte
	// Reads are the keyed partial reads a batch moved, each with the key ids
	// it moved them for (Effect.Reads), in the order of Reads.
	Reads []ReadIDs
	// SourceScopes are the Sources whose last activity a change moves
	// (Effect.SourceScope), the audit source scope.
	SourceScopes [][]byte
	// HandleScopes are the handles whose canonical_entity audit scope the
	// batch moves (Effect.HandleScope); Handles is the recompute set.
	HandleScopes [][]byte
	// Deleted are the ids the batch deleted, by entity (Effect.Deleted), in
	// the order each entity first appears and then in change order. A merge
	// updates a handle and is not listed.
	Deleted []DeletedIDs
	Search  []SearchIDs
	// Lists are the catalog-wide lists the batch changed, deduped, in the
	// order of Lists.
	Lists []List
	// Structure is set when the graph cache drops whole; it is not a list.
	Structure bool
	// SummaryDeps are the rows the input index found for the handles the write
	// moved, plus the ends of the links that changed
	// (searchindex.ReprojectChanged). Run fills it. The graph cache drops
	// their stored rows with Handles', and the app reloads their pages.
	SummaryDeps [][]byte
	// LinkEnds are the old and new ends of every link the write changed, as
	// keys: {end, bridge, endpoint} for each end the search index recorded for
	// a removed or re-pointed link and each end of a live one that moved
	// (searchindex.ReprojectChanged). Run fills it. A commit moves them, so a
	// value that read a link list at one of them leaves, whatever nodes are
	// loaded.
	LinkEnds []InputKey
}

// Effect is what a change to one table touches. An empty field means that job
// is unaffected. Unaudited is an explicit entry for a table outside the skip
// bucket that is not recorded; it may declare Search and nothing else.
type Effect struct {
	Entity string
	// IDColumn is the column a change's EntityID names, for a table whose key
	// is composite and has no id of its own. Empty means the catalog model's
	// PK, else id. IDColumnOf answers it.
	IDColumn string
	// EvidenceGraph is the Evidence graph whose loaded rows this change moves
	// (a Path that ends at evidence_graphs): graphcache drops it. A table the
	// graph cache does not load leaves it empty.
	EvidenceGraph Path
	// GraphRowsInReply, when set, means every write of this table returns its
	// rows as the graph read builds them, or names what it deleted, so the app
	// patches its cached graph. Resolve lists the graphs EvidenceGraph names in
	// Set.PatchedEvidenceGraphs too, unless an unflagged change names them. It
	// needs EvidenceGraph.
	GraphRowsInReply bool
	// Reads are the keyed partial reads this change moves, each with a Path
	// that ends at the read's KeyTable.
	Reads []ReadPath
	// SourceScope is the Source whose last activity (audit source scope) this
	// change moves.
	SourceScope Path
	Handles     Path
	// Relabeled is the handles whose research label this change sets or
	// clears. The input index finds the rows composed from them as it does for
	// a handle whose values moved (searchindex.ReprojectChanged), because a
	// label is no value row for the recompute to compare.
	Relabeled Path
	// HandleScope is the handles whose canonical_entity audit scope this
	// change moves; Handles is the recompute set.
	HandleScope Path
	// Deleted is the ids of this entry's own table that this change deleted (a
	// Path guarded by onDelete that ends at the table), reported under
	// Entity: the app learns from a write's effects which rows are gone.
	Deleted Path
	Search  []SearchDoc
	// Lists are the catalog-wide lists a change to the table moves, each with
	// the Path that says which changes move it: the list moves when its path
	// returns an id, as Structure does.
	Lists     []ListPath
	Structure Path
	Unaudited bool
}

// Has reports whether the batch changed the list.
func (s Set) Has(l List) bool {
	for _, got := range s.Lists {
		if got == l {
			return true
		}
	}
	return false
}

// IDsOf is the ids of every entry whose Read is r, in order.
func (s Set) IDsOf(r Read) [][]byte {
	var ids [][]byte
	for _, got := range s.Reads {
		if got.Read == r {
			ids = append(ids, got.IDs...)
		}
	}
	return ids
}

// DeletedOf is the ids of every entity of kind the batch deleted, in order, nil
// for none.
func (s Set) DeletedOf(kind catalogmodel.Kind) [][]byte {
	var ids [][]byte
	for _, d := range s.Deleted {
		if d.Entity == string(kind) {
			ids = append(ids, d.IDs...)
		}
	}
	return ids
}

// Handle queries mirror autoreconciler. They stay here so the registry can
// name them before anything calls Handles.
const (
	sqlHandlesForCitation = `SELECT DISTINCT ic.entity_id FROM identity_claims ic
		JOIN observations o ON o.subject_id = ic.subject_id
		WHERE ic.status IN ('accepted', 'provisional') AND o.citation_id = ?`

	sqlHandlesForProperty = `SELECT DISTINCT ic.entity_id FROM identity_claims ic
		JOIN observations o ON o.subject_id = ic.subject_id
		WHERE ic.status IN ('accepted', 'provisional') AND o.property_id = ?`
	sqlHandlesForTerm = `SELECT DISTINCT ic.entity_id FROM identity_claims ic
		JOIN observations o ON o.subject_id = ic.subject_id
		WHERE ic.status IN ('accepted', 'provisional') AND o.value_term_id = ?`
)

// sqlGraphsForUnknownFieldValues is a metadata field to the Evidence graphs of
// the Observations of the Citations that hold an Unknown value of it: the walk
// of citationObservationGraphs in one query. Only an Unknown value prints the
// field's unknown text, and graphfill reads only Citation values.
const sqlGraphsForUnknownFieldValues = `SELECT DISTINCT s.graph_id FROM citation_metadata cm
	JOIN observations o ON o.citation_id = cm.citation_id
	JOIN subjects s ON s.id = o.subject_id
	WHERE cm.field_id = ? AND cm.is_unknown = 1`

// membersOf is a subject to its accepted and provisional handles.
var membersOf = across("identity_claims", "subject_id", "entity_id", "accepted", "provisional")

// observationMembers is an Observation to the handles of its Subject.
var observationMembers = from("subject_id", membersOf)

// valueMembers is a value row to the handles of the Subjects whose
// Observations hold it in col.
func valueMembers(col string) Path {
	return chain(inbound("observations", col), field("subject_id"), membersOf)
}

// observationGraph is an Observation to the Evidence graph of its Subject.
var observationGraph = up("subject_id", "graph_id")

// subjectGraph is a Subject to its Evidence graph.
var subjectGraph = field("graph_id")

// claimGraph is an Identity Claim to the Evidence graph of its Subject.
var claimGraph = from("subject_id", field("graph_id"))

// graphsOfSource is a path ending at a Source, to every Evidence graph of it.
func graphsOfSource(p Path) Path {
	return chain(p, inbound("evidence_graphs", "source_id"))
}

// valueGraph is a value row to the Evidence graphs of the Observations that
// hold it in col.
func valueGraph(col string) Path {
	return chain(inbound("observations", col), observationGraph)
}

// citationObservationGraphs is a Citation to the Evidence graphs of its
// Observations.
var citationObservationGraphs = chain(inbound("observations", "citation_id"), observationGraph)

// valueSource is a value row to the Source of the Observations that hold it
// in col, through each Observation's Citation. SourceScope walks it;
// EvidenceGraph walks valueGraph, through the Observation's Subject.
func valueSource(col string) Path {
	return chain(inbound("observations", col), up("citation_id", "artifact_id", "source_id"))
}

// ownedValue is the effect of a value row an Observation owns in col: the
// change carries the Evidence graphs, the Source and the handles of the
// Observations that hold it. Each sourceOwners path adds a further owner of the
// row, a Source that holds it in its own column, and so ends at sources: it
// joins the Sources the change reaches (SourceScope) and moves that Source's
// record (ReadSourceRecords).
func ownedValue(entity, col string, sourceOwners ...Path) Effect {
	source := valueSource(col)
	reads := []ReadPath{{ReadCitations, valueGraph(col)}}
	if len(sourceOwners) > 0 {
		source = union(append([]Path{source}, sourceOwners...)...)
		for _, owner := range sourceOwners {
			reads = append(reads, ReadPath{ReadSourceRecords, owner})
		}
	}
	return Effect{
		Entity:           entity,
		EvidenceGraph:    valueGraph(col),
		GraphRowsInReply: true,
		Reads:            reads,
		SourceScope:      source,
		Handles:          valueMembers(col),
		HandleScope:      valueMembers(col),
	}
}

// observers is the handles whose members point at a subject.
var observers = chain(
	inbound("observations", "value_subject_id"),
	field("subject_id"),
	membersOf,
)

var registry = map[string]Effect{
	"sources": {
		Entity: "source",
		// A type change restates the Source's page and its graphs' Citation boards
		// (the board's suggestions follow the type). A create has no cached page and a
		// delete reports Deleted, so only an update of source_type_id names them.
		Reads: []ReadPath{
			{ReadSourceRecords, self()},
			{ReadSourceBoards, onUpdate(onField("source_type_id", self()))},
			{ReadCitationBoards, onUpdate(onField("source_type_id", graphsOfSource(self())))},
		},
		SourceScope: self(),
		Search: []SearchDoc{
			{Kind: catalogmodel.KindSource, Path: self()},
			{Kind: catalogmodel.KindEvidenceGraph, Path: onField("title", graphsOfSource(self()))},
		},
		Deleted: onDelete(self()),
		// A create, a delete or a type change moves the sidebar count and the
		// type's usage; a rename or cover change moves neither.
		Lists: []ListPath{
			{ListCounts, onCreateDeleteOrField("source_type_id", self())},
			{ListSourceTypeUsage, onCreateDeleteOrField("source_type_id", self())},
		},
	},
	"source_notes": {
		Entity:      "source_note",
		Deleted:     onDelete(self()),
		SourceScope: field("source_id"),
		Search:      []SearchDoc{{Kind: catalogmodel.KindSource, Path: field("source_id")}},
	},
	// The metadata tables' Entity, SourceScope and Lists come from
	// catalogmodel.MetadataTables (metadataEffects); only extras are listed.
	// Every value table reports citation_boards: a value moves the board of the
	// Citations at and below its owner, which the graphs name.
	"source_metadata": {
		Reads: []ReadPath{
			{ReadSourceBoards, field("source_id")},
			{ReadCitationBoards, graphsOfSource(field("source_id"))},
		},
		Search: []SearchDoc{{Kind: catalogmodel.KindSource, Path: field("source_id")}},
	},
	"artifact_metadata": {
		Reads: []ReadPath{{ReadCitationBoards, from("artifact_id", chain(inbound("citations", "artifact_id"), field("graph_id")))}},
	},
	"evidence_graph_metadata": {
		Reads: []ReadPath{{ReadCitationBoards, field("graph_id")}},
	},
	"source_credibility_assessments": {
		Entity:      "source_credibility_assessment",
		Reads:       []ReadPath{{ReadSourceRecords, field("source_id")}},
		SourceScope: field("source_id"),
		Handles:     onField("credibility_grade_id", from("source_id", chain(inbound("subjects", "source_id"), membersOf))),
		Search:      []SearchDoc{{Kind: catalogmodel.KindSource, Path: field("source_id")}},
	},
	"source_metadata_layout": {
		Search: []SearchDoc{{Kind: catalogmodel.KindSource, Path: field("source_id")}},
	},
	// A Citation's value names the graphs its Citation's Observations show.
	"citation_metadata": {
		EvidenceGraph: from("citation_id", citationObservationGraphs),
		Reads:         []ReadPath{{ReadCitationBoards, up("citation_id", "graph_id")}},
	},
	// A reorder or dismiss moves the board's rows without a value.
	"citation_metadata_layout": {
		Reads: []ReadPath{{ReadCitationBoards, up("citation_id", "graph_id")}},
	},
	// An Artifact's own fields move no loaded graph row and no citation
	// membership: its Citations and Observations carry their own graphs. A
	// change of Source moves what its Citations' boards inherit.
	"artifacts": {
		Entity: "artifact",
		Reads: []ReadPath{
			{ReadSourceRecords, field("source_id")},
			{ReadSourceHoldings, union(onField("source_id", field("source_id")), onField("file_id", field("source_id")))},
			{ReadCitationBoards, onField("source_id", chain(inbound("citations", "artifact_id"), field("graph_id")))},
		},
		SourceScope: field("source_id"),
		Deleted:     onDelete(self()),
		Search:      []SearchDoc{{Kind: catalogmodel.KindSource, Path: field("source_id")}},
	},
	"citations": {
		Entity:        "citation",
		EvidenceGraph: citationObservationGraphs,
		// A Citation belongs to the one graph it was made in.
		Reads:       []ReadPath{{ReadCitations, field("graph_id")}},
		SourceScope: up("artifact_id", "source_id"),
		Handles:     onField("transcription_uncertain", sqlPath("canonical_entities", sqlHandlesForCitation)),
	},
	"citation_notes": {Entity: "citation_note", SourceScope: up("citation_id", "artifact_id", "source_id")},
	"observations": {
		Entity:           "observation",
		EvidenceGraph:    observationGraph,
		GraphRowsInReply: true,
		Reads: []ReadPath{
			{ReadCitations, observationGraph},
			{ReadEvidenceGraphProgress, observationGraph},
		},
		Lists:       []ListPath{{ListPropertyUsage, onCreateDeleteOrField("property_id", self())}},
		SourceScope: up("citation_id", "artifact_id", "source_id"),
		Handles:     observationMembers,
		HandleScope: observationMembers,
		Deleted:     onDelete(self()),
	},
	"observation_notes": {
		Entity:      "observation_note",
		SourceScope: up("observation_id", "citation_id", "artifact_id", "source_id"),
		HandleScope: chain(up("observation_id", "subject_id"), membersOf),
	},
	"subjects": {
		Entity:        "subject",
		EvidenceGraph: subjectGraph,
		Reads:         []ReadPath{{ReadEvidenceGraphProgress, subjectGraph}},
		SourceScope:   field("source_id"),
		// A loaded handle node caches each member's source_id, so a Subject
		// that changes Source reloads its handles.
		Handles: onField("source_id", membersOf),
	},
	"evidence_graphs": {
		Entity:        "evidence_graph",
		EvidenceGraph: self(),
		Reads: []ReadPath{
			{ReadEvidenceGraphs, field("source_id")},
			{ReadSourceHoldings, onField("source_id", field("source_id"))},
			// A change of Source moves what the graph's boards inherit.
			{ReadCitationBoards, onField("source_id", self())},
		},
		SourceScope: field("source_id"),
		Search:      []SearchDoc{{Kind: catalogmodel.KindEvidenceGraph, Path: self()}},
		Deleted:     onDelete(self()),
	},
	"evidence_graph_artifacts": {
		Entity:      "evidence_graph_artifact",
		IDColumn:    "graph_id",
		Reads:       []ReadPath{{ReadEvidenceGraphs, up("graph_id", "source_id")}},
		SourceScope: up("graph_id", "source_id"),
	},
	"files": {
		Entity:      "file",
		SourceScope: chain(inbound("artifacts", "file_id"), field("source_id")),
		Search:      []SearchDoc{{Kind: catalogmodel.KindSource, Path: chain(inbound("artifacts", "file_id"), field("source_id"))}},
	},
	"date_values":      ownedValue("date_value", "value_date_id", inbound("sources", "date_value_id")),
	"name_values":      ownedValue("name_value", "value_name_id"),
	"depiction_values": ownedValue("depiction_value", "value_depiction_id"),
	"source_types": {
		Entity:  "source_type",
		Deleted: onDelete(self()),
		// A type delete reports Deleted: the types list drops the row with one
		// patch, and the field list's usedBy (a citation format names fields)
		// follows metadata_field_usage, so source_vocabulary does not move. A
		// format-only write moves metadata_field_usage and nothing else; a
		// label, description or icon write moves source_vocabulary.
		Lists: []ListPath{
			{ListSourceVocabulary, union(onCreate(self()), onUpdate(union(
				onField("label", self()), onField("description", self()), onField("icon_key", self()))))},
			{ListMetadataFieldUsage, union(onDelete(self()),
				onField("citation_full", self()), onField("citation_short", self()), onField("citation_list", self()))},
		},
		// Each path lists the type columns its document reads, so a format-only
		// change (citation_*) reprojects nothing. The type document is
		// searchindex.ReprojectSourceType; the Source document, ReprojectSource.
		Search: []SearchDoc{
			{Kind: catalogmodel.KindSourceType, Path: union(
				onField("label", self()), onField("description", self()), onField("icon_key", self()))},
			{Kind: catalogmodel.KindSource, Path: union(
				onField("label", inbound("sources", "source_type_id")),
				onField("icon_key", inbound("sources", "source_type_id")))},
		},
	},
	"source_metadata_fields": {
		Entity:  "metadata_field",
		Deleted: onDelete(self()),
		Lists:   []ListPath{{ListSourceVocabulary, self()}},
		// A board entry embeds the whole field, so any update restates the boards
		// that hold it. A create is on no board yet; a delete reports Deleted.
		Reads: []ReadPath{{ReadFieldBoards, onUpdate(self())}},
		Search: []SearchDoc{
			{Kind: catalogmodel.KindMetadataField, Path: self()},
			// A Source document copies the label into its metadata: lines
			// (searchindex.ReprojectSource). The key is immutable.
			{Kind: catalogmodel.KindSource, Path: onField("label", chain(inbound("source_metadata", "field_id"), field("source_id")))},
		},
		// Only an Unknown Citation value prints the unknown text, in a loaded graph.
		EvidenceGraph: onField("unknown_text", sqlPath("evidence_graphs", sqlGraphsForUnknownFieldValues)),
	},
	"subject_types": {Entity: "subject_type", Lists: []ListPath{{ListPropertyVocabulary, self()}}},
	"properties": {
		Entity:  "property",
		Lists:   []ListPath{{ListPropertyVocabulary, self()}},
		Handles: onField("cardinality", sqlPath("canonical_entities", sqlHandlesForProperty)),
	},
	"property_terms": {
		Entity: "property_term",
		Lists:  []ListPath{{ListPropertyVocabulary, self()}, {ListPropertyUsage, self()}},
		Reads:  []ReadPath{{ReadPropertyTerms, field("property_id")}},
		// A neutral term reconciles differently, so the handles that observe
		// it are recomputed.
		Handles: onField("neutral", sqlPath("canonical_entities", sqlHandlesForTerm)),
		// A handle document copies a type term's label into an Event's title
		// and alias line and an Organization's alias line
		// (searchindex.ReprojectHandles). It moves no reconciled value, so the
		// handles are reprojected, not recomputed.
		Search: []SearchDoc{{Kind: catalogmodel.KindCanonicalEntity, Path: onField("label", sqlPath("canonical_entities", sqlHandlesForTerm))}},
		Structure: union(
			onField("directed", self()),
			onField("inverse_key", self()),
			onField("neutral", self()),
		),
	},
	"canonical_entities": {
		Entity: "canonical_entity", Handles: self(), HandleScope: self(),
		Relabeled: onField("label", self()),
		Deleted:   onDelete(self()),
		// The sidebar counts filter merged_into_id IS NULL, so a merge moves
		// them; an update of any other field does not.
		Lists: []ListPath{{ListCounts, onCreateDeleteOrField("merged_into_id", self())}},
	},
	"identity_claims": {
		Entity:        "identity_claim",
		EvidenceGraph: claimGraph,
		Reads:         []ReadPath{{ReadEvidenceGraphProgress, claimGraph}},
		Handles: union(
			field("entity_id"),
			onStatus("accepted", from("subject_id", observers)),
		),
		HandleScope: field("entity_id"),
	},

	"source_credibility_grades":   {Entity: "source_credibility_grade", Unaudited: true},
	"users":                       {Unaudited: true},
	"subject_positions":           {Entity: "subject_position", Unaudited: true},
	"subject_type_properties":     {Entity: "subject_type_property", IDColumn: "property_id", Lists: []ListPath{{ListPropertyVocabulary, self()}}},
	"source_type_metadata_fields": {Entity: "source_type_metadata_field", Unaudited: true},
	"name_value_parts":            {Unaudited: true},
	"name_format_profiles":        {Entity: "name_format_profile", Lists: []ListPath{{ListNameRules, self()}}},
	"name_format_profile_parts":   {Unaudited: true},
	"name_format_profile_roles":   {Unaudited: true},
	"name_format_profile_weights": {Unaudited: true},
	"name_alias_tables":           {Entity: "name_alias_table", Lists: []ListPath{{ListNameRules, self()}}},
	"name_alias_members":          {Unaudited: true},
	"name_alias_roles":            {Unaudited: true},
	"project_settings":            {Unaudited: true},
	"file_derivatives": {
		Entity:    "file_derivative",
		Unaudited: true,
		// A new thumbnail moves the search documents of the Sources holding
		// its source File, which show its path.
		Search: []SearchDoc{{Kind: catalogmodel.KindSource, Path: chain(field("source_file_id"), inbound("artifacts", "file_id"), field("source_id"))}},
	},
}

// entityTable maps an entity type to its catalog table, and tableEntity is the
// reverse. Both are filled in init.
var entityTable, tableEntity map[string]string

// tableIDColumn maps a table to its Effect's IDColumn; filled in init.
var tableIDColumn map[string]string

// EntityOf is the entity type a catalog table's changes carry; ok is false for
// a table with none. It reads tableEntity, filled in init, so no initializer of
// this package may call it.
func EntityOf(table string) (string, bool) {
	entity, ok := tableEntity[table]
	return entity, ok
}

// IDColumnOf is the column of a table whose value a change's EntityID carries:
// the Effect's IDColumn, else the catalog model's PK, else id. It reads
// tableIDColumn, filled in init, so no initializer of this package may call it.
func IDColumnOf(table string) string {
	if col := tableIDColumn[table]; col != "" {
		return col
	}
	if t, ok := catalogmodel.TableNamed(table); ok && t.PK != "" {
		return t.PK
	}
	return "id"
}

// metadataEffects fills the owned fields of every metadata level's values and
// layout entries in reg: Entity, IDColumn, SourceScope, and for the values table Lists.
// An entry in reg may carry extras such as Search but
// not an owned field. A value held or released moves the field list's usedBy;
// an edit does not. A bad list panics.
func metadataEffects(list []catalogmodel.MetadataLevelTables, reg map[string]Effect) {
	for _, e := range list {
		var scope Path
		if len(e.Ups) == 0 {
			scope = field(e.OwnerColumn)
		} else {
			path, err := catalogmodel.SourcePath(list, e.Level)
			if err != nil {
				panic(err)
			}
			cols := []string{e.OwnerColumn}
			for _, p := range path[:len(path)-1] {
				cols = append(cols, p.SourceUp().Column)
			}
			scope = up(cols...)
		}
		for _, table := range []string{e.Values, e.Layout} {
			eff := reg[table]
			if eff.Entity != "" || eff.IDColumn != "" || !eff.SourceScope.zero() || eff.Lists != nil {
				panic("effects: " + table + " sets a field metadataEffects owns")
			}
			eff.Entity = table
			if table == e.Layout {
				eff.IDColumn = "field_id"
			}
			eff.SourceScope = scope
			if table == e.Values {
				eff.Lists = []ListPath{{ListMetadataFieldUsage, onCreateDelete(self())}}
			}
			reg[table] = eff
		}
	}
}

func init() {
	metadataEffects(catalogmodel.MetadataTables, registry)
	seen := map[string]struct{}{}
	byEntity := map[string]string{}
	for _, t := range catalogmodel.Tables {
		if t.Bucket == catalogmodel.BucketSkip {
			if _, ok := registry[t.Name]; ok {
				panic("effects: skip table has an entry: " + t.Name)
			}
			continue
		}
		eff, ok := registry[t.Name]
		if !ok {
			panic("effects: no entry for " + t.Name)
		}
		if err := eff.validate(t.Name); err != nil {
			panic(err)
		}
		if eff.Entity != "" {
			if prev, ok := byEntity[eff.Entity]; ok {
				panic("effects: entity " + eff.Entity + " on " + prev + " and " + t.Name)
			}
			byEntity[eff.Entity] = t.Name
		}
		seen[t.Name] = struct{}{}
	}
	for name := range registry {
		if _, ok := seen[name]; !ok {
			panic("effects: entry for unknown table " + name)
		}
	}
	entityTable = byEntity
	tableIDColumn = map[string]string{}
	for name, eff := range registry {
		if eff.IDColumn != "" {
			tableIDColumn[name] = eff.IDColumn
		}
	}
	tableEntity = make(map[string]string, len(byEntity))
	for entity, table := range byEntity {
		tableEntity[table] = entity
	}
}

// paths lists every path field of the effect.
func (e Effect) paths() []Path {
	out := []Path{e.EvidenceGraph, e.SourceScope, e.Handles, e.Relabeled, e.HandleScope, e.Deleted, e.Structure}
	for _, r := range e.Reads {
		out = append(out, r.Path)
	}
	return out
}

func (e Effect) validate(table string) error {
	if !e.Unaudited && e.Entity == "" {
		return errf("%s: audited entry has no Entity", table)
	}
	if e.GraphRowsInReply && (e.Unaudited || e.EvidenceGraph.zero()) {
		return errf("%s: GraphRowsInReply without EvidenceGraph", table)
	}
	if e.Unaudited {
		// An Unaudited entry is not recorded, so it names no scope, handle,
		// list or read; it may still say which search documents it moves.
		for _, p := range e.paths() {
			if !p.zero() {
				return errf("%s: Unaudited entry has effects besides Search", table)
			}
		}
		if len(e.Lists) > 0 || len(e.Reads) > 0 {
			return errf("%s: Unaudited entry has effects besides Search", table)
		}
		return e.validateSearch(table)
	}
	for _, r := range e.Reads {
		if !slices.Contains(Reads, r.Read) {
			return errf("%s: undeclared read %q", table, r.Read)
		}
		if r.Path.zero() {
			return errf("%s: read %q has no path", table, r.Read)
		}
		if end, err := r.Path.check(table); err == nil && end != r.Read.KeyTable() {
			return errf("%s: read %q ends at %s, want %s", table, r.Read, end, r.Read.KeyTable())
		}
	}
	if !e.Deleted.zero() {
		if e.Entity == "" {
			return errf("%s: Deleted without an Entity to report under", table)
		}
		if end, err := e.Deleted.check(table); err == nil && end != table {
			return errf("%s: deleted ids end at %s, want its own table", table, end)
		}
	}
	for _, lp := range e.Lists {
		if !slices.Contains(Lists, lp.List) {
			return errf("%s: undeclared list %q", table, lp.List)
		}
		if lp.Path.zero() {
			return errf("%s: list %q has no path", table, lp.List)
		}
		if _, err := lp.Path.check(table); err != nil {
			return errf("%s: list %q: %v", table, lp.List, err)
		}
	}
	for _, p := range e.paths() {
		if p.zero() {
			continue
		}
		if _, err := p.check(table); err != nil {
			return errf("%s: %v", table, err)
		}
	}
	return e.validateSearch(table)
}

// validateSearch checks the search documents an entry declares.
func (e Effect) validateSearch(table string) error {
	for _, doc := range e.Search {
		if doc.Kind == "" || doc.Path.zero() {
			return errf("%s: search doc is incomplete", table)
		}
		docTable, ok := catalogmodel.TableOf(doc.Kind)
		if !ok {
			return errf("%s: search doc kind %q documents no table", table, doc.Kind)
		}
		end, err := doc.Path.check(table)
		if err != nil {
			return errf("%s search: %v", table, err)
		}
		if end != docTable.Name {
			return errf("%s: search doc %s ends at %s, want %s", table, doc.Kind, end, docTable.Name)
		}
	}
	return nil
}
