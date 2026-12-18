import SwiftUI

/// Lays crumbs out in one line, each cut on its own: a crumb is at most `maxCrumbWidth` wide, and
/// when the line is too narrow the crumbs share what is left fairly, the last (the page the
/// researcher is on) keeping as much of its width as the others' minimums allow. The width rule is
/// the static `widths`, which `PVBreadcrumbsLayoutTests` drives with made-up sizes; this is its
/// thin caller. The one crumb cut rule: do not write another.
///
/// Users: the Back / Forward menu's rows (S20-42) and, next, the toolbar's breadcrumb (S20-43).
/// A caller keeps its root crumb (the section) outside the trail, so the root is never cut: lay
/// out `crumbs.dropFirst()`.
///
/// Each subview is a `PVBreadcrumbLabel`-like cell. Its ideal width is its width at an
/// unspecified proposal; its minimum is `min(ideal, width at a proposed width of 0)`. A nil or
/// infinite proposed width lays out every crumb at its capped ideal; a finite one is `available`.
/// Crumbs align on their first text baseline.
struct PVBreadcrumbsLayout: Layout {
    /// The most a crumb takes, however much room there is (the board's maximum).
    static let maxCrumbWidth: CGFloat = 280

    let maxCrumbWidth: CGFloat
    let spacing: CGFloat

    init(maxCrumbWidth: CGFloat = PVBreadcrumbsLayout.maxCrumbWidth, spacing: CGFloat = PVSpacing.space3) {
        self.maxCrumbWidth = maxCrumbWidth
        self.spacing = spacing
    }

    /// Each crumb's width in `available`, which includes the n−1 gaps. A crumb's target is
    /// `max(minimum, min(ideal, maxWidth))`. Targets that fit are kept. If even the minimums do not
    /// fit, every crumb is at its minimum. Otherwise the last crumb takes
    /// `min(target, room − the others' minimums)` and the others water-fill what is left: with
    /// share = what is left ÷ the crumbs not yet settled, a pass first settles every crumb whose
    /// minimum is at least the share at its minimum (and starts the next pass); only a pass that
    /// floored none settles each crumb whose target is at most the share at its target. Stop when
    /// a pass settles none; the rest get the share.
    static func widths(
        ideals: [CGFloat],
        minimums: [CGFloat],
        maxWidth: CGFloat,
        available: CGFloat,
        spacing: CGFloat
    ) -> [CGFloat] {
        let count = ideals.count
        guard count > 0 else { return [] }
        let mins = (0..<count).map { index in
            index < minimums.count ? min(max(0, minimums[index]), ideals[index]) : 0
        }
        let targets = (0..<count).map { max(mins[$0], min(ideals[$0], maxWidth)) }
        let room = available - spacing * CGFloat(count - 1)
        if targets.reduce(0, +) <= room { return targets }
        if mins.reduce(0, +) >= room { return mins }

        var result = mins
        let last = count - 1
        let othersMinimum = mins.dropLast().reduce(0, +)
        result[last] = min(targets[last], room - othersMinimum)
        var left = room - result[last]
        var open = Array(0..<last)
        while !open.isEmpty {
            let share = left / CGFloat(open.count)
            // Floored crumbs settle first: a crumb taken at its target before the floors are paid
            // could leave the line over `available`.
            let floored = open.filter { mins[$0] >= share }
            let settled = floored.isEmpty ? open.filter { targets[$0] <= share } : floored
            if settled.isEmpty {
                for index in open { result[index] = share }
                break
            }
            for index in settled { result[index] = floored.isEmpty ? targets[index] : mins[index] }
            left -= settled.reduce(0) { $0 + result[$1] }
            open.removeAll { settled.contains($0) }
        }
        return result
    }

    private func crumbWidths(_ subviews: Subviews, proposedWidth: CGFloat?) -> [CGFloat] {
        let ideals = subviews.map { $0.sizeThatFits(.unspecified).width }
        let minimums = subviews.map { min($0.sizeThatFits(ProposedViewSize(width: 0, height: nil)).width, $0.sizeThatFits(.unspecified).width) }
        let available = proposedWidth.flatMap { $0.isFinite ? $0 : nil } ?? .infinity
        return Self.widths(
            ideals: ideals, minimums: minimums, maxWidth: maxCrumbWidth, available: available, spacing: spacing
        )
    }

    /// Where each crumb's top sits so that every first baseline is level, and the line's height.
    private func rows(_ subviews: Subviews, widths: [CGFloat]) -> (tops: [CGFloat], height: CGFloat) {
        let dimensions = zip(subviews, widths).map {
            $0.dimensions(in: ProposedViewSize(width: $1, height: nil))
        }
        let baseline = dimensions.map { $0[.firstTextBaseline] }.max() ?? 0
        let tops = dimensions.map { baseline - $0[.firstTextBaseline] }
        let height = zip(dimensions, tops).map { $0.height + $1 }.max() ?? 0
        return (tops, height)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let widths = crumbWidths(subviews, proposedWidth: proposal.width)
        let total = widths.reduce(0, +) + spacing * CGFloat(max(0, widths.count - 1))
        return CGSize(width: total, height: rows(subviews, widths: widths).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let widths = crumbWidths(subviews, proposedWidth: bounds.width)
        let tops = rows(subviews, widths: widths).tops
        var x = bounds.minX
        for (index, subview) in subviews.enumerated() {
            subview.place(
                at: CGPoint(x: x, y: bounds.minY + tops[index]),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: widths[index], height: nil)
            )
            x += widths[index] + spacing
        }
    }
}

#Preview {
    PVBreadcrumbsLayout {
        PVBreadcrumbLabel(text: "Register of Baptisms, Marriages and Burials of the Parish of St Mary the Virgin, Whitechapel, Middlesex, 1813–1837")
        PVBreadcrumbLabel(text: "Baptisms, page 214: Ada Robins and her three younger siblings", separator: "›", glyph: .symbol(.network))
        PVBreadcrumbLabel(text: "Citations", style: .leaf, separator: "›")
    }
    .frame(width: 560, alignment: .leading)
    .padding(PVSpacing.space9)
    .background(PVColor.surfacePage)
}
