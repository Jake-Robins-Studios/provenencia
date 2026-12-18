package persondetail

import (
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// AffiliationBlock is the Vitals block on a Person page an organization's row
// goes in.
type AffiliationBlock int

const (
	// BlockAffiliations is the block of every organization the registry gives
	// no other block.
	BlockAffiliations AffiliationBlock = iota + 1
	// BlockHouseholds is the block of a person's households.
	BlockHouseholds
)

// AffiliationBlocks lists every block the engine has.
var AffiliationBlocks = []AffiliationBlock{BlockAffiliations, BlockHouseholds}

// organizationRule is what the engine does differently for one organization
// type. The zero rule is the simple rule every organization obeys: its rows go
// in the Affiliations block, and a Timeline row it reaches lists none of its
// other members, since belonging to it says nothing of who took part in one
// of its events.
type organizationRule struct {
	block AffiliationBlock
	// listsMembers puts the organization's other members whose membership
	// window overlaps an event on the Timeline row it reaches: people under
	// one roof at the time were there.
	listsMembers bool
}

// ListsMembers is whether a Timeline row the organization reaches lists its
// other members at the time.
func (r organizationRule) ListsMembers() bool { return r.listsMembers }

// Block is the Vitals block of an organization the rule covers: Affiliations
// unless the rule names one.
func (r organizationRule) Block() AffiliationBlock {
	if r.block == 0 {
		return BlockAffiliations
	}
	return r.block
}

// organizationTypes names the organization types that are an exception to the
// simple rule, keyed by the product's own organization_type term. Every other
// organization, a researcher-added type included, obeys the simple rule.
type organizationTypes map[vocabkey.OrganizationType]organizationRule

var orgTypes = organizationTypes{
	vocabkey.OrganizationHousehold: {block: BlockHouseholds, listsMembers: true},
}

// rule is the rule of org's kept type, keyed by the product's term only (a
// researcher term with the same key is not the product's); the zero rule when
// the type has no entry or the organization has none.
func (t organizationTypes) rule(org conclusionsummaries.OrganizationSummary) organizationRule {
	return t[vocabkey.OrganizationType(org.Type.Term.ProductKey())]
}
