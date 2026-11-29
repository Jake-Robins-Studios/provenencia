# A board status dot's sentence from the keyboard

**Status:** idea, not scheduled (2026-11-29). From S15-39's manual check: the user ruled the dot's sentence essential, then accepted for now that a sighted keyboard user cannot read it.

## Where it stands

S15-39 draws a status dot in the label column of an empty metadata board row: a solid red dot (needed), a yellow ring (needed, and another field of its chain would answer it) or a small grey dot (used, or needed and answered elsewhere). The dot is an informational `PVStatusDot` with a native `.help` and a VoiceOver label (`MetadataBoardLabel.dot(xHeight:)` in `macos/App/Features/MetadataBoard/MetadataBoardView.swift`). It is not a Tab stop and opens nothing.

- **VoiceOver users** get the meaning: the dot reads "Needed for citation" or "Used in citation" with its sentence, and the row's input reads "Jurisdiction, needed for citation" with the hint "Or fill in Pages".
- **Sighted keyboard users** see the dot's colour and shape but cannot read its sentence. macOS opens no tooltip from the keyboard, and an informational image is never a Tab stop, even with Keyboard navigation on.

The map's rule "Board tooltips open from the keyboard" (Spike 15 Working rules) carries this as an exception. The ⓘ that S15-73 adds still follows the rule through `PVHelpIcon`.

WCAG treats information shown only on hover as something a keyboard user must also reach (2.1.1 Keyboard, 1.4.13 Content on Hover). By macOS convention a tooltip is supplementary, which the dot's sentence is not.

## The sentence's parts

- **The dot's meaning** (needed, needed with an alternative, used) is a small fixed set, learnt once.
- **"Or fill in Pages"**, the chain hint, is per row. It is the only part that tells the researcher what to do instead.
- **"The Source's value answers it."** and **"Another field already answers it."** say why a needed field is not flagged.

## Patterns to weigh

1. **The input's prompt.** `TextField(prompt:)` is the standard place to say what an empty field needs, and the prompt shows exactly when a dot does (only empty rows are marked). "Or fill in Pages" or "Needed for the citation" as the prompt reaches every user. The inherited row shows the Source's value and has no prompt, so its sentence needs another home.
2. **Visible secondary text** under or beside the label, as System Settings' grouped forms do with section footers. This was the S15-D20 brief's Badge and caption, which the board replaced with dots to keep rows one line tall (user, 2026-11-28).
3. **A legend** under the board's heading keying the three dot looks, so the marks stay glanceable and their meaning is on screen.
4. **A "Needed for the citation" section** above the other suggestions, so the heading says it. S15-39 keeps the engine's order (brief § 2.2), so this changes the rule "Boards flag needed fields; the engine decides the rows".
5. **Back to a focusable dot** that opens its card on Space, as S15-39 first built it through `PVHelpIcon(dot:)`. That made the dot a control with nothing to control, which the user found semantically wrong (2026-11-29).

Writer's suggestion at the time: the chain hint as the empty input's prompt (a caption on the inherited row) plus a one-line legend, so nothing essential is hover-only and every part is a standard control. Each pattern changes the S15-D20 board, so it goes through a brief first.

## Open questions

- Does the legend show on every board, or once per sheet and page?
- On a board where every empty row is marked, is a prompt on every input too much text?
- Do S15-40's Artifact list mark and S15-42's Source date flag need the same answer?
