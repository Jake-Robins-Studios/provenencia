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

    var body: some View {
        HStack(spacing: 2) {
            // Cite tools dim together when the Source has no Artifact. Select does not:
            // choosing cards writes nothing to the catalog.
            ForEach(items, id: \.self) { tool in
                if tool == .select || tool == .connect(origin: nil) { hairline }
                paletteTool(tool)
                    .opacity(tool.isCiteTool && !model.canCite ? 0.55 : 1)
            }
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
            isDisabled: { !model.isEnabled($0) },
            entry: [model.paletteCursor],
            onActivate: { model.toggle($0) },
            spoken: { tool in
                model.toolAccessibilityLabel(name: tool.title, armed: model.isArmed(tool))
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

    /// The tool's glyph: a mark for a kind, a curve for Connect, a region for Select.
    @ViewBuilder
    private func glyph(of tool: EvidenceGraphTool, armed: Bool) -> some View {
        switch tool {
        case .place(let kind):
            PVMark(kind.markKey, size: 17)
                .foregroundStyle(armed ? PVColor.accentForeground : PVKindColors(typeKey: kind.rawValue).ink)
        case .connect:
            Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                .font(.system(size: 13, weight: .medium))
        case .select:
            PVIcon(.regionRectangle, size: 17)
        }
    }

    private func identifier(of tool: EvidenceGraphTool) -> String {
        switch tool {
        case .place(let kind): "evidenceGraph.palette.\(kind.rawValue)"
        case .connect: "evidenceGraph.palette.connect"
        case .select: "evidenceGraph.palette.select"
        }
    }

    /// One palette button: armed is the accent fill with the graph ring, a disabled
    /// tool fades its label. The button takes no stop of its own: the toolbar is the one, and the
    /// ring shows on the tool the keyboard is on.
    private func paletteTool(_ tool: EvidenceGraphTool) -> some View {
        let title = tool.title
        let armed = model.isArmed(tool)
        let enabled = model.isEnabled(tool)
        return Button(action: { model.toggle(tool) }) {
            HStack(spacing: 8) {
                glyph(of: tool, armed: armed)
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
        .modifier(PaletteHelp(help: tool == .select ? L10n.EvidenceGraph.toolSelectHelp : nil))
        .accessibilityLabel(Text(verbatim: model.toolAccessibilityLabel(name: title, armed: armed)))
        .accessibilityAddTraits(armed ? [.isSelected] : [])
        .accessibilityIdentifier(identifier(of: tool))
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
