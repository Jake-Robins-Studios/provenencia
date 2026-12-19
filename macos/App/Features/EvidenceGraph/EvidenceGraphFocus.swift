/// What holds the keyboard on the cards page's floating controls: the add-card toolbar, the Citations
/// list, and the New Citation button (the stop a Citations panel with no Citation is entered at).
enum EvidenceGraphFocus: Hashable {
    case palette
    case citationList
    case newCitation
}
