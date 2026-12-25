import Foundation

public enum TestCases {
    public static func load<Case: Decodable>(_ name: String, from bundle: Bundle) -> [Case] {
        let url = bundle.url(forResource: name, withExtension: "json", subdirectory: "data")!
        return try! JSONDecoder().decode([Case].self, from: Data(contentsOf: url))
    }
}
