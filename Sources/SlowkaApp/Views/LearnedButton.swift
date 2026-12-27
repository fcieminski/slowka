import SwiftUI
import WordModel

struct LearnedButton: View {
    let model: AppModel
    let words: [Word]

    var body: some View {
        if words.allSatisfy(\.isLearned) {
            Button("Przywróć do nauki", systemImage: "arrow.uturn.backward") { model.setLearned(false, for: words) }
                .help("Przenieś z powrotem na listę (⌘U)")
        } else {
            Button("Umiem", systemImage: "checkmark") { model.setLearned(true, for: words) }
                .help("Zdejmij z listy i przenieś do zakładki „Umiem” (⌘U)")
        }
    }
}
