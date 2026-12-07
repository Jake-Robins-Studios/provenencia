# Rules for typed text

**Status:** idea only, not on the roadmap. From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md) (L6), parked 2026-12-07. No write path has a rule for control characters, line breaks or direction marks in one-line text.

## A research label takes line breaks and control characters

`canonicalentities.SetLabel` (`core/database/canonicalentities/canonicalentities.go:316`) and `conclusiontitle.Label` trim a research label and store the rest as typed. A pasted label can hold a line break, a tab or a NUL.

- **Search reads a second line as its own field.** A handle's search document tags each line of its secondary field with a mark and a tab (`searchindex.SecondaryTagName` is `=` and a tab; a toponym and an alias have their own). A label that holds a line break, then `=`, a tab and "Bolt Brothers" is read back as a name line, so a search for Bolt can show the record with a name it does not have.
- **Titles, crumbs and menus are one line.** A label with a line break draws as two lines or is cut, differently in each place.
- **Direction marks.** A right-to-left override in a label can make a title read as other text. Nothing strips or flags them.

Spike 20's S20-01 handles a search query only: `search.tokenize` breaks words at a control character, as at a space. The rule below drops one inside a word instead (`a\x00b` → `ab`, not two words), so when it lands `tokenize` adopts it rather than keeping a second rule.

## Shape

One rule for one-line text, applied where a value is written, not where it is shown: a function beside the value validators that folds line breaks and tabs to a space, drops other control characters and unpaired direction marks, and is called by every write of a title, a label, a name part, a term and a field name. Multi-line text (notes, descriptions, transcriptions) keeps its line breaks and loses only NUL and the other control characters.

## Open questions

- Fold or refuse: a paste with a line break could be saved folded, or refused with a message.
- Which fields are one line. Names and labels are; a metadata value may not be.
- Whether stored values are checked on read as well, for a project that came from someone else ([`share-packages.md`](share-packages.md#harden-before-sharing)).
