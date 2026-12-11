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

    /// ``around(_:)`` for a format already resolved. It runs ``attributed(format:_:literal:)`` over one
    /// marker argument and splits there, so the format has the one parser.
    static func around(format: String) -> (before: String, after: String) {
        let marker = "\u{FFFC}"
        let text = String(attributed(format: format, [Argument(text: marker)]).characters)
        let parts = text.components(separatedBy: marker)
        let trim = { (part: String?) in part?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "" }
        return (trim(parts.first), trim(parts.dropFirst().first))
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
