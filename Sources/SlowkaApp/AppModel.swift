import AppKit
import Capture
import Language
import Lexicon
import Observation
import Speech
import WordModel
import WordStore

@Observable
final class AppModel {
    private(set) var words: [Word] {
        didSet { if words != oldValue { backUp() } }
    }
    private(set) var builder: WordBuilder
    var tab: WordTab?
    var selectedID: Word.ID?
    var searchText = ""
    var settings: AppSettings { didSet { settingsChanged(from: oldValue) } }

    let lexicon: Lexicon
    let speaker: Speaker
    @ObservationIgnored let undoManager = UndoManager()
    @ObservationIgnored var showNotice: (Notice) -> Void = { _ in }
    @ObservationIgnored var showChoice: (SentenceChoice) -> Void = { _ in }
    @ObservationIgnored let startNotice: Notice?
    @ObservationIgnored private let folder: URL
    @ObservationIgnored private let store: WordStore
    @ObservationIgnored private var hasReportedFailedBackup = false

    init(folder: URL = AppModel.defaultFolder, lexicon: Lexicon? = nil) throws {
        self.folder = folder
        store = try WordStore(folder: folder)
        let saved = AppSettings.load(from: folder)
        let settings = saved ?? AppSettings()
        self.settings = settings
        startNotice = saved == nil ? .failure(TEXTS.DAMAGED_SETTINGS) : nil
        let lexicon = try lexicon ?? Lexicon(path: AppModel.lexiconPath)
        self.lexicon = lexicon
        builder = WordBuilder(lexicon: lexicon, userLanguages: settings.userLanguages)
        speaker = Speaker(cache: folder.appending(path: APP_DEFAULTS.RECORDINGS_FOLDER))
        words = try store.words()
        openFirstTab()
        if !store.hasBackups { backUp() }
    }

    static func openOfferingRestore(
        folder: URL = defaultFolder,
        lexicon: Lexicon? = nil,
        confirmRestore: (WordBackup) -> Bool
    ) throws -> AppModel? {
        do {
            return try AppModel(folder: folder, lexicon: lexicon)
        } catch let error as WordStoreError {
            guard case .unreadable(_, _, isDamaged: true) = error, let newest = WordStore.backups(in: folder).first else {
                throw error
            }
            guard confirmRestore(newest) else { return nil }
            try WordStore.replaceDamagedFile(in: folder, with: newest)
            return try AppModel(folder: folder, lexicon: lexicon)
        }
    }

    static var defaultFolder: URL {
        ProcessInfo.processInfo.environment[DATA_FOLDER.ENVIRONMENT_VARIABLE].map { URL(filePath: $0) }
            ?? URL.applicationSupportDirectory.appending(path: DATA_FOLDER.NAME)
    }

    private static var lexiconPath: String {
        Bundle.main.resourceURL!.appending(path: APP_DEFAULTS.LEXICON_FILE).path
    }

    private func settingsChanged(from old: AppSettings) {
        guard settings != old else { return }
        if settings.userLanguages != old.userLanguages {
            builder = WordBuilder(lexicon: lexicon, userLanguages: settings.userLanguages)
        }
        attempt { try settings.save(to: folder) }
    }

    func changeCards(_ change: (inout AppSettings) -> Void) {
        var changed = settings
        change(&changed)
        changed.anki.changedAt = Date()
        settings = changed
    }

    var languages: [String] {
        let present = Set(words.map(\.language))
        let first = settings.userLanguages.filter(present.contains)
        return first + Self.sortedByName(present.subtracting(first))
    }

    var otherLanguages: [String] {
        Self.sortedByName(Languages.ALL.filter { !settings.userLanguages.contains($0) })
    }

    private static func sortedByName(_ codes: some Sequence<String>) -> [String] {
        codes.sorted { Languages.name($0) < Languages.name($1) }
    }

    var tabs: [WordTab] {
        languages.map(WordTab.language) + (words.contains(where: \.needsReview) ? [.review] : [])
    }

    func open(_ tab: WordTab) {
        self.tab = tab
        selectedID = words.first { belongs($0, to: tab) }?.id
    }

    private func openFirstTab() {
        if let first = tabs.first {
            open(first)
        } else {
            tab = nil
        }
    }

    private func keepTabValid() {
        if let tab, tabs.contains(tab) { return }
        openFirstTab()
    }

    func count(in tab: WordTab) -> Int { words.count { belongs($0, to: tab) } }

    var visibleWords: [Word] {
        let query = Self.normalized(searchText)
        return words.filter { word in
            if query.isEmpty { return tab.map { belongs(word, to: $0) } ?? true }
            return [word.headword, word.reading, word.surface, word.meaning].contains { Self.normalized($0).contains(query) }
        }
    }

    var selectedWord: Word? { selectedID.flatMap(word) }

    func word(_ id: Word.ID) -> Word? { words.first { $0.id == id } }

