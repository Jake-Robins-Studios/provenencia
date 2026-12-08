import SwiftUI

/// Immediate on/off control — the design system's `components/PVSwitch.jsx`.
/// A 32×18 track (accent when on, paper when off) and a 14pt thumb.
/// For a choice inside a form that is saved later, use ``PVCheckbox``.
struct PVSwitch: View {
    private let label: Text?
    private let accessibilityLabelText: Text?
    @Binding private var isOn: Bool
    private let isDisabled: Bool

    init(
        _ label: LocalizedStringResource,
        isOn: Binding<Bool>,
        isDisabled: Bool = false
    ) {
        self.label = Text(label)
        self.accessibilityLabelText = nil
        self._isOn = isOn
        self.isDisabled = isDisabled
    }

    init(
        verbatim label: String,
        isOn: Binding<Bool>,
        isDisabled: Bool = false
    ) {
        self.label = Text(verbatim: label)
        self.accessibilityLabelText = nil
        self._isOn = isOn
        self.isDisabled = isDisabled
    }

    /// Track only. Pass what VoiceOver should say.
    init(
        isOn: Binding<Bool>,
        isDisabled: Bool = false,
        accessibilityLabel: LocalizedStringResource
    ) {
        self.label = nil
        self.accessibilityLabelText = Text(accessibilityLabel)
        self._isOn = isOn
        self.isDisabled = isDisabled
    }

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: PVSpacing.space5) {
                track
                label?
                    .font(PVFont.body(size: PVTypeScale.bodySmall))
                    .foregroundStyle(PVColor.textPrimary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.5 : 1)
        .modifier(SwitchAccessibility(
            spoken: label == nil ? accessibilityLabelText : nil,
            isOn: isOn
        ))
    }

    /// Off-track paper. Dark mode uses the same ink as a resting border so the
    /// thumb still reads on the page.
    static let trackOff = Color.pvDynamic(light: PVPalette.paper300, dark: PVPalette.hex("#3C352C"))
    /// The track's size and the thumb's, which the canvas kit's toggle reads too.
    nonisolated static let trackSize = CGSize(width: 32, height: 18)
    nonisolated static let thumbDiameter: CGFloat = 14
    /// The gap between the thumb and the track's edge when the thumb is off.
    nonisolated static let thumbInset: CGFloat = 2

    /// How far the thumb's leading edge sits from the track's leading edge.
    nonisolated static func thumbOffset(isOn: Bool) -> CGFloat {
        isOn ? trackSize.width - thumbDiameter - thumbInset : thumbInset
    }

    private var track: some View {
        ZStack(alignment: .leading) {
            Capsule(style: .continuous)
                .fill(isOn ? PVColor.accent : Self.trackOff)
            Circle()
                .fill(PVPalette.paper0)
                .pvShadow(PVElevation.sm)
                .frame(width: Self.thumbDiameter, height: Self.thumbDiameter)
                .padding(.leading, Self.thumbOffset(isOn: isOn))
        }
        .frame(width: Self.trackSize.width, height: Self.trackSize.height)
        .pvAnimation(PVMotion.easeStandard, value: isOn)
    }
}

/// A labeled switch keeps its visible text. A track-only switch speaks `spoken`.
/// VoiceOver says "switch" (the toggle trait) and the value "On" or "Off".
private struct SwitchAccessibility: ViewModifier {
    var spoken: Text?
    var isOn: Bool

    private var value: Text {
        Text(isOn ? L10n.DesignSystem.switchOn : L10n.DesignSystem.switchOff)
    }

    func body(content: Content) -> some View {
        let marked = content.accessibilityAddTraits(.isToggle)
        if let spoken {
            marked
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken)
                .accessibilityValue(value)
        } else {
            marked
                .accessibilityElement(children: .combine)
                .accessibilityValue(value)
        }
    }
}

#Preview("PVSwitch") {
    PVSwitchPreview()
        .padding(PVSpacing.space8)
        .background(PVColor.surfacePage)
}

private struct PVSwitchPreview: View {
    @State private var shown = true
    @State private var hidden = false

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            PVSwitch(verbatim: "Show inferred relationships", isOn: $shown)
            PVSwitch(verbatim: "Off", isOn: $hidden)
            PVSwitch(verbatim: "Disabled", isOn: .constant(true), isDisabled: true)
        }
    }
}
