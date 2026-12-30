import HTTPTypes

enum ATTEMPT_RULES {
    static let REQUESTS_FROM_ADDRESS = AttemptRule(
        maxAttempts: 600, windowInSeconds: 60, refusal: "Za dużo zapytań naraz. Spróbuj ponownie za minutę.")
    static let PASSWORDS_FROM_ADDRESS = AttemptRule(
        maxAttempts: 20, windowInSeconds: 15 * 60, refusal: "Za dużo prób. Spróbuj ponownie za 15 minut.")
    static let PASSWORDS_FOR_ACCOUNT = AttemptRule(
        maxAttempts: 60, windowInSeconds: 15 * 60,
        refusal: "Za dużo prób logowania na to konto. Spróbuj ponownie za 15 minut albo ustaw nowe hasło kodem.")
    static let CODES_FROM_ADDRESS = AttemptRule(
        maxAttempts: 20, windowInSeconds: 24 * 60 * 60, refusal: "Z tej sieci poproszono dziś o za dużo kodów. Spróbuj jutro.")
    static let CODES_FOR_EMAIL = AttemptRule(
        maxAttempts: 3, windowInSeconds: 60 * 60,
        refusal: "O kod na ten adres poproszono już kilka razy. Zajrzyj do spamu albo spróbuj ponownie za godzinę.")
}

enum PROXY {
    static let CLIENT_ADDRESS = HTTPField.Name("X-Real-IP")!
}

extension ClientAddress {
    static let IPV6_NETWORK_LENGTH_IN_BYTES = 7
    static let MAPPED_IPV4_PREFIX = [UInt8](repeating: 0, count: 10) + [0xff, 0xff]
}
