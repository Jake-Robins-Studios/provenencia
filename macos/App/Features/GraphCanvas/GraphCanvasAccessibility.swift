import AppKit

/// Where VoiceOver's focus is on an item: the item itself, or one of its parts (by the id of the
/// hit target that made its element).
enum GraphCanvasAccessibilityFocus: Equatable {
    case item
    case part(String)
}

/// One part of an item as VoiceOver sees it: a child of the item's group, named and framed from a
/// hit target. It is a button when pressing it does something.
///
/// The frame is read from the item view each time it is asked for, so it follows pan, zoom and a
/// moved item without the element being rebuilt.
final class GraphCanvasAccessibilityElement: NSAccessibilityElement {
    /// The id of the hit target this element stands for.
    let partID: String
    private weak var item: NSView?
    private let rectInItem: () -> CGRect
    private let press: (() -> Void)?
    /// Set by the item view: whether VoiceOver's focus is on this part.
    var isFocusedPart = false

    /// `rectInItem` is the part's rect in the item view's own coordinates; `press` is nil for a part
    /// that is read only.
    init(
        partID: String,
        label: String,
        item: NSView,
        rectInItem: @escaping () -> CGRect,
        press: (() -> Void)?
    ) {
        self.partID = partID
        self.item = item
        self.rectInItem = rectInItem
        self.press = press
        super.init()
        setAccessibilityLabel(label)
        setAccessibilityRole(press == nil ? .staticText : .button)
        setAccessibilityParent(item)
    }

    override func accessibilityFrame() -> NSRect {
        guard let item else { return .zero }
        return NSAccessibility.screenRect(fromView: item, rect: rectInItem())
    }

    override func accessibilityPerformPress() -> Bool {
        guard let press else { return false }
        press()
        return true
    }

    override func isAccessibilityFocused() -> Bool { isFocusedPart }
}

extension GraphCanvasItemView {
    /// Gives the item its parts as VoiceOver children, in order, and its own custom actions. The live
    /// controls take the place of the part named `standsIn`, or before the first of `precedes` that has an element, else last. An empty list
    /// leaves the item's default children. Marks and announces the focus again.
    final func setAccessibilityElements(
        _ elements: [GraphCanvasAccessibilityElement],
        actions: [NSAccessibilityCustomAction],
        standsIn: String? = nil,
        precedes: [String] = []
    ) {
        accessibilityParts = elements
        setAccessibilityCustomActions(actions)
        var children: [Any] = elements
        if let live = liveContent {
            if let standsIn, let index = elements.firstIndex(where: { $0.partID == standsIn }) {
                children[index] = live
            } else if !elements.isEmpty {
                let at = precedes.lazy.compactMap { id in elements.firstIndex { $0.partID == id } }.first
                children.insert(live, at: at ?? elements.count)
            }
        }
        setAccessibilityChildren(elements.isEmpty ? nil : children)
        markAccessibilityFocus()
    }

    /// Marks the element ``accessibilityFocus`` names and no other, and posts the focus change on
    /// it: the item itself, the part, or the item when the part has no element.
    final func markAccessibilityFocus() {
        for element in accessibilityParts {
            element.isFocusedPart = accessibilityFocus == .part(element.partID)
        }
        guard let focus = accessibilityFocus else { return }
        switch focus {
        case .item:
            NSAccessibility.post(element: self, notification: .focusedUIElementChanged)
        case .part(let id):
            let target: Any = accessibilityParts.first { $0.partID == id } ?? self
            NSAccessibility.post(element: target, notification: .focusedUIElementChanged)
        }
    }
}
