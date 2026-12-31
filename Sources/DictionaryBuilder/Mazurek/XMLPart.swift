import Foundation

#if canImport(FoundationXML)
    import FoundationXML
#endif

final class XMLPart {
    let name: String
    let attributes: [String: String]
    private(set) var text = ""
    private(set) var parts: [XMLPart] = []

    init(name: String, attributes: [String: String] = [:]) {
        self.name = name
        self.attributes = attributes
    }

    func append(_ text: String) { self.text += text }
    func append(_ part: XMLPart) { parts.append(part) }

    func parts(_ name: String) -> [XMLPart] { parts.filter { $0.name == name } }
    func texts(_ name: String) -> [String] { parts(name).map(\.text) }
    func allParts(_ name: String) -> [XMLPart] { parts(name) + parts.flatMap { $0.allParts(name) } }
}

final class XMLPartReader<Value>: NSObject, XMLParserDelegate {
    private let name: String
    private let transform: (XMLPart) -> Value?
    private var opened: [XMLPart] = []
    private var values: [Value] = []

    private init(_ name: String, _ transform: @escaping (XMLPart) -> Value?) {
        self.name = name
        self.transform = transform
    }

    static func read(_ file: URL, _ name: String, _ transform: @escaping (XMLPart) -> Value?) throws -> [Value] {
        let reader = XMLPartReader(name, transform)
        let parser = XMLParser(data: try Data(contentsOf: file))
        parser.delegate = reader
        guard parser.parse(), reader.opened.isEmpty else { throw DictionaryError.damaged }
        return reader.values
    }

    func parser(
        _ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
        attributes: [String: String]
    ) {
        guard name == self.name || !opened.isEmpty else { return }
        let part = XMLPart(name: name, attributes: attributes)
        opened.last?.append(part)
        opened.append(part)
    }

    func parser(_ parser: XMLParser, foundCharacters text: String) { opened.last?.append(text) }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        guard let part = opened.popLast(), opened.isEmpty else { return }
        transform(part).map { values.append($0) }
    }
}
