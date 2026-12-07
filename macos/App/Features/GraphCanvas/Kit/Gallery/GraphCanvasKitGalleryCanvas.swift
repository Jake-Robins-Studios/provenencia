#if DEBUG
import AppKit
import SwiftUI

/// The gallery's live-item section: a canvas with two items. Clicking "Test
/// item" makes it live with one input; Return adds one below the input it was
/// pressed in and moves the caret there; Escape or a click on empty canvas
/// returns it to its image showing what was typed.
@MainActor
@Observable
final class GraphCanvasKitGalleryModel {
    static let testOrigin = CGPoint(x: 40, y: 40)
    static let anchorOrigin = CGPoint(x: 400, y: 200)
    static let itemWidth: CGFloat = 220
    static let inputWidth: CGFloat = 196
    static let maxInputs = 5

    private static let inputFont = PVFont.nsBody(size: 13)
    private static let inputHeight = GraphCanvasInputLayout(width: inputWidth, font: inputFont).size.height

    /// The typed lines both cards show at rest; empty at the start.
    private(set) var lines: [String] = []
    /// The inputs of the live item; empty when it is not live.
    private(set) var liveInputs: [GraphCanvasInputView] = []
    let content = GraphCanvasLiveContentView()

    @ObservationIgnored private weak var pointer: GraphCanvasPointerController?
    @ObservationIgnored private weak var items: GraphCanvasItemLayer?

    var isLive: Bool { !liveInputs.isEmpty }

    /// The content height of a card at rest.
    private var builtHeight: CGFloat { Self.builtHeight(lineCount: lines.count) }

    static func builtHeight(lineCount: Int) -> CGFloat {
        max(64, 36 + 20 * CGFloat(lineCount) + 12)
    }

    /// The live item's content height: its inputs stacked under the title.
    private var liveHeight: CGFloat {
        36 + CGFloat(liveInputs.count) * (Self.inputHeight + 6) + 6
    }

    /// The content size of item `id`, live growth included.
    func size(of id: String) -> CGSize {
        let built = CGSize(width: Self.itemWidth, height: builtHeight)
        guard id == "test", isLive else { return built }
        return GraphCanvasItemView.liveContentSize(height: liveHeight, built: built)
    }

    /// The grid frame of item `id`.
    func frame(of id: String) -> CGRect {
        CGRect(origin: id == "test" ? Self.testOrigin : Self.anchorOrigin, size: size(of: id))
    }

    private var live: GraphCanvasLive? {
        isLive ? GraphCanvasLive(id: "test", content: content, height: liveHeight) : nil
    }

    // MARK: Wiring

    /// Connects the model to the canvas it is shown on and wires the pointer.
    func attach(pointer: GraphCanvasPointerController, items: GraphCanvasItemLayer) {
        self.pointer = pointer
        self.items = items
        pointer.onSelect = { [weak self] id in
            if id == "test" { self?.beginLive() }
        }
        pointer.onDeselect = { [weak self] in self?.endLive() }
        refresh()
    }

    private func pushItems() {
        let lines = lines
        let cards = [("test", Self.testOrigin, "Test item"), ("anchor", Self.anchorOrigin, "Anchor")]
        items?.update(cards.map { id, origin, title in
            GraphCanvasItem(id: id, origin: origin, model: [title] + lines, makeView: {
                GraphCanvasKitGalleryItemView(title: title, lines: lines)
            })
        })
    }

    private func publishHitTargets() {
        pointer?.hitTargets = ["test", "anchor"].map {
            GraphCanvasHitTarget(id: $0, frame: frame(of: $0), acceptsConnect: false)
        }
    }

    private func refresh() {
        pushItems()
        items?.live = live
        publishHitTargets()
    }

    // MARK: Live

    private func beginLive() {
        guard !isLive else { return }
        liveInputs = [makeInput()]
        syncContent()
        refresh()
        content.focus(stopAt: 0)
    }

    private func endLive() {
        guard isLive else { return }
        lines = liveInputs.map(\.text).filter { !$0.isEmpty }
        // Push while the item is live, so its new lines are held; leaving live rebuilds from them.
        pushItems()
        liveInputs = []
        items?.live = nil
        syncContent()
        publishHitTargets()
    }

    /// Adds an input directly below `input` and moves the caret to it.
    private func submit(from input: GraphCanvasInputView) {
        guard isLive, liveInputs.count < Self.maxInputs,
              let index = liveInputs.firstIndex(where: { $0 === input }) else { return }
        liveInputs.insert(makeInput(), at: index + 1)
        syncContent()
        refresh()
        content.focus(stopAt: index + 1)
    }

