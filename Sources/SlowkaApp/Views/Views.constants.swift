import SwiftUI
import UniformTypeIdentifiers
import WordModel

enum COLORS {
    static let ACCENT_ON_LIGHT = NSColor(red: 0.18, green: 0.27, blue: 0.62, alpha: 1)
    static let ACCENT_ON_DARK = NSColor(red: 0.56, green: 0.65, blue: 0.98, alpha: 1)
    static let ACCENT_IN_APPKIT = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? ACCENT_ON_DARK : ACCENT_ON_LIGHT
    }
    static let ACCENT = Color(nsColor: ACCENT_IN_APPKIT)
    static let REVIEW = Color.orange
}

enum SHORTCUTS {
    static let LEARNED = KeyboardShortcut("u")
}

enum FONTS {
    static let JAPANESE_HEADWORD = "HiraMinProN-W6"
    static let JAPANESE_SENTENCE = "HiraMinProN-W3"
    static let READING = "HiraginoSans-W3"
}

enum SENTENCE_FONT_SIZE {
    static let JAPANESE: CGFloat = 19
    static let OTHER: CGFloat = 18
}

extension MainView {
    enum LAYOUT {
        static let INITIAL_SIZE = CGSize(width: 960, height: 640)
        static let MIN_SIZE = CGSize(width: 800, height: 480)
        static let MIN_LIST_WIDTH: CGFloat = 260
        static let IDEAL_LIST_WIDTH: CGFloat = 320
        static let MAX_LIST_WIDTH: CGFloat = 440
    }
}

extension SettingsView {
    enum LAYOUT {
        static let SIZE = CGSize(width: 700, height: 460)
    }
}

extension LanguageSettings {
    enum TEXTS {
        static let ONLY_THESE = """
            \(APP.NAME) szuka słów tylko w tych słownikach. Usunięcie słownika nie usuwa zapisanych słów.
            """
        static let NOT_INSTALLED = "słownik niepobrany"
        static let NOT_AVAILABLE = "nie ma takiego słownika"
    }
}

extension DictionaryPicker {
    enum LAYOUT {
        static let SIZE = CGSize(width: 420, height: 460)
        static let BUTTON_WIDTH: CGFloat = 60
    }

    enum TEXTS {
        static let EXPLANATION = """
            Słownik powstanie z najnowszych danych Wikisłownika. Pobierze się raz i będzie działał bez internetu.
            """
        static let INSTALLED = "na tym Macu"
    }
}

extension SyncButton {
    enum ICONS {
        static let USUAL = "arrow.triangle.2.circlepath"
        static let PROBLEM = "exclamationmark.arrow.triangle.2.circlepath"
    }

    enum TEXTS {
        static let CONNECTED = "Wyślij zmiany na stronę i pobierz z niej nowe"
        static let NOT_CONNECTED = "Połącz ze stroną, żeby mieć te same słowa w telefonie"
    }
}

extension SyncDetails {
    enum LAYOUT {
        static let WIDTH: CGFloat = 480
    }
}

extension SourceSettings {
    static let LAME_PROJECT_PAGE = "https://lame.sourceforge.io"
}

extension WelcomeView {
    enum LAYOUT {
        static let MAX_WIDTH: CGFloat = 560
        static let TITLE_FONT_SIZE: CGFloat = 28
        static let ICON_WIDTH: CGFloat = 30
    }
}

extension AddWordView {
    enum LAYOUT {
        static let WIDTH: CGFloat = 320
        static let SENTENCE_LINES = 2...4
    }
}

extension FloatingCard {
    enum LAYOUT {
        static let CORNER: CGFloat = 14
    }
}

extension CloseButton {
    enum LAYOUT {
        static let SIZE: CGFloat = 20
    }
}

extension NoticeView {
    enum LAYOUT {
        static let WIDTH: CGFloat = 340
        static let HEADWORD_FONT_SIZE: CGFloat = 26
        static let MAX_MEANING_LINES = 4
    }
}

extension ChoiceView {
    enum LAYOUT {
        static let WIDTH: CGFloat = 420
        static let MAX_TEXT_HEIGHT: CGFloat = 260
        static let FONT_SIZE: CGFloat = 18
        static let WORD_CORNER: CGFloat = 5
        static let HOVERED_WORD_OPACITY = 0.18
    }
}

extension ExportView {
    enum LAYOUT {
        static let WIDTH: CGFloat = 420
        static let MAX_LINES_OF_UNREADABLE_WORDS = 6
    }

    enum PACKAGE {
        static let FILE_NAME = "\(APP.NAME).apkg"
        static let FILE_TYPE = UTType(filenameExtension: "apkg", conformingTo: .data)!
    }
}

extension ExportWordPicker {
    enum LAYOUT {
        static let HEIGHT: CGFloat = 200
    }
}

extension CommitField {
    enum LAYOUT {
        static let CORNER: CGFloat = 8
        static let BACKGROUND_OPACITY = 0.35
        static let FOCUSED_BACKGROUND_OPACITY = 0.7
        static let FOCUSED_BORDER_OPACITY = 0.6
    }
}

extension RubyText {
    enum LAYOUT {
        static let RUBY_SIZE_IN_BASE_SIZES: CGFloat = 0.42
        static let RUBY_GAP_IN_BASE_SIZES: CGFloat = 0.04
    }
}

extension SentenceText {
    enum LAYOUT {
        static let LINE_SPACING: CGFloat = 7
        static let LINE_HEIGHT_WITH_RUBY: CGFloat = 29
        static let RUBY_SIZE_IN_BASE_SIZES: CGFloat = 0.5
    }
}

extension LanguageTabs {
    enum LAYOUT {
        static let BACKGROUND_OPACITY = 0.4
        static let SELECTED_BACKGROUND_OPACITY = 0.16
    }
}

extension WordRow {
    enum LAYOUT {
        static let HEADWORD_FONT_SIZE: CGFloat = 16
        static let READING_FONT_SIZE: CGFloat = 11
        static let REVIEW_DOT_SIZE: CGFloat = 7
    }
}

extension WordDetailView {
    enum LAYOUT {
        static let MAX_WIDTH: CGFloat = 620
        static let HEADWORD_FONT_SIZE: CGFloat = 44
    }
}

extension WordSpellingForm {
    enum LAYOUT {
        static let READING_FONT_SIZE: CGFloat = 13
    }
}

extension WordMeaningView {
    enum LAYOUT {
        static let MAX_OTHER_ENTRIES = 6
    }
}

extension EntryButton {
    enum LAYOUT {
        static let HEADWORD_FONT_SIZE: CGFloat = 15
        static let READING_FONT_SIZE: CGFloat = 12
        static let CORNER: CGFloat = 8
        static let HOVERED_OPACITY = 0.6
    }
}
