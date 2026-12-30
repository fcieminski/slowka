import Foundation
import Sync
import Testing

struct ServerAddressTests {
    @Test(arguments: [
        ("localhost:4280", "http://localhost:4280"), (" http://localhost:4280/ ", "http://localhost:4280"),
        ("HTTPS://Slowka.example.com/#/word", "https://slowka.example.com"), ("192.168.1.20:4280", "http://192.168.1.20:4280"),
        ("http://ala:kot@localhost:4280", "http://localhost:4280"), ("http://[::1]:4280", "http://[::1]:4280"),
    ]) func typedAddressIsCleaned(_ typed: String, _ expected: String) {
        #expect(URL(serverAddress: typed)?.absoluteString == expected)
    }

    @Test(arguments: ["", " ", "http://", "ftp://localhost", "file:///etc/hosts", "dwa słowa"])
    func wrongAddressIsRejected(_ typed: String) { #expect(URL(serverAddress: typed) == nil) }
}
