import Foundation
import Testing

@testable import slowka_server

@Suite struct ArgumentsTests {
    @Test func serverStartsWithoutArguments() throws {
        let arguments = try Arguments([])
        #expect(arguments.command == COMMANDS.SERVE && arguments.values.isEmpty)
        #expect(arguments.host == "127.0.0.1" && arguments.port == 4280)
    }

    @Test func optionsCanStandAnywhere() throws {
        let arguments = try Arguments(["--data", "/tmp/data", "code", "ala@example.com", "--port", "4300"])
        #expect(arguments.command == COMMANDS.CODE && arguments.values == ["ala@example.com"])
        #expect(arguments.dataFolder.path == "/tmp/data" && arguments.port == 4300)
    }

    @Test(arguments: [["--dat", "/tmp"], ["--data"], ["--port", "abc"]]) func mistakeIsNotIgnored(_ typed: [String]) {
        #expect(throws: UsageError.self) { try Arguments(typed) }
    }
}