    private func makeInput() -> GraphCanvasInputView {
        let layout = GraphCanvasInputLayout(width: Self.inputWidth, font: Self.inputFont)
        let input = GraphCanvasInputView(
            layout: layout, font: Self.inputFont, text: "",
            placeholder: "Line", accessibilityLabel: "Line"
        )
        input.onCommand = { [weak self, weak input] command in
            switch command {
            case .submit: if let input { self?.submit(from: input) }
            case .cancel: self?.endLive()
            }
        }
        return input
    }

    /// Puts exactly the live inputs in the content view, stacked and labelled
    /// in tab order.
    private func syncContent() {
        for view in content.subviews where !liveInputs.contains(where: { $0 === view }) {
            view.removeFromSuperview()
        }
        for (index, input) in liveInputs.enumerated() {
            if input.superview !== content { content.addSubview(input) }
            input.frame.origin = CGPoint(x: 12, y: 36 + CGFloat(index) * (Self.inputHeight + 6))
            input.keyView.setAccessibilityLabel("Line \(index + 1)")
        }
        content.stops = liveInputs.map(\.keyView)
    }
}

/// A card: a title and the typed lines. While live it leaves the lines out, for
/// the inputs to draw.
private final class GraphCanvasKitGalleryItemView: GraphCanvasItemView {
    private let title: String
    private let lines: [String]

    init(title: String, lines: [String]) {
        self.title = title
        self.lines = lines
        super.init(contentSize: CGSize(
            width: GraphCanvasKitGalleryModel.itemWidth,
            height: GraphCanvasKitGalleryModel.builtHeight(lineCount: lines.count)
        ))
    }

    override func paint() {
        let painter = PVPainter()
        let rect = CGRect(origin: .zero, size: contentSize)
        painter.fillRound(rect, radius: 10, PVColor.surfaceRaised)
        painter.strokeRound(rect.insetBy(dx: 0.5, dy: 0.5), radius: 10, PVColor.borderDefault, width: 1)
        painter.text(
            title, in: CGRect(x: 12, y: 10, width: rect.width - 24, height: 20),
            font: PVFont.nsDisplay(size: 14), color: PVColor.textPrimary, lines: 1
        )
        guard !isLive else { return }
        for (index, line) in lines.enumerated() {
            painter.text(
                line, in: CGRect(x: 12, y: 36 + 20 * CGFloat(index), width: rect.width - 24, height: 20),
                font: PVFont.nsBody(size: 13), color: PVColor.textPrimary, lines: 1
            )
        }
    }
}

/// The gallery's canvas: the pan and zoom shell with the two items.
struct GraphCanvasKitGalleryCanvas: View {
    let model: GraphCanvasKitGalleryModel

    var body: some View {
        GraphCanvasScrollView(
            contentSize: CGSize(width: 1_000, height: 600),
            contentID: "canvasKitGallery",
            accessibilityLabel: "Gallery canvas"
        ) {
            GraphCanvasKitGalleryContent(model: model)
        }
    }
}

private struct GraphCanvasKitGalleryContent: View {
    let model: GraphCanvasKitGalleryModel
    @Environment(\.graphCanvasPointer) private var pointer
    @Environment(\.graphCanvasItems) private var items
    @Environment(\.graphCanvasContentOrigin) private var origin

    var body: some View {
        ZStack(alignment: .topLeading) {
            GraphCanvasGridView(contentSize: CGSize(width: 1_000, height: 600))
                .accessibilityHidden(true)
            GraphCanvasKitGalleryEdge(
                from: model.frame(of: "test"), to: model.frame(of: "anchor"), origin: origin
            )
        }
        .frame(width: 1_000, height: 600)
        .onAppear {
            if let pointer, let items { model.attach(pointer: pointer, items: items) }
        }
    }
}

/// The edge between the two items, from their grid frames.
private struct GraphCanvasKitGalleryEdge: View {
    let from: CGRect
    let to: CGRect
    let origin: CGPoint

    var body: some View {
        Canvas { context, _ in
            let segment = GraphCanvasEdgeGeometry.segment(
                fromRect: GraphCanvasCoordinates.documentRect(from, origin: origin),
                toRect: GraphCanvasCoordinates.documentRect(to, origin: origin)
            )
            context.stroke(Path(segment.path), with: .color(PVColor.borderDefault), lineWidth: 1.5)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
#endif