    private func belongs(_ word: Word, to tab: WordTab) -> Bool {
        switch tab {
        case .language(let code): word.language == code
        case .review: word.needsReview
        }
    }

    private static func normalized(_ text: String) -> String {
        Script.hiragana(text)
            .replacing("ł", with: "l")
            .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    @discardableResult
    func capture(_ selection: Selection) -> Word? {
        guard let result = attempt({ try builder.build(selection) }) else { return nil }
        switch result {
        case .word(let word):
            return add(word)
        case .sentence(let choice):
            showChoice(choice)
            return nil
        }
    }

    @discardableResult
    func add(_ word: Word) -> Word? {
        attempt {
            let result = try store.add(word)
            let old = self.word(result.word.id)
            words = try store.words()
            switch result {
            case .added(let added):
                registerUndo("Dodanie słowa") { $0.delete(added) }
                showNotice(.added(added))
                translateIfNeeded(added)
            case .existing(let known, let gainedSentence):
                if gainedSentence, let old { registerUndo("Dopisanie zdania") { $0.update(old) } }
                showNotice(.known(known, gainedSentence: gainedSentence))
            }
            reveal(result.word)
            return result.word
        }
    }

    func reveal(_ word: Word) {
        searchText = ""
        tab = .language(word.language)
        selectedID = word.id
    }

    func update(_ word: Word) {
        guard let position = words.firstIndex(where: { $0.id == word.id }), words[position] != word else { return }
        let old = words[position]
        attempt {
            var reviewed = old
            reviewed.needsReview = word.needsReview
            let saved = try store.update(word, changesCard: reviewed != word)
            words[position] = saved
            registerUndo("Zmiana słowa") { $0.update(old) }
            if old.language != saved.language { reveal(saved) }
            keepTabValid()
        }
    }

    func change(_ word: Word, _ edit: (inout Word) -> Void) {
        var changed = word
        edit(&changed)
        if changed != word { update(changed) }
    }

    func delete(_ shown: Word) {
        guard let word = word(shown.id) else { return }
        attempt {
            let position = visibleWords.firstIndex(of: word)
            try store.delete(word)
            words.removeAll { $0.id == word.id }
            registerUndo("Usunięcie słowa") { $0.restore(word) }
            keepTabValid()
            if selectedID == word.id, let position {
                selectedID = visibleWords.isEmpty ? nil : visibleWords[min(position, visibleWords.count - 1)].id
            }
        }
    }

    func deleteSelected() {
        if let selectedWord { delete(selectedWord) }
    }

    private func restore(_ word: Word) {
        attempt {
            try store.add(word)
            words = try store.words()
            registerUndo { $0.delete(word) }
            reveal(word)
        }
    }

    private func registerUndo(_ name: String? = nil, _ undo: @escaping (AppModel) -> Void) {
        undoManager.registerUndo(withTarget: self, handler: undo)
        if let name, !undoManager.isUndoing, !undoManager.isRedoing { undoManager.setActionName(name) }
    }

    func changeLanguage(of word: Word, to language: String) {
        let changed = builder.changing(word, toLanguage: language)
        update(changed)
        translateIfNeeded(changed)
    }

    func confirmLanguage(of word: Word) { change(word) { $0.needsReview = false } }

    var backupFolderURL: URL { WordStore.backupFolderURL(in: folder) }

    func backups() -> [WordBackup] { store.backups() }

    private func backUp() {
        do {
            try store.backUp()
        } catch {
            guard !hasReportedFailedBackup else { return }
            hasReportedFailedBackup = true
            Task { showNotice(.failure(TEXTS.BACKUP_FAILED + error.localizedDescription)) }
        }
    }

    func restore(_ backup: WordBackup) {
        attempt {
            try store.restore(backup)
            undoManager.removeAllActions()
            words = try store.words()
            searchText = ""
            openFirstTab()
        }
    }

    func speak(_ word: Word) {
        attempt { try speaker.speak(word.spokenText, language: word.language, voice: settings.voices[word.language]) }
    }

    private func translateIfNeeded(_ word: Word) {
        guard word.meaning.isEmpty else { return }
        Task {
            guard let translation = await MachineTranslator.translateIfInstalled(word.headword, from: word.language) else {
                return
            }
            undoManager.disableUndoRegistration()
            setMachineTranslation(translation, for: word)
            undoManager.enableUndoRegistration()
        }
    }

    func setMachineTranslation(_ translation: String, for asked: Word) {
        guard let word = word(asked.id), word.meaning.isEmpty, word.language == asked.language, word.headword == asked.headword
        else { return }
        change(word) {
            $0.meaning = translation
            $0.meaningSource = .machineTranslation
        }
    }

    @discardableResult
    func attempt<T>(_ work: () throws -> T) -> T? {
        do {
            return try work()
        } catch {
            showNotice(.failure(error.localizedDescription))
            return nil
        }
    }
}
