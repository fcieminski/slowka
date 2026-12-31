import DictionaryBuilder
import Foundation

func warn(_ text: String) { FileHandle.standardError.write(Data("\(text)\n".utf8)) }

func stop(_ text: String) -> Never {
    warn(text)
    exit(EXIT_FAILURE)
}

let folders = Array(CommandLine.arguments.dropFirst())
let resources = URL(filePath: folders.dropFirst().first ?? DEFAULTS.RESOURCES)
if AllDictionaries.areBuilt(in: resources) {
    print(TEXTS.ALREADY_BUILT)
} else {
    let sources = SourceFolder(URL(filePath: folders.first ?? DEFAULTS.SOURCES))
    if !sources.missingFiles.isEmpty { stop(TEXTS.MISSING_FILES + sources.missingFiles.joined(separator: "\n")) }
    if sources.hasPartOfMazurek { stop(TEXTS.PART_OF_MAZUREK) }
    if !sources.hasMazurek { warn(TEXTS.WITHOUT_MAZUREK) }
    do {
        let built = try await AllDictionaries.build(from: sources, to: resources)
        print("\(built.count) dictionaries, \(built.map(\.wordCount).reduce(0, +)) words")
    } catch DictionaryError.damaged {
        stop(TEXTS.DAMAGED)
    }
}
