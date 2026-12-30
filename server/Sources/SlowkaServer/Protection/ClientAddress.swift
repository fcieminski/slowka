import Foundation
import NIOCore

struct ClientAddress: Hashable, Sendable {
    private let network: [UInt8]

    init(_ address: SocketAddress?) {
        switch address {
        case .v4(let address):
            network = withUnsafeBytes(of: address.address.sin_addr) { Array($0) }
        case .v6(let address):
            let bytes = withUnsafeBytes(of: address.address.sin6_addr) { Array($0) }
            let isIPv4 = bytes.starts(with: Self.MAPPED_IPV4_PREFIX)
            network = Array(
                isIPv4 ? bytes.dropFirst(Self.MAPPED_IPV4_PREFIX.count) : bytes.prefix(Self.IPV6_NETWORK_LENGTH_IN_BYTES))
        case .unixDomainSocket, nil:
            network = []
        }
    }

    init?(text: String) {
        guard let address = try? SocketAddress(ipAddress: text, port: 0) else { return nil }
        self.init(address)
    }
}
