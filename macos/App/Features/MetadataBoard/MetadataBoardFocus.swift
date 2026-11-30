/// What holds keyboard focus on a metadata board, so a write that moves a row between the
/// suggestions and the saved list (which rebuilds its views) can put focus back.
enum MetadataBoardFocus: Hashable {
    /// A suggestion row's value input.
    case value(String)
    /// A row's "⋯" menu button.
    case valueMark(String)
    /// The form board's Add field button, where focus lands when a write leaves no row.
    case addField
}
