import AppKit

/// A key the canvas reports to its host: the keys a canvas itself answers to.
/// The kit reports the key; the host decides what it does.
enum GraphCanvasKey: Equatable {
    case escape
    case `return`
    case space
    /// An arrow, as a step on the grid: left is `dx: -1`, down is `dy: 1`.
    case arrow(dx: Int, dy: Int)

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
            default: return nil
            }
        }
    }
}
