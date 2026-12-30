import Foundation
import SlowkaServer

struct UsageError: LocalizedError {
    var errorDescription: String? { TEXTS.USAGE }
}

struct WrongEmailError: LocalizedError {
    let typed: String

    var errorDescription: String? { "„\(typed)” to nie jest adres e-mail." }
}

extension Email {
    init(argument: String) throws {
        guard let email = Email(argument) else { throw WrongEmailError(typed: argument) }
        self = email
    }
}
