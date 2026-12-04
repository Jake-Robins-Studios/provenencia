package workspacelocation

import "github.com/Jake-Robins-Studios/provenencia/core/vocabkey"

// sectionByKind is the workspace section each primary kind opens in. A kind
// with no entry has no location.
var sectionByKind = map[string]string{
	vocabkey.Person:       Persons,
	vocabkey.Event:        Events,
	vocabkey.Place:        Places,
	vocabkey.Organization: Organizations,
}

// ConclusionSection returns the workspace section a primary conclusion kind
// opens in. Association types return false.
func ConclusionSection(kind string) (string, bool) {
	section, ok := sectionByKind[kind]
	return section, ok
}

// Conclusion maps a primary conclusion type key to its workspace location.
// Association types return false.
func Conclusion(typeKey, entityID, ref, title string) (Location, bool) {
	section, ok := ConclusionSection(typeKey)
	if !ok {
		return Location{}, false
	}
	return Location{Section: section, EntityID: entityID, Ref: ref, Title: title}, true
}
