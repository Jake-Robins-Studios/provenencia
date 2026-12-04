package conclusionsummaries

import (
	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// OrganizationSummary is one Organization as a row. Names are the kept
// organization_name values in rank order (a multi-valued Property); Type is the
// kept organization_type term, with its disagreement count.
type OrganizationSummary struct {
	Entity canonicalentities.Entity
	Names  []string
	Type   TermFacts
	// Updated is the handle's latest canonical_entity revision and its time.
	// Filled by List only; zero means none.
	Updated effects.Activity
	// ListKey is the key the row's list sorts by. The list reads fill it onto
	// the rows they return, after composing; the finished rows never hold it.
	ListKey ListKey
}

// PrimaryKind is vocabkey.Organization.
func (t OrganizationSummary) PrimaryKind() string { return vocabkey.Organization }

// LeadPicture is nil: no picture Property is bound to organizations.
func (t OrganizationSummary) LeadPicture() []byte { return nil }

// EntityID is the raw id of the entity the row summarizes.
func (t OrganizationSummary) EntityID() []byte { return t.Entity.ID }

// TitleSource is name when the organization has a kept name, else label or ref.
func (t OrganizationSummary) TitleSource() conclusiontitle.Source {
	return keptNamesTitleSource(t.Names, t.Entity.Label)
}

// RowListKey is the row's ListKey.
func (t OrganizationSummary) RowListKey() ListKey { return t.ListKey }

// withList returns the row with its list-only fields set.
func (t OrganizationSummary) withList(key ListKey, updated effects.Activity) OrganizationSummary {
	t.ListKey, t.Updated = key, updated
	return t
}

func (t OrganizationSummary) isRow() {}

// OrganizationsByIDs returns the summaries of the given unmerged Organizations
// in list order. Unknown, merged, and non-Organization ids are absent.
func OrganizationsByIDs(c *database.Catalog, ids [][]byte) ([]OrganizationSummary, error) {
	return typedRows[OrganizationSummary](readByIDs(c, vocabkey.Organization, ids))
}

func organizations(g *graphcache.Graph, ids [][]byte, all, store bool, rec *inputBudget) ([]OrganizationSummary, map[string][]graphcache.InputKey, error) {
	if g == nil {
		return nil, nil, nil
	}
	v, err := vocabulary(g)
	if err != nil {
		return nil, nil, err
	}
	nodes, err := nodesOf(g, v.typeID[vocabkey.Organization], ids, all)
	if err != nil {
		return nil, nil, err
	}
	out, inputs := composeOrganizations(g, v, nodes, store, rec)
	sortOrganizations(out)
	return out, inputs, nil
}

// composeOrganizations reads each organization's own handle and nothing else:
// its row has no neighbor, so its inputs are its own scope.
func composeOrganizations(g *graphcache.Graph, v vocab, nodes []*graphcache.Node, store bool, rec *inputBudget) ([]OrganizationSummary, map[string][]graphcache.InputKey) {
	fresh := map[string]OrganizationSummary{}
	for _, n := range needed[OrganizationSummary](g, nodes, store) {
		h := organizationShell(n, v)
		fresh[string(n.ID)] = h
		if store {
			g.SetDisplay(n.ID, h)
		}
	}
	inputs := make(map[string][]graphcache.InputKey, len(nodes))
	for _, n := range nodes {
		in := rec.scope(g, n.ID)
		rec.keep(inputs, n.ID, in)
	}
	return displayed(g, nodes, fresh, func(h OrganizationSummary) OrganizationSummary { return finishOrganization(v, h) }), inputs
}

// organizationShell is the stored row: ids and keys, with no read-time labels.
func organizationShell(n *graphcache.Node, v vocab) OrganizationSummary {
	return OrganizationSummary{
		Entity: canonicalentities.FromNode(n),
		Names:  keptTexts(n, v.prop(vocabkey.PropertyOrganizationName)),
		Type:   keptTermFacts(n, v.prop(vocabkey.PropertyOrganizationType)),
	}
}

// finishOrganization fills the read-time labels of a stored organization row.
func finishOrganization(v vocab, h OrganizationSummary) OrganizationSummary {
	h.Type = v.finishFacts(h.Type, vocabkey.PropertyOrganizationType)
	return h
}
