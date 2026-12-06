package searchindex

import (
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sqlbatch"
	"github.com/Jake-Robins-Studios/provenencia/core/database/valuerules"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/eventtitle"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// Handle documents (Conclusion layer) are match text from the summary
// composers: the title the list shows, plus the secondary line (a Person's
// life, a Place's names and chain). autoreconciler.RecomputeReported reprojects
// the handles it rewrites and the rows searchindex.ReprojectChanged finds in
// the input index, in the same transaction.
const (
	sqlHandleHeads = `SELECT e.id, e.ref, COALESCE(e.label, ''), st.key, st.origin, e.merged_into_id IS NOT NULL
		FROM canonical_entities e JOIN subject_types st ON st.id = e.subject_type_id
		WHERE e.id IN (`
	sqlAllHandles = `SELECT id FROM canonical_entities ORDER BY id`
)

// newGraph builds the graph one ReprojectHandles call composes its rows on.
// Tests count its calls.
var newGraph = graphcache.Over

// ReprojectHandles rewrites the search documents of the given handles from
// the auto-reconciler cache, and the inputs of their summaries beside them.
// Merged handles, unknown ids, and handles of kinds without a document are
// removed. One graph serves every batch, so a place many events share loads
// once. A reprojection writes documents and inputs, not the value rows the
// graph caches, so the graph stays right for the whole call.
func ReprojectHandles(q database.Execer, entityIDs [][]byte) error {
	ids := database.UniqueBlobIDs(entityIDs)
	if len(ids) == 0 {
		return nil
	}
	return reprojectOn(q, newGraph(q), ids)
}

// reprojectOn is ReprojectHandles on a graph the caller built, so a write that
// has already read the graph composes its rows on it.
func reprojectOn(q database.Execer, g *graphcache.Graph, ids [][]byte) error {
	ids = database.UniqueBlobIDs(ids)
	return sqlbatch.Each(ids, func(batch [][]byte) error {
		return reprojectHandleBatch(q, g, batch)
	})
}

// reprojectAllHandles reprojects every handle (RebuildAll).
func reprojectAllHandles(q database.Execer) error {
	ids, err := database.QueryIDs(q, sqlAllHandles)
	if err != nil {
		return err
	}
	return ReprojectHandles(q, ids)
}

type handleHead struct {
	id, ref, label, kind string
	merged               bool
}

// reprojectHandleBatch writes one batch of handles. The IN list is bounded: ids is one sqlbatch.Each chunk from reprojectOn.
func reprojectHandleBatch(q database.Execer, g *graphcache.Graph, ids [][]byte) error {
	in := database.SQLInPlaceholders(len(ids)) + `)`
	args := database.BlobArgs(ids)

	heads := map[string]handleHead{}
	rows, err := q.Query(sqlHandleHeads+in, args...)
	if err != nil {
		return err
	}
	for rows.Next() {
		var (
			id                  []byte
			h                   handleHead
			typeKey, typeOrigin string
		)
		if err := rows.Scan(&id, &h.ref, &h.label, &typeKey, &typeOrigin, &h.merged); err != nil {
			_ = rows.Close()
			return err
		}
		if vocabkey.IsPrimaryType(typeKey, typeOrigin) {
			h.kind = typeKey
		}
		h.id = database.UUIDString(id)
		heads[string(id)] = h
	}
	err = rows.Err()
	_ = rows.Close()
	if err != nil {
		return err
	}

	summaries, err := loadHandleSummaries(g, heads)
	if err != nil {
		return err
	}

	for _, id := range ids {
		h, ok := heads[string(id)]
		if !ok {
			// Gone: drop any document of any handle kind.
			for _, kind := range vocabkey.PrimaryKinds() {
				if err := Delete(q, kind, database.UUIDString(id)); err != nil {
					return err
				}
			}
			continue
		}
		if h.kind == "" {
			continue
		}
		if h.merged {
			if err := Delete(q, h.kind, h.id); err != nil {
				return err
			}
			continue
		}
		if _, ok := matcherByKind[h.kind]; !ok {
			continue
		}
		cached, err := titleValues(g, h.kind, id)
		if err != nil {
			return err
		}
		if err := Upsert(q, handleDocument(h, id, cached, summaries)); err != nil {
			return err
		}
	}
	return writeInputs(q, g, ids, heads, summaries)
}

// titleValues are the cached values of the kind's title Property (the names a
// summary does not show) in rank order, trimmed, empties dropped. The node is
// the one loadHandleSummaries has already put in g.
func titleValues(g *graphcache.Graph, kind string, id []byte) ([]string, error) {
	key, ok := vocabkey.TitleProperty(kind)
	if !ok {
		return nil, nil
	}
	vocab, err := g.Vocabulary()
	if err != nil {
		return nil, err
	}
	propID := vocab.PropertyID(string(key), vocabkey.OriginProvenencia)
	if propID == nil {
		return nil, nil
	}
	n, err := g.Node(id)
	if err != nil || n == nil {
		return nil, err
	}
	var out []string
	for _, row := range n.Values[string(propID)] {
		var v string
		switch {
		case row.Name != nil:
			name, err := valuecodec.UnmarshalName(row.Name)
			if err != nil {
				return nil, err
			}
			v = name.Form
		case row.HasText:
			v = row.Text
		}
		if v = strings.TrimSpace(v); v != "" {
			out = append(out, v)
		}
	}
	return out, nil
}

func loadHandleSummaries(g *graphcache.Graph, heads map[string]handleHead) (conclusionsummaries.Summaries, error) {
	var w conclusionsummaries.Want
	for key, h := range heads {
		if h.merged {
			continue
		}
		w.Add(h.kind, []byte(key))
	}
	return conclusionsummaries.RowsForSearch(g, w)
}

// handleDocument is match text from the summary the lists use. Other cached
// values of the kind's title Property stay searchable when they are not the
// displayed title.
func handleDocument(h handleHead, id []byte, cached []string, summaries conclusionsummaries.Summaries) Document {
	title, secondary := matchText(h, id, cached, summaries)
	display := title
	if display == "" {
		display = h.ref
	}
	return Document{
		Kind:         h.kind,
		EntityID:     h.id,
		DisplayRef:   h.ref,
		DisplayTitle: display,
		Title:        title,
		Ref:          h.ref,
		Secondary:    strings.Join(secondary, "\n"),
	}
}

// matcherByKind is each primary kind's match text: its title, its secondary
// lines, the alternate spellings the shared label step reads, and the title
// source of its summary row, empty when the handle has no summary row
// (matchText then titles it by its label, else its ref, and gives the label to
// a handle that source says the label titles). A kind with no entry gets no
// document.
var matcherByKind = map[string]func(id []byte, cached []string, summaries conclusionsummaries.Summaries) (title string, secondary, alts []string, source conclusiontitle.Source){
	vocabkey.Person: func(id []byte, cached []string, summaries conclusionsummaries.Summaries) (title string, secondary, alts []string, source conclusiontitle.Source) {
		var folds []string
		if p, ok := summaries.Person(id); ok {
			source = p.TitleSource()
			if p.Name != nil {
				title = strings.TrimSpace(p.Name.Form)
				folds = valuecompare.NameFoldsInto(valuecompare.Value{Type: propertymeta.ValueTypeName, Name: p.Name}, productRules)
			}
			secondary = append(secondary, personLifeMatch(p)...)
		}
		alts = distinctAlternates(title, cached)
		secondary = append(secondary, tagged(alts, SecondaryTagName)...)
		// The names that fold into the shown name: the reconciler hid them
		// behind it, so search restores them (not read back as a match line).
		secondary = append(secondary, tagged(folds, SecondaryTagAlias)...)
		return title, secondary, alts, source
	},
	// An event's alternate names are not match text, so `cached` is unread.
	vocabkey.Event: func(id []byte, cached []string, summaries conclusionsummaries.Summaries) (title string, secondary, alts []string, source conclusiontitle.Source) {
		if e, ok := summaries.Event(id); ok {
			source = e.TitleSource()
			title = eventMatchTitle(e)
			secondary = append(secondary, eventMatchSecondary(e)...)
			// Its type, whatever titles it: a recorded name or a label hides
			// the type word the generated title carries.
			secondary = append(secondary, tagged(termWords(e.Type), SecondaryTagAlias)...)
		}
		return title, secondary, nil, source
	},
	vocabkey.Organization: func(id []byte, cached []string, summaries conclusionsummaries.Summaries) (title string, secondary, alts []string, source conclusiontitle.Source) {
		var names, types []string
		if o, ok := conclusionsummaries.RowOf[conclusionsummaries.OrganizationSummary](summaries, id); ok {
			source = o.TitleSource()
			if len(o.Names) > 0 {
				title = o.Names[0]
				names = o.Names[1:]
			}
			types = termWords(o.Type)
		}
		alts = distinctAlternates(title, names, cached)
		secondary = append(secondary, tagged(alts, SecondaryTagName)...)
		secondary = append(secondary, tagged(types, SecondaryTagAlias)...)
		return title, secondary, alts, source
	},
	vocabkey.Place: func(id []byte, cached []string, summaries conclusionsummaries.Summaries) (title string, secondary, alts []string, source conclusiontitle.Source) {
		var names, parents []string
		if p, ok := summaries.Place(id); ok {
			source = p.TitleSource()
			if len(p.Names) > 0 {
				title = p.Names[0]
			}
			if len(p.Names) > 1 {
				names = p.Names[1:]
			}
			parents = p.Parents
		}
		alts = distinctAlternates(title, names, cached)
		secondary = append(secondary, tagged(alts, SecondaryTagToponym)...)
		secondary = append(secondary, parents...)
		return title, secondary, alts, source
	},
}

func matchText(h handleHead, id []byte, cached []string, summaries conclusionsummaries.Summaries) (string, []string) {
	var title string
	var secondary, alts []string
	source := conclusiontitle.Choose(false, h.label)
	if match, ok := matcherByKind[h.kind]; ok {
		title, secondary, alts, source = match(id, cached, summaries)
		if source == "" {
			source = conclusiontitle.Choose(false, h.label)
		}
	}
	if label := conclusiontitle.Label(h.label); label != "" {
		if title == "" && source == conclusiontitle.SourceLabel {
			title = label
		} else if len(distinctAlternates(title, alts, []string{label})) > len(alts) {
			secondary = append(secondary, label)
		}
	}
	return title, secondary
}

// termWords are a type term's label as match text: findable, never a match
// line, since the hit's type line already shows it. The key stands in for a
// term with no label.
func termWords(t conclusionsummaries.TermFacts) []string {
	if t.Term == nil {
		return nil
	}
	if label := strings.TrimSpace(t.Term.Label); label != "" {
		return []string{label}
	}
	if key := strings.TrimSpace(t.Term.Key); key != "" {
		return []string{key}
	}
	return nil
}

func tagged(vals []string, tag string) []string {
	if len(vals) == 0 {
		return nil
	}
	out := make([]string, len(vals))
	for i, v := range vals {
		out[i] = tag + v
	}
	return out
}

// productRules are the rules the reconciler cache reads: the shipped registry
// and the product alias seed, never catalog data. A text key reads its Words;
// a Person's folded-in nicknames read its Names.Aliases.
var productRules = valuerules.Product()

// valueWords are the word rules of productRules.
var valueWords = productRules.Words

// alternateKey is a spelling's text key at Equivalent per raw token, joined by
// one space, so it keeps the word breaks FTS keeps: "Ville-Marie" and
// "Villemarie" differ, "Ville Marie" and "Ville-Marie" do not.
func alternateKey(s string) string {
	var keys []string
	for _, raw := range valuecompare.RawTokens(s) {
		if k, ok := valuecompare.TextKey(raw, valuecompare.Equivalent, valueWords); ok {
			keys = append(keys, k)
		}
	}
	return strings.Join(keys, " ")
}

// distinctAlternates walks the lists in order and keeps a value whose
// alternateKey is neither the title's nor an earlier kept value's. A value
// with no key is dropped; a title with no key excludes nothing.
func distinctAlternates(title string, lists ...[]string) []string {
	seen := map[string]bool{}
	if k := alternateKey(title); k != "" {
		seen[k] = true
	}
	var out []string
	for _, list := range lists {
		for _, val := range list {
			k := alternateKey(val)
			if k == "" || seen[k] {
				continue
			}
			seen[k] = true
			out = append(out, val)
		}
	}
	return out
}

func personLifeMatch(h conclusionsummaries.PersonSummary) []string {
	var out []string
	for _, life := range []conclusionsummaries.LifeFacts{h.Birth, h.Death} {
		if life.Date != nil {
			if s := datevalue.CompactDisplay(*life.Date); s != "" {
				out = append(out, s)
			}
		}
		for _, p := range life.Places {
			out = append(out, p.Names...)
			out = append(out, p.Parents...)
		}
	}
	return out
}

func eventMatchSecondary(h conclusionsummaries.EventSummary) []string {
	var out []string
	for _, d := range []*datevalue.Value{h.Dating.Low, h.Dating.High} {
		if d == nil {
			continue
		}
		if s := datevalue.CompactDisplay(*d); s != "" {
			out = append(out, s)
		}
	}
	for _, p := range h.Places {
		out = append(out, p.Names...)
		out = append(out, p.Parents...)
	}
	return out
}

// eventMatchTitle is the English list title, so a query for the words the
// row shows ("Birth of James Robins") finds the Event. The app still formats
// the visible row from the structured summary. It is empty for a label title,
// which matchText fills.
func eventMatchTitle(h conclusionsummaries.EventSummary) string {
	p := h.Title
	typeWord := strings.TrimSpace(p.Parts.TypeLabel)
	if typeWord == "" {
		typeWord = strings.TrimSpace(p.Parts.TypeKey)
	}
	if typeWord == "" {
		typeWord = "Event"
	}
	subject := func(i int) string {
		if i >= len(p.Parts.Subjects) || p.Parts.Subjects[i].Name == nil {
			return "unnamed person"
		}
		if form := strings.TrimSpace(p.Parts.Subjects[i].Name.Form); form != "" {
			return form
		}
		return "unnamed person"
	}
	organization := func(i int) string {
		if i >= len(p.Parts.Organizations) {
			return ""
		}
		return p.Parts.Organizations[i]
	}
	switch p.Rule {
	case eventtitle.RuleRecordedName:
		return p.Parts.RecordedName
	case eventtitle.RuleSubject:
		return typeWord + " of " + subject(0)
	case eventtitle.RuleCouple:
		return typeWord + " of " + subject(0) + " and " + subject(1)
	case eventtitle.RuleSubjects:
		return typeWord + " of " + subject(0) + " et al."
	case eventtitle.RuleOrganization:
		return typeWord + " of " + organization(0)
	case eventtitle.RuleOrganizationCouple:
		return typeWord + " of " + organization(0) + " and " + organization(1)
	case eventtitle.RuleOrganizations:
		return typeWord + " of " + organization(0) + " et al."
	case eventtitle.RuleLabel:
		return ""
	case eventtitle.RuleTypeAtPlace:
		return typeWord + " at " + p.Parts.Place
	case eventtitle.RuleType:
		return "Unspecified " + strings.ToLower(typeWord)
	default:
		return p.Parts.Ref
	}
}
