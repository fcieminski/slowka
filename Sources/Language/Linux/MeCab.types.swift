import CMeCab
import Foundation
import WordModel

struct Morpheme {
    let range: Range<String.Index>
    let reading: String?
}

extension Morpheme {
    init(_ node: mecab_node_t, endingAt end: Int, from start: String.Index, in text: String) {
        let upper = text.utf8.index(start, offsetBy: end)
        range = text.utf8.index(upper, offsetBy: -Int(node.length))..<upper
        let features = String(cString: node.feature).split(separator: MECAB_FEATURES.SEPARATOR, omittingEmptySubsequences: false)
        reading = features.count > MECAB_FEATURES.READING ? Script.hiragana(String(features[MECAB_FEATURES.READING])) : nil
    }
}

struct MeCabError: LocalizedError {
    var errorDescription: String? {
        """
        Nie udało się włączyć programu MeCab, który dzieli japoński tekst na słowa. \
        Sprawdź, czy istnieją pliki podane w ustawieniach, na które wskazuje zmienna MECABRC.
        """
    }
}
