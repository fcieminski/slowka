import Foundation
import SlowkaServer

umask(RIGHTS_CLOSED_TO_OTHERS)
do {
    let arguments = try Arguments(Array(CommandLine.arguments.dropFirst()))
    switch (arguments.command, arguments.values.count) {
    case (COMMANDS.SERVE, 0):
        let server = try ServerApplication(
            dataFolder: arguments.dataFolder, dictionaries: arguments.dictionaries,
            website: Website(environment: ProcessInfo.processInfo.environment))
        let (host, port) = (arguments.host, arguments.port)
        try await server.run(host: host, port: port) { hosts in
            for host in hosts {
                let name = HOSTS.THIS_COMPUTER.contains(host) ? HOSTS.LOCAL_NAME : host
                FileHandle.standardOutput.write(Data("\(TEXTS.STARTED) http://\(name):\(port)\n".utf8))
            }
        }
    case (COMMANDS.CODE, 1):
        let email = try Email(argument: arguments.values[0])
        print(try AccountStore(folder: arguments.dataFolder).createCodeReturningMessage(for: email), terminator: "")
    case (COMMANDS.SIGN_OUT, 1):
        let email = try Email(argument: arguments.values[0])
        print(try AccountStore(folder: arguments.dataFolder).signOutReturningMessage(email), terminator: "")
    case (COMMANDS.BACKUP, 0):
        try ServerBackup(of: arguments.dataFolder).pack(into: .standardOutput)
    default:
        throw UsageError()
    }
} catch {
    let message = (error as? any LocalizedError)?.errorDescription ?? "\(error)"
    FileHandle.standardError.write(Data("\(message)\n".utf8))
    exit(EXIT_FAILURE)
}
