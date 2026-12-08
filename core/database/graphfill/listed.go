package graphfill

import (
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
)

// ListedRows projects stored Observations, in order, the way every Observation
// read serves them. Property and term labels come from the graph's vocabulary,
// and the Subject labels of an Observation whose value is another Subject from
// labels (graphcache.SubjectLabels, or a graph's records).
func ListedRows(g *graphcache.Graph, labels map[string]string, obs []graphcache.EvidenceObservation) ([]observations.Listed, error) {
	v, err := g.Vocabulary()
	if err != nil {
		return nil, err
	}
	props := v.PropertiesByID()
	terms := v.TermsByID()
	var rows []observations.Listed
	for _, o := range obs {
		l, err := listedFromStored(o, props, terms, labels)
		if err != nil {
			return nil, err
		}
		rows = append(rows, l)
	}
	return rows, nil
}

func listedFromStored(o graphcache.EvidenceObservation, props map[string]graphcache.VocabProperty, terms map[string]graphcache.VocabTerm, subjectLabels map[string]string) (observations.Listed, error) {
	info := props[string(o.PropertyID)]
	l := observations.Listed{
		Observation: observations.Observation{
			ID: o.ID, Ref: o.Ref, CitationID: o.CitationID, SubjectID: o.SubjectID,
			PropertyID: o.PropertyID, Polarity: o.Polarity,
			Scalar:      o.Scalar,
			ValueDateID: o.DateID, ValueNameID: o.NameID,
			ValueSubjectID: o.ValueSubjectID, ValueTermID: o.TermID,
			ValueDepictionID: o.DepictionID,
		},
		PropertyKey: info.Key, PropertyLabel: info.Label, PropertyValueType: info.ValueType,
	}
	if term, ok := terms[string(o.TermID)]; ok {
		l.ValueTermLabel = term.Label
		l.ValueTermKey = term.Key
		l.ValueTermOrigin = term.Origin
	}
	if label, ok := subjectLabels[string(o.ValueSubjectID)]; ok {
		l.ValueSubjectLabel = label
	}
	// Matches depictionvalues.FromJoin's non-nil result: depiction_values.image_file_id is NOT NULL.
	if len(o.DepictionID) > 0 {
		l.Depiction = &depictionvalue.Value{ID: o.DepictionID, RegionJSON: o.DepictionRegion, ImageFileID: o.DepictionImageFileID}
	}
	if len(o.Date) > 0 {
		d, err := valuecodec.UnmarshalDate(o.Date)
		if err != nil {
			return observations.Listed{}, err
		}
		l.Date = &d
	}
	if len(o.Name) > 0 {
		n, err := valuecodec.UnmarshalName(o.Name)
		if err != nil {
			return observations.Listed{}, err
		}
		l.Name = &n
		l.ValueNameForm = n.Form
	}
	observations.FillListedDisplayText(&l)
	return l, nil
}

// ListedRowsOf projects the Observations of eg that keep accepts, in the
// graph's ref order. Subject labels come from the graph's Subjects.
func ListedRowsOf(g *graphcache.Graph, eg graphcache.EvidenceGraph, keep func(graphcache.EvidenceObservation) bool) ([]observations.Listed, error) {
	var kept []graphcache.EvidenceObservation
	for _, o := range eg.Observations {
		if keep(o) {
			kept = append(kept, o)
		}
	}
	return ListedRows(g, graphcache.SubjectLabels(eg.Subjects), kept)
}
