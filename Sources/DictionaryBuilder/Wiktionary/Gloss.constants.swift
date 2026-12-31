import Foundation

extension Gloss {
    static let CLEANINGS: [(pattern: TextPattern, replacement: String)] = [
        (TextPattern(#"\^\(\[[^\]]*\]\)|\[\d+\]|\s*\(\d+\.\d+[-,.\d]*\)"#), ""),
        (TextPattern(#"\((?:zob\.|zobacz) [^()]*\)"#), ""),
        (TextPattern(#"(?<=\S)[\s,;.:–-]*\b[Zz]ob\. .*$"#), ""),
        (TextPattern(#"\s+"#), " "),
        (TextPattern(#"\s+(?=[,;])"#), ""),
        (TextPattern(#"(?<=[,;])(?:\s*[,;])+"#), ""),
        (TextPattern(#"[,;\s]+\)"#), ")"),
        (TextPattern(#"\([,;\s]+"#), "("),
        (TextPattern(#"\s*\(\)"#), ""),
    ]
    static let CHARACTERS_AROUND = CharacterSet(charactersIn: " ,;:")
    static let LEFTOVER_SLASH = "/ "
}
