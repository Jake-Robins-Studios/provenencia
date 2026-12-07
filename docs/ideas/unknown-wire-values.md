# Values the client does not know

**Status:** idea only, not on the roadmap. From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md) (L12), parked 2026-12-07. Where the engine sends an enum or a kind string the Swift client has no case for, three places read it as a harmless default. Each is wrong the day the engine adds a value before the client does.

| Where | An unknown value reads as | Risk |
| --- | --- | --- |
| `GoStore.mapDeleteImpactGate` (`macos/App/Platform/GoStore.swift:2533`) | `.ok` | A delete the engine would refuse for a new reason looks allowed; the engine still refuses the write, so the cost is a wrong sheet, not lost data |
| The section of a location (`GoStore.swift:2504`, `?? .sources`) | Sources | A hit or a link for a new section opens the Sources list |
| A search hit's kind (`CatalogSearchHitPresentation.swift:5`) | "Source" | A new kind's hits are labelled as Sources |

## Shape

One rule for mapping a wire value: an unknown value is an error or a visible "unknown", never the first or the safest-looking case. For the delete gate, unknown reads as blocked. For a hit kind, the row is dropped or labelled by its raw kind. A test walks each proto enum and each kind string against the Swift mapping, so a new value fails the build until it is mapped, as the engine's registries do for kinds (Spike 20's Batch 6).
