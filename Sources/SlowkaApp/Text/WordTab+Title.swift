import WordModel

extension WordTab {
    var title: String {
        switch self {
        case .language(let code): Languages.title(code)
        case .review: "Do sprawdzenia"
        case .learned: "Umiem"
        }
    }
}
