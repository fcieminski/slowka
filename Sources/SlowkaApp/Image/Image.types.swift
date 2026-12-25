import Foundation
import ImageText
import WordModel

enum ImageDocumentError: LocalizedError {
    case unreadable(String)
    case locked(String)
    case remote

    var errorDescription: String? {
        switch self {
        case .unreadable(let name): "„\(name)” nie jest obrazem ani dokumentem PDF, który da się otworzyć."
        case .locked(let name): "„\(name)” jest zabezpieczony hasłem. Zapisz w Podglądzie kopię bez hasła i otwórz ją tutaj."
        case .remote: "To adres obrazu z internetu. Skopiuj obraz w przeglądarce i wklej go tutaj przez ⌘V."
        }
    }
}

extension ImageDocument {
    enum PageState {
        case reading
        case ready(ImagePage)
        case failed(String)
    }
}

extension ImageWindowView {
    struct Mark {
        let range: Range<String.Index>
        let word: Word.ID
    }
}
