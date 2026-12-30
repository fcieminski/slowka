import Foundation

extension URL {
    public init?(serverAddress text: String) {
        let address = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let full = address.contains("://") ? address : HTTP.DEFAULT_SCHEME + address
        guard let typed = URLComponents(string: full), let scheme = typed.scheme?.lowercased(), HTTP.SCHEMES.contains(scheme),
            let host = typed.host?.lowercased(), !host.isEmpty
        else { return nil }
        var server = URLComponents()
        server.scheme = scheme
        server.host = host
        server.port = typed.port
        guard let url = server.url else { return nil }
        self = url
    }
}
