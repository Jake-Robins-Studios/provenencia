/// What holds the keyboard on the cards page's floating controls: the add-card toolbar, the Citations
/// list, and the New Citation button (the stop a Citations panel with no Citation is entered at).
enum EvidenceGraphFocus: Hashable {
    case palette
    case citationList
    case newCitation
}

/// A place the Graph menu's Go to items move the keyboard to.
enum EvidenceGraphGoTo: Equatable {
    case palette, citations, cards
}

/// The model's ask that the keyboard move, carried out by the page's views: a float takes SwiftUI
/// focus (`.focus`), the cards take the keys from the canvas (`.cards`). Each ask is a new
/// `generation`, so asking for the same place twice is two requests.
struct EvidenceGraphGoToRequest: Equatable {
    enum Landing: Equatable {
        case focus(EvidenceGraphFocus)
        case cards
    }

    let landing: Landing
    let generation: Int
}
