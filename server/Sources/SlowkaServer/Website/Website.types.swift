import Foundation
import Hummingbird

public struct Website: Sendable {
    let address: String
    let operatorName: String
    let contact: Email
    let mail: MailSettings?
    let managementKeyHash: String?
    let version: String?
}

struct MailSettings: Sendable {
    let sender: Email
    let key: String
    let isRegistrationOpen: Bool
}

struct SiteCard: ResponseEncodable {
    let operatorName: String?
    let contact: String?
    let sendsCodes: Bool
    let isRegistrationOpen: Bool
    let version: String?
}

struct MissingSettingError: LocalizedError {
    let name: String

    var errorDescription: String? { "Brakuje ustawienia \(name). Wszystkie ustawienia strony opisuje server/README.md." }
}

struct WrongSettingError: LocalizedError {
    let name: String
    let example: String

    var errorDescription: String? { "Ustawienie \(name) ma złą wartość. Powinno wyglądać tak: \(name)=\(example)" }
}
