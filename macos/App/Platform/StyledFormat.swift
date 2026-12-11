import Foundation

/// A localized format whose arguments carry their own styling, so a sentence like "Mary from the
/// *Census* belongs in…" is one translatable format with the names and the Source title styled
/// where the translation puts them.
enum StyledFormat {
    /// One argument: its text and the attributes it is drawn with.
    struct Argument {
        var text: String
        var attributes: AttributeContainer = AttributeContainer()
    }

    /// The resource's format with `arguments` filled in. `%1$@` names an argument by position;
    /// a plain `%@` takes the next one; `%%` is a percent sign. Text outside an argument has no
    /// attributes, unless `literal` says how it is drawn: a sentence that styles its connecting
    /// word ("joins") keeps that word inside the one translatable format.
    static func attributed(
        _ resource: LocalizedStringResource,
        _ arguments: [Argument],
        literal: AttributeContainer = AttributeContainer()
    ) -> AttributedString {
        attributed(format: L10n.string(resource), arguments, literal: literal)
    }

    /// The words either side of a format's one argument, each trimmed of whitespace, for a line that
    /// draws a view (a title) in the argument's place: "via %@" is ("via", ""), "%@ de" is ("", "de").
    /// A format with no argument is all before.
    static func around(_ resource: LocalizedStringResource) -> (before: String, after: String) {
        around(format: L10n.string(resource))
    }

    /// ``around(_:)`` for a format already resolved: the one-argument case of ``pieces(format:arguments:)``.
    static func around(format: String) -> (before: String, after: String) {
        let literals = pieces(format: format, arguments: 1).literals
        let trim = { (part: String?) in part?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "" }
        return (trim(literals.first), trim(literals.dropFirst().first))
    }

    /// A format's shape: the literal text around its `arguments` slots and the order the slots appear in
    /// (0-based argument indices; a slot the format drops is left out). It runs
    /// ``attributed(format:_:literal:)`` once over one private-use marker per argument, so the format has
    /// the one parser. `literals` has one more entry than `order`.
    static func pieces(format: String, arguments: Int) -> (literals: [String], order: [Int]) {
        let base: UInt32 = 0xE000
        let markers = (0..<arguments).compactMap { Unicode.Scalar(base + UInt32($0)).map(Character.init) }
        let text = String(attributed(format: format, markers.map { Argument(text: String($0)) }).characters)
        var literals = [""]
        var order: [Int] = []
        for char in text {
            if let slot = markers.firstIndex(of: char) {
                order.append(slot)
                literals.append("")
            } else {
                literals[literals.count - 1].append(char)
            }
        }
        return (literals, order)
    }

    /// ``attributed(_:_:literal:)`` for a format already resolved.
    static func attributed(
        format: String,
        _ arguments: [Argument],
        literal literalAttributes: AttributeContainer = AttributeContainer()
    ) -> AttributedString {
        var result = AttributedString()
        var literal = ""
        var next = 0
        func flush() {
            if !literal.isEmpty {
                var piece = AttributedString(literal)
                piece.mergeAttributes(literalAttributes)
                result += piece
            }
            literal = ""
        }
        func append(_ index: Int) {
            guard arguments.indices.contains(index) else { return }
            flush()
            var piece = AttributedString(arguments[index].text)
            piece.mergeAttributes(arguments[index].attributes)
            result += piece
        }
        var characters = format[...]
        while let char = characters.first {
            guard char == "%" else {
                literal.append(char)
                characters = characters.dropFirst()
                continue
            }
            let rest = characters.dropFirst()
            if rest.first == "%" {
                literal.append("%")
                characters = rest.dropFirst()
            } else if rest.first == "@" {
                append(next)
                next += 1
                characters = rest.dropFirst()
            } else if let digits = Optional(rest.prefix(while: \.isNumber)), !digits.isEmpty,
                      rest.dropFirst(digits.count).hasPrefix("$@"), let position = Int(digits) {
                append(position - 1)
                characters = rest.dropFirst(digits.count + 2)
            } else {
                literal.append(char)
                characters = rest
            }
        }
        flush()
        return result
    }
}
