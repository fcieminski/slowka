import Crypto
import CryptoExtras
import Foundation

actor PasswordHasher {
    private let rounds: Int

    init(rounds: Int = ROUNDS) { self.rounds = rounds }

    func hash(_ password: String) throws -> PasswordHash {
        let salt = Secret.bytes(count: Self.SALT_LENGTH_IN_BYTES)
        return PasswordHash(salt: salt, hash: try key(from: password, salt: salt).withUnsafeBytes { Data($0) })
    }

    func matches(_ password: String, _ saved: PasswordHash?) throws -> Bool {
        guard password.utf8.count <= Self.MAX_PASSWORD_IN_BYTES else { return false }
        let key = try key(from: password, salt: saved?.salt ?? Data(count: Self.SALT_LENGTH_IN_BYTES))
        return saved.map { key == SymmetricKey(data: $0.hash) } ?? false
    }

    private func key(from password: String, salt: Data) throws -> SymmetricKey {
        try KDF.Scrypt.deriveKey(
            from: Data(password.precomposedStringWithCanonicalMapping.utf8), salt: salt,
            outputByteCount: Self.HASH_LENGTH_IN_BYTES, rounds: rounds, blockSize: Self.BLOCK_SIZE,
            parallelism: Self.PARALLELISM)
    }
}
