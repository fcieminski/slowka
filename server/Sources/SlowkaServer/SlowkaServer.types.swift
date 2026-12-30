import Foundation

struct UnknownHostError: LocalizedError {
    let host: String

    var errorDescription: String? {
        "Ten komputer nie ma adresu „\(host)”. Sprawdź, czy jest połączony z siecią Wi-Fi."
    }
}

struct PortTakenError: LocalizedError {
    let port: Int

    var errorDescription: String? {
        "Port \(port) jest zajęty. Serwer już działa albo używa go inny program. Inny numer podasz opcją --port."
    }
}
