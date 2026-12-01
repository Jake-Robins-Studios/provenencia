package identityclaims

import (
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
)

// Membership is a read-only view of one Subject's accepted Identity Claim:
// the claim, the handle it files the Subject onto, and that handle's kind (the
// subject type key: person, event, place, …). It is the model's "member"
// relation (conclusion-layer-data-model §6), never a stored row of its own;
// provisional and rejected claims are not memberships.
type Membership struct {
	SubjectID []byte
	ClaimID   []byte
	Entity    canonicalentities.Entity
	Kind      string
}
