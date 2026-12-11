import Foundation

/// The values a sheet edits: a name, a date or a picture.
enum ObservationValueSheet: Equatable, Sendable {
    case name
    case date
    case depiction
}

/// How a card's row edits a value of one type: typed into a field, picked from a list, or
/// in a sheet over the graph. The one table of it: the card's Property list and its value step
/// both read it.
enum ObservationValueEditor: Equatable, Sendable {
    /// A line of text.
    case text
    /// A whole number, typed.
    case number
    /// One of the Property's terms, picked.
    case term
    /// Yes or no, picked like a term.
    case choice
    /// A name, a date or a picture: a sheet edits it, not the row.
    case sheet(ObservationValueSheet)

    /// Whether the card's row edits the value itself: every editor but the sheet's.
    var editsInline: Bool {
        if case .sheet = self { return false }
        return true
    }

    /// Whether the card hosts the editor: every one but the picture's sheet, which the composer
    /// still hosts.
    var offeredOnCard: Bool { self != .sheet(.depiction) }

    /// The editor of a value type; nil for a Subject value, which no row edits.
    init?(_ valueType: PropertyValueType) {
        switch valueType {
        case .text: self = .text
        case .integer: self = .number
        case .term: self = .term
        case .boolean: self = .choice
        case .date: self = .sheet(.date)
        case .name: self = .sheet(.name)
        case .depiction: self = .sheet(.depiction)
        case .subject: return nil
        }
    }

    /// The editor of a Property, from its stored value type; nil when the type is not known.
    init?(property: CatalogProperty) {
        guard let type = PropertyValueType(rawValue: property.valueType) else { return nil }
        self.init(type)
    }
}
