# Review log — S17-D12 Person page Timeline: a span's row at its start, a research label in italic

**Document:** [`S17-D12-timeline-span-top-and-label-italic.md`](S17-D12-timeline-span-top-and-label-italic.md)
**Verdict:** Fits / Ready after round-2 fixes; 2 rounds

## Round 1

Maintainability: Fits with changes. Executability: Ready with changes.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1, X-1 | blocker | The upright label is the display face (Newsreader ships no italic; `PVFont.display`/`nsDisplay` hard-code `italic: false`), not `.heading`; the page header has the same defect, so "page headers already italic" was false | Fixed: § 1 item 2, § 2 "Faces", § 2.1, TS-4 and § 6 now fix the display face (a Newsreader medium italic file; see M-4); the page header gains it too. The user signs off on the header in the S17-12 user round |
| X-2 | major | No italic face matches the heading's weight | Fixed: TS-4 names Newsreader medium italic |
| X-3 | major | "Closed bar" includes a year or month alone; `pointY` treats closed and both-open alike | Fixed: TS-1 covers every closed bar, a year or month included; § 2 "Year or month alone"; § 6 splits closed from both-open |
| X-4 | major | Tests that assert the middle, and other readers of `pointY`, unlisted | Fixed: § 7 "For the builder" names them, plus a TS-3 crowding test and a display-italic rendering test |
| X-5 | major | `tv-1a`/`tv-2` overwrote S17-D7's agreed content | Fixed: § 5 keeps S17-D7's frames and adds `tv-4` (spans) and `tv-5` (titles) |
| X-6 | minor | `tv-2` fixtures open | Fixed: `tv-4` names John Smith's rows, years and titles |
| X-7 | minor | "not yet drawn" read as no board | Fixed: Board line says S17-D7's frames are agreed there |
| M-2 | minor | `PVTitleText` marked Extend though its contract already says label italic | Fixed: Row title is Ship; the Display face token is Extend |
| M-3 | nit | The 8pt inset is a bare literal twice | Fixed: § 6 names it |

## Round 2

Maintainability: Fits with changes (round-1 answers hold). Executability: Ready with changes (round-1 answers hold; no new blocker).

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-4 | blocker | An `italic:` parameter on the display token would be a second italic mechanism beside `font.italic()`, which already draws Spectral's italic from its file | Fixed: § 6 bundles `Newsreader-500-Italic.ttf` and keeps `PVTitleText` and `italicizingEmphasis` on `font.italic()`; the parameter only if the rendering test shows it is needed. Also answers X-5's `italicizingEmphasis` question |
| X-1 | major | The italic file had no name or source | Fixed: § 6 names `Newsreader-500-Italic.ttf`, static from Google Fonts, and the README line; § 7 adds a face-resolution check |
| X-2 | major | The rendering test's fixture was open | Fixed: § 7 gives the same string, both styles, and the emphasized-run case |
| X-3 | minor | No placement test hard-codes a middle | Fixed: § 7 says none is expected to change; a failure is a defect |
| X-4 | minor | Frames: Wide, which S17-D7 rows, scale, header size | Fixed: § 5 lists the rows, uses `tv-2`'s scale, names the Event page header, and says why `tv-4`/`tv-5` have no Wide frame |
| X-5 | minor | The target check, and who builds the italic font | Fixed: § 7 names the target check; M-4 settles the font |

## After review

TS-5 (a via row's members) was added at the user's request after round 2 (user, 2026-12-06). The writer checked it against the code: `PersonEvents` in `core/database/persondetail/timeline.go` takes a row's people only from the event's own participants; `hops.OrganizationsOfMember` exists to reverse; `membershipWindow` is the one window function; the participant card already shows a role. Not sent to a third review round (the loop's cap); the S17-12 user round's review covers it.
