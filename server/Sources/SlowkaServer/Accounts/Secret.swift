import Crypto
import Foundation

enum Secret {
    static func code() -> String {
        (0..<CODE_PARTS).map { _ in
            String((0..<CODE_PART_LENGTH).map { _ in CODE_ALPHABET.randomElement()! })
        }
        .joined(separator: CODE_SEPARATOR)
    }

    static func token() -> String { hex(bytes(count: TOKEN_LENGTH_IN_BYTES)) }

    static func codeHash(_ typed: String) -> String {
        hash(String(String(typed.unicodeScalars.filter(\.isASCII)).uppercased().filter(CODE_ALPHABET.contains)))
    }

    static func hash(_ secret: String) -> String { hex(SHA256.hash(data: Data(secret.utf8))) }

    static func bytes(count: Int) -> Data { Data((0..<count).map { _ in UInt8.random(in: .min ... .max) }) }

    private static func hex(_ bytes: some Sequence<UInt8>) -> String { bytes.map { String(format: "%02x", $0) }.joined() }
}
