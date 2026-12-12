package handlers

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/eventtitle"
)

func TestTitleSourceWireCoversSources(t *testing.T) {
	assertWireCovers(t, conclusiontitle.Sources(), func(s conclusiontitle.Source) engine.ConclusionTitleSource { return titleSourceWire[s] },
		engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_UNSPECIFIED, true)
}

func TestEventTitleRuleWireCoversRules(t *testing.T) {
	assertWireCovers(t, eventtitle.Rules(), func(r eventtitle.Rule) engine.EventTitleRule { return eventTitleRules[r] },
		engine.EventTitleRule_EVENT_TITLE_RULE_UNSPECIFIED, true)
}
