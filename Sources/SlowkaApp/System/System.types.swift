struct KeyCombination: Codable, Hashable, Identifiable {
    let keyCode: UInt32
    let modifiers: UInt32
    let label: String
    var id: String { label }
}
