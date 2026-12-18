import SwiftUI

/// Floating Add Person / Event / Place + Connect + Select tools over the Evidence graph (S6-D1 / S6-D2 / S10-D6).
/// The toolbar is one named keyboard region and one Tab stop: Left and Right walk the tools
/// (``EvidenceGraphModel/paletteCursor``), Return or Space presses the one the ring is on.
struct EvidenceGraphPalette: View {
    @Bindable var model: EvidenceGraphModel
    var focus: FocusState<EvidenceGraphFocus?>.Binding

    private var items: [EvidenceGraphTool] {
        EvidenceGraphTool.paletteOrder(kinds: model.paletteKinds)
    }

    private func title(of tool: EvidenceGraphTool) -> LocalizedStringResource {
        switch tool {
        case .place(let kind): kind.descriptor.copy.graphTool
        case .connect: L10n.EvidenceGraph.toolConnect
        case .select: L10n.EvidenceGraph.toolSelect
        }
    }

    private func isArmed(_ tool: EvidenceGraphTool) -> Bool {
        switch tool {
        case .place(let kind): model.tool == .place(kind)
        case .connect: if case .connect = model.tool { true } else { false }
        case .select: model.inputMode == .selecting
        }
    }

    /// Cite tools dim together when the Source has no Artifact; Select does not.
    private func isEnabled(_ tool: EvidenceGraphTool) -> Bool {
        !tool.isCiteTool || model.canCite
    }

    var body: some View {
        HStack(spacing: 2) {
            // Cite tools dim together when the Source has no Artifact. Select does not:
            // choosing cards writes nothing to the catalog.
            HStack(spacing: 2) {
                ForEach(model.paletteKinds, id: \.self) { kind in
                    kindTool(kind)
                }
                hairline
                connectTool
            }
            .opacity(model.canCite ? 1 : 0.55)
            hairline
            selectTool
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: PVRadius.md, style: .continuous)
                .fill(PVColor.surfaceCard)
                .overlay(
                    RoundedRectangle(cornerRadius: PVRadius.md, style: .continuous)
                        .strokeBorder(PVColor.borderSubtle, lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.08), radius: 8, y: 2)
        )
        .pvKeyboardCursor(
            ids: items,
            cursor: $model.paletteCursor,
            focus: focus,
            equals: .palette,
            axis: .horizontal,
            isDisabled: { !isEnabled($0) },
            entry: [model.paletteCursor],
            onActivate: { model.toggle($0) },
            spoken: { tool in
                model.toolAccessibilityLabel(name: title(of: tool), armed: isArmed(tool))
            }
        )
        .onKeyPress(.escape) {
            model.disarm()
            focus.wrappedValue = nil
            return .handled
        }
        .pvFocusRegion(L10n.EvidenceGraph.addCardsRegion)
    }

    private var hairline: some View {
        Rectangle()
            .fill(PVColor.borderSubtle)
            .frame(width: 1, height: 22)
            .padding(.horizontal, 4)
    }

    private func kindTool(_ kind: EvidencePrimaryKind) -> some View {
        let style = PVKindColors(typeKey: kind.rawValue)
        return paletteTool(
            tool: .place(kind),
            identifier: "evidenceGraph.palette.\(kind.rawValue)"
        ) { armed in
            PVMark(kind.markKey, size: 17)
                .foregroundStyle(armed ? PVColor.accentForeground : style.ink)
        }
    }

    private var connectTool: some View {
        paletteTool(
            tool: .connect(origin: nil),
            identifier: "evidenceGraph.palette.connect"
        ) { _ in
            Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                .font(.system(size: 13, weight: .medium))
        }
    }

    private var selectTool: some View {
        paletteTool(
            tool: .select,
            help: L10n.EvidenceGraph.toolSelectHelp,
            identifier: "evidenceGraph.palette.select"
        ) { _ in
            PVIcon(.regionRectangle, size: 17)
        }
    }

    /// One palette button: armed is the accent fill with the graph ring, a disabled
    /// tool fades its label. `icon` receives whether the tool is armed. The button takes no stop of
    /// its own: the toolbar is the one, and the ring shows on the tool the keyboard is on.
    private func paletteTool<Icon: View>(
        tool: EvidenceGraphTool,
        help: LocalizedStringResource? = nil,
        identifier: String,
        @ViewBuilder icon: (Bool) -> Icon
    ) -> some View {
        let title = self.title(of: tool)
        let armed = isArmed(tool)
        let enabled = isEnabled(tool)
        let glyph = icon(armed)
        return Button(action: { model.toggle(tool) }) {
            HStack(spacing: 8) {
                glyph
                Text(title)
                    .font(PVFont.body(size: PVTypeScale.caption, weight: PVFontWeight.medium))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .foregroundStyle(
                armed
                    ? PVColor.accentForeground
                    : (enabled ? PVColor.textSecondary : PVColor.textFaint)
            )
            .background(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(armed ? PVColor.accent : Color.clear)
            )
            .background {
                if armed {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(PVColor.graphRing)
                        .padding(-3)
                }
            }
            .pvFocusRing(focus.wrappedValue == .palette && model.paletteCursor == tool, cornerRadius: 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .focusable(false)
        .modifier(PaletteHelp(help: help))
        .accessibilityLabel(Text(verbatim: model.toolAccessibilityLabel(name: title, armed: armed)))
        .accessibilityAddTraits(armed ? [.isSelected] : [])
        .accessibilityIdentifier(identifier)
    }
}

/// Adds a tooltip only when a tool has one.
private struct PaletteHelp: ViewModifier {
    let help: LocalizedStringResource?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let help {
            content.help(Text(help))
        } else {
            content
        }
    }
}

/// What holds the keyboard on the cards page's floating controls: the add-card toolbar, the Citations
/// list, and the New Citation button (the stop a Citations panel with no Citation is entered at).
enum EvidenceGraphFocus: Hashable {
    case palette
    case citationList
    case newCitation
}
