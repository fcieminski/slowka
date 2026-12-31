import Foundation

extension URL {
    public init?(serverAddress text: String) {
        let address = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasScheme = address.contains("://")
        guard let typed = URLComponents(string: hasScheme ? address : HTTP.ENCRYPTED + "://" + address),
            let host = typed.host?.lowercased(), !host.isEmpty,
            let scheme = hasScheme ? typed.scheme?.lowercased() : host.usualScheme, HTTP.SCHEMES.contains(scheme)
        else { return nil }
        var server = URLComponents()
        server.scheme = scheme
        server.host = host
        server.port = typed.port
        guard let url = server.url else { return nil }
        self = url
    }
}

extension String {
    fileprivate var usualScheme: String { isHomeHost ? HTTP.UNENCRYPTED : HTTP.ENCRYPTED }

    private var isHomeHost: Bool {
        !contains(".") || hasSuffix(HTTP.HOME_NETWORK_SUFFIX) || allSatisfy { $0.isNumber || $0 == "." }
    }
}
