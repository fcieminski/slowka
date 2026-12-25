import CryptoKit
import Foundation

extension String {
    var stableNumber: UInt64 {
        SHA256.hash(data: Data(utf8)).withUnsafeBytes { UInt64(bigEndian: $0.loadUnaligned(as: UInt64.self)) }
    }
}
