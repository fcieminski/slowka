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
        didSet { if words != oldValue { wordsChanged() } }
    }
    private(set) var builder: WordBuilder
    var tab: WordTab?
    var selectedIDs: Set<Word.ID> = []
    var searchText = "" { didSet { if searchText != oldValue, selectedIDs.count > 1 { selectedIDs = [] } } }
    var settings: AppSettings { didSet { settingsChanged(from: oldValue) } }

    let dictionaries: DictionaryLibrary
    let speaker: Speaker
    let sync: SyncModel
    @ObservationIgnored let undoManager = UndoManager()
    @ObservationIgnored var showNotice: (Notice) -> Void = { _ in }
    @ObservationIgnored var showChoice: (SentenceChoice) -> Void = { _ in }
    @ObservationIgnored let startNotice: Notice?
    @ObservationIgnored private let folder: URL
    @ObservationIgnored private let store: WordStore
    @ObservationIgnored private var hasReportedFailedBackup = false

    init(folder: URL = AppModel.defaultFolder, resources: URL = Bundle.main.resourceURL!) throws {
        self.folder = folder
        store = try WordStore(folder: folder)
        let saved = AppSettings.load(from: folder)
        let settings = saved ?? AppSettings()
        self.settings = settings
        let dictionaries = try DictionaryLibrary(
            resources: resources, folder: folder.appending(path: APP_DEFAULTS.DICTIONARY_FOLDER))
        self.dictionaries = dictionaries
        let missing = settings.userLanguages.filter { !dictionaries.has($0) && dictionaries.canAdd($0) }
        startNotice =
            saved == nil
            ? .failure(TEXTS.DAMAGED_SETTINGS)
            : missing.isEmpty ? nil : .failure(TEXTS.MISSING_DICTIONARIES + Languages.names(missing) + TEXTS.WHERE_TO_ADD)
        builder = WordBuilder(lexicon: dictionaries.lexicon, userLanguages: settings.userLanguages)
        speaker = Speaker(cache: folder.appending(path: APP_DEFAULTS.RECORDINGS_FOLDER))
        sync = SyncModel(store: store, folder: folder)
        words = try store.words()
        openFirstTab()
        if !store.hasBackups { backUp() }
        dictionaries.lexiconChanged = { [weak self] in self?.renewBuilder() }
        sync.receiveWords = { [weak self] in self?.showReceivedWords() }
        sync.reportSignedOut = { [weak self] in self?.showNotice(.failure($0)) }
    }

    static func openOfferingRestore(
        folder: URL = defaultFolder,
        resources: URL = Bundle.main.resourceURL!,
        confirmRestore: (WordBackup) -> Bool
    ) throws -> AppModel? {
        do {
            return try AppModel(folder: folder, resources: resources)
        } catch let error as WordStoreError {
            guard case .unreadable(_, _, isDamaged: true) = error, let newest = WordStore.backups(in: folder).first else {
                throw error
            }
            guard confirmRestore(newest) else { return nil }
            try WordStore.replaceDamagedFile(in: folder, with: newest)
            return try AppModel(folder: folder, resources: resources)
        }
    }

    static var defaultFolder: URL {
        ProcessInfo.processInfo.environment[DATA_FOLDER.ENVIRONMENT_VARIABLE].map { URL(filePath: $0) }
            ?? URL.applicationSupportDirectory.appending(path: DATA_FOLDER.NAME)
    }

    private func settingsChanged(from old: AppSettings) {
        guard settings != old else { return }
        if settings.userLanguages != old.userLanguages { renewBuilder() }
        attempt { try settings.save(to: folder) }
    }

    private func renewBuilder() {
        builder = WordBuilder(lexicon: dictionaries.lexicon, userLanguages: settings.userLanguages)
    }

    func hasDictionary(_ language: String) -> Bool {
        settings.userLanguages.contains(language) && dictionaries.has(language)
    }

    func addDictionary(_ language: String) async {
        guard !dictionaries.downloading.contains(language) else { return }
        do {
            try await dictionaries.install(language)
            if !settings.userLanguages.contains(language) { settings.userLanguages.append(language) }
        } catch {
            showNotice(.failure("\(Languages.title(language)): \(error.localizedDescription)"))
        }
    }

    func removeDictionary(_ language: String) {
        settings.userLanguages.removeAll { $0 == language }
        attempt { try dictionaries.remove(language) }
    }

    func changeCards(_ change: (inout AppSettings) -> Void) {
        var changed = settings
        change(&changed)
        changed.anki.changedAt = Date()
        settings = changed
    }

    var languages: [String] {
        let present = Set(words.filter { !$0.isLearned }.map(\.language))
        let first = settings.userLanguages.filter(present.contains)
        return first + Languages.sortedByName(present.subtracting(first))
    }

    var otherLanguages: [String] {
        Languages.sortedByName(Languages.ALL.filter { !settings.userLanguages.contains($0) })
    }

    var tabs: [WordTab] {
        languages.map(WordTab.language) + [.review, .learned].filter { count(in: $0) > 0 }
    }

    func open(_ tab: WordTab) {
        self.tab = tab
        selectedIDs = Set(words(in: tab).prefix(1).map(\.id))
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
        if searchText.isEmpty { openFirstTab() } else { tab = tabs.first }
    }

    func words(in tab: WordTab) -> [Word] { words.filter { self.tab(tab, contains: $0) } }

    func count(in tab: WordTab) -> Int { words(in: tab).count }

    var visibleWords: [Word] {
        let query = Self.normalized(searchText)
        return words.filter { word in
            if query.isEmpty { return tab.map { self.tab($0, contains: word) } ?? true }
            return [word.headword, word.reading, word.surface, word.meaning].contains { Self.normalized($0).contains(query) }
        }
    }

    var selectedWords: [Word] { words(selectedIDs) }

    var selectedWord: Word? { selectedWords.count == 1 ? selectedWords[0] : nil }

    var wordsToExport: [Word] { selectedWords.count > 1 ? selectedWords : words.filter { !$0.isLearned } }

    func words(_ ids: Set<Word.ID>) -> [Word] { words.filter { ids.contains($0.id) } }

    func word(_ id: Word.ID) -> Word? { words.first { $0.id == id } }

    private func tab(_ tab: WordTab, contains word: Word) -> Bool {
        switch tab {
        case .language(let code): word.language == code && !word.isLearned
        case .review: word.needsReview && !word.isLearned
        case .learned: word.isLearned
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
                registerUndo("Dodanie słowa") { $0.delete([added]) }
                showNotice(.added(added))
                translateIfNeeded(added)
            case .existing(let known, let gainedSentence):
                if gainedSentence, let old { registerUndo("Dopisanie zdania", ofEditFrom: old, to: known) }
                showNotice(.known(known, gainedSentence: gainedSentence))
            }
            reveal([result.word])
            return result.word
        }
    }

    func reveal(_ shown: [Word]) {
        guard let first = shown.first else { return }
        let tab = first.isLearned ? WordTab.learned : .language(first.language)
        searchText = ""
        self.tab = tab
        selectedIDs = Set(shown.filter { self.tab(tab, contains: $0) }.map(\.id))
    }

    func update(_ word: Word) {
        guard let position = words.firstIndex(where: { $0.id == word.id }), words[position] != word else { return }
        let old = words[position]
        attempt {
            var reviewed = old
            reviewed.needsReview = word.needsReview
            let saved = try store.update(word, changesCard: reviewed != word)
            words[position] = saved
            registerUndo("Zmiana słowa", ofEditFrom: old, to: saved)
            if old.language != saved.language { reveal([saved]) }
            keepTabValid()
        }
    }

    func change(_ word: Word, _ edit: (inout Word) -> Void) {
        guard var changed = self.word(word.id) else { return }
        edit(&changed)
        update(changed)
    }

    func delete(_ shown: [Word]) {
        let deleted = words(Set(shown.map(\.id)))
        guard !deleted.isEmpty else { return }
        takeOffList(deleted) {
            try store.delete(deleted)
            registerUndo(deleted.count == 1 ? "Usunięcie słowa" : "Usunięcie słów") { $0.restore(deleted) }
        }
    }

    func deleteSelected() { delete(selectedWords) }

    private func restore(_ deleted: [Word]) {
        attempt {
            for word in deleted { try store.add(word) }
            words = try store.words()
            registerUndo { $0.delete(deleted) }
            reveal(deleted)
        }
    }

    func setLearned(_ isLearned: Bool, for shown: [Word]) {
        let changed = words(Set(shown.map(\.id))).filter { $0.isLearned != isLearned }
        guard !changed.isEmpty else { return }
        takeOffList(changed) {
            try store.setLearned(isLearned, for: changed)
            registerUndo(isLearned ? "Przeniesienie do „Umiem”" : "Przywrócenie do nauki") {
                $0.setLearned(!isLearned, for: changed)
            }
        }
    }

    private func wordsChanged() {
        backUp()
        sync.syncSoon()
    }

    private func showReceivedWords() {
        attempt {
            let received = try store.words()
            guard received != words else { return }
            let position = visibleWords.firstIndex { selectedIDs.contains($0.id) }
            selectedIDs = Set(selectedWords.map { id(of: $0, in: received) })
            words = received
            keepTabValid()
            if let position { keepSelectionVisible(near: position) }
        }
    }

    private func id(of word: Word, in received: [Word]) -> Word.ID {
        if received.contains(where: { $0.id == word.id }) { return word.id }
        return received.first { $0.isSameEntry(as: word) }?.id ?? word.id
    }

    private func takeOffList(_ changed: [Word], _ change: () throws -> Void) {
        attempt {
            let ids = Set(changed.map(\.id))
            let position = visibleWords.firstIndex { ids.contains($0.id) } ?? 0
            try change()
            words = try store.words()
            keepTabValid()
            if !selectedIDs.isDisjoint(with: ids) { keepSelectionVisible(near: position) }
        }
    }

    private func keepSelectionVisible(near position: Int) {
        let visible = visibleWords.map(\.id)
        let stillVisible = selectedIDs.intersection(visible)
        let neighbor = visible.isEmpty ? [] : [visible[min(position, visible.count - 1)]]
        selectedIDs = stillVisible.isEmpty ? Set(neighbor) : stillVisible
    }

    private func registerUndo(_ name: String? = nil, _ undo: @escaping (AppModel) -> Void) {
        undoManager.registerUndo(withTarget: self, handler: undo)
        if let name, !undoManager.isUndoing, !undoManager.isRedoing { undoManager.setActionName(name) }
    }

    private func registerUndo(_ name: String, ofEditFrom old: Word, to new: Word) {
        registerUndo(name) { $0.change(new) { $0.undoEdit(from: old, to: new) } }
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

    func speak(_ word: Word) { speak(word.spokenText, in: word.language) }

    func speakSample(in language: String) {
        let word = words.first { $0.language == language }
        speak(word?.spokenText ?? Languages.nativeName(language), in: language)
    }

    private func speak(_ text: String, in language: String) {
        attempt { try speaker.speak(text, language: language, voice: settings.voices[language]) }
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
