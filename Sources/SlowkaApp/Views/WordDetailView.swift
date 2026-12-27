import Language
import SwiftUI
import WordModel

struct WordDetailView: View {
    let model: AppModel
    let word: Word

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                languageBar
                header
                WordMeaningView(model: model, word: word)
                WordSentenceView(model: model, word: word)
                Text(origin)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(28)
            .frame(maxWidth: LAYOUT.MAX_WIDTH, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var languageBar: some View {
        HStack(spacing: 10) {
            Menu(Languages.title(word.language)) {
                ForEach(model.settings.userLanguages, id: \.self, content: languageButton)
                Divider()
                Menu("Inny język") {
                    ForEach(model.otherLanguages, id: \.self, content: languageButton)
                }
            }
            .fixedSize()
            if word.needsReview {
                Label("Język niepewny", systemImage: "questionmark.circle.fill")
                    .foregroundStyle(COLORS.REVIEW)
                    .font(.callout)
                Button("Zgadza się") { model.confirmLanguage(of: word) }
                    .controlSize(.small)
            }
            Spacer()
            LearnedButton(model: model, words: [word])
                .keyboardShortcut(SHORTCUTS.LEARNED)
        }
    }

    private func languageButton(_ code: String) -> some View {
        Button(Languages.title(code)) { model.changeLanguage(of: word, to: code) }
            .disabled(code == word.language)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .lastTextBaseline, spacing: 16) {
                RubyText(word: word, size: LAYOUT.HEADWORD_FONT_SIZE)
                    .textSelection(.enabled)
                Button("Odsłuchaj", systemImage: "speaker.wave.2.fill") { model.speak(word) }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.circle)
                    .controlSize(.large)
                    .help("Odsłuchaj wymowę, taka trafi na kartę")
            }
            if !caption.isEmpty {
                Text(caption)
                    .foregroundStyle(.secondary)
            }
            DisclosureGroup("Popraw zapis i wymowę") {
                WordSpellingForm(model: model, word: word)
                    .padding(.top, 8)
            }
            .font(.callout)
            .foregroundStyle(.secondary)
        }
    }

    private var caption: String {
        let found = word.surface == word.headword ? "" : "w tekście: \(word.surface)"
        return [word.partOfSpeech, found].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private var origin: String {
        "Dodano \(DayText.dayAndTime(word.createdAt))" + (word.origin.isEmpty ? "" : " · \(word.origin)")
    }
}
