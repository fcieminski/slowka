import Capture
import Hummingbird
import WordModel

struct CaptureController: Sendable {
    let stores: WordStores
    let lookups: WordLookups

    func addRoutes(to group: RouterGroup<AccountContext>) {
        group.post("capture", use: captureSelection)
        group.post("capture/word", use: captureWord)
    }

    @Sendable private func captureSelection(_ request: Request, context: AccountContext) async throws -> CaptureReply {
        let selected = try await request.decode(as: SelectionRequest.self, context: context)
        let lookup = try lookups.lookup(for: context.accountID)
        return switch try lookup.find(selected) {
        case .word(let word): CaptureReply(saved: try await save(word, using: lookup, context))
        case .sentence(let choice): CaptureReply(choice: TextChoice(choice))
        }
    }

    @Sendable private func captureWord(_ request: Request, context: AccountContext) async throws -> CaptureReply {
        let place = try await request.decode(as: PlaceRequest.self, context: context)
        let lookup = try lookups.lookup(for: context.accountID)
        return CaptureReply(saved: try await save(try lookup.word(at: place), using: lookup, context))
    }

    private func save(_ word: Word, using lookup: WordLookup, _ context: AccountContext) async throws -> SavedWord {
        let checked = try word.cleaned.checked()
        let result = AddReply(try await stores.changeWithinLimit(context.accountID) { try $0.add(checked) })
        return SavedWord(card: lookup.card(of: result.word), isNew: result.isNew, gainedSentence: result.gainedSentence)
    }
}
