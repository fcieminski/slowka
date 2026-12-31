import Foundation
import SlowkaServer

struct Arguments {
    let command: String
    let values: [String]
    let host: String
    let port: Int
    let dataFolder: URL
    let dictionaries: URL

    init(_ raw: [String]) throws {
        var values: [String] = []
        var options: [String: String] = [:]
        var rest = raw.makeIterator()
        while let next = rest.next() {
            guard next.hasPrefix("--") else {
                values.append(next)
                continue
            }
            guard OPTIONS.ALL.contains(next), let value = rest.next() else { throw UsageError() }
            options[next] = value
        }
        guard let port = Int(options[OPTIONS.PORT] ?? String(SERVER_DEFAULTS.PORT)) else { throw UsageError() }
        command = values.first ?? COMMANDS.SERVE
        self.values = Array(values.dropFirst())
        self.port = port
        host = options[OPTIONS.HOST] ?? SERVER_DEFAULTS.HOST
        dataFolder = URL(filePath: options[OPTIONS.DATA] ?? SERVER_DEFAULTS.DATA_FOLDER)
        dictionaries = URL(filePath: options[OPTIONS.DICTIONARIES] ?? SERVER_DEFAULTS.DICTIONARIES)
    }
}
