import Foundation

extension String {
    public var folded: String {
        let small = precomposedStringWithCompatibilityMapping.lowercased().precomposedStringWithCompatibilityMapping
        let scalars = small.unicodeScalars.filter { !Self.IGNORED_SCALARS.contains($0) }
        return String(UnicodeScalarView(scalars.map { Self.APOSTROPHES.contains($0) ? "'" : $0 }))
    }
}
