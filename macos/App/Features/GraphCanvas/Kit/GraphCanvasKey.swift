import AppKit

/// A key the canvas reports to its host: the keys a canvas itself answers to.
/// The kit reports the key; the host decides what it does.
enum GraphCanvasKey: Equatable {
    case escape
    case `return`
    case space
    /// An arrow, as a step on the grid: left is `dx: -1`, down is `dy: 1`.
    case arrow(dx: Int, dy: Int)
    /// Tab and Shift-Tab. The kit always maps them; the document gives them to the host only while
    /// keyboard navigation is on (``GraphCanvasDocumentView/keyboardNavigation``).
    case tab
    case backTab
    /// Control-Tab and Control-Shift-Tab, the host's section move. The document gives them to the host
    /// only while keyboard navigation is on; unused, they leave the canvas by the key view loop.
    case controlTab
    case controlBackTab

    /// The key for a command selector `interpretKeyEvents` sends; nil for every other one.
    /// Space arrives as text, not a command.
    init?(selector: Selector) {
        switch GraphCanvasControlCommand(selector: selector) {
        case .submit: self = .return
        case .cancel: self = .escape
        case nil:
            switch selector {
            case #selector(NSResponder.moveLeft(_:)): self = .arrow(dx: -1, dy: 0)
            case #selector(NSResponder.moveRight(_:)): self = .arrow(dx: 1, dy: 0)
            case #selector(NSResponder.moveUp(_:)): self = .arrow(dx: 0, dy: -1)
            case #selector(NSResponder.moveDown(_:)): self = .arrow(dx: 0, dy: 1)
            case #selector(NSResponder.insertTab(_:)): self = .tab
            case #selector(NSResponder.insertBacktab(_:)): self = .backTab
            default: return nil
            }
        }
    }
}

/// The canvas gained or lost the keys (first responder), reported to the host so it shows a focus
/// ring only while the canvas holds them.
enum GraphCanvasKeysChange: Equatable {
    /// The canvas took the keys. `arrival` is the direction Tab came from when the key view loop
    /// brought them in (and keyboard navigation is on); nil for a click, a return from a control,
    /// or navigation off. `navigation` is whether keyboard navigation was on when the keys came.
    case gained(arrival: GraphCanvasFocus.Step? = nil, navigation: Bool = true)
    case lost

    /// The change for keys taken from `arrival` (Tab's direction), with keyboard navigation on or
    /// off: off, no arrival is reported.
    init(arrival: GraphCanvasFocus.Step?, navigation: Bool = true) {
        self = .gained(arrival: navigation ? arrival : nil, navigation: navigation)
    }

    /// The change for keys taken in `direction` (`NSWindow.keyViewSelectionDirection`), with
    /// keyboard navigation on or off.
    init(direction: NSWindow.SelectionDirection, navigation: Bool = true) {
        switch direction {
        case .selectingNext: self.init(arrival: .next, navigation: navigation)
        case .selectingPrevious: self.init(arrival: .previous, navigation: navigation)
        default: self.init(arrival: nil, navigation: navigation)
        }
    }
}

/// A host's ask that the canvas take the keys, with the direction they come from, so the arrival
/// lands as Tab or Shift-Tab does. A request is carried out once per `generation`.
struct GraphCanvasKeysRequest: Equatable {
    var arrival: GraphCanvasFocus.Step
    var generation: Int
}
