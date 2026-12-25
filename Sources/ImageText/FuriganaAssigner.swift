import CoreGraphics
import WordModel

enum FuriganaAssigner {
    static func readings(from lines: [TextLine], for glyphs: [PageLayout.Glyph]) -> [ImagePage.Reading] {
        let kanji = glyphs.indices.filter { glyphs[$0].character.isKanji }
        var readings = [ImagePage.Reading](repeating: .init(), count: glyphs.count)
        for line in lines {
            for (character, frame) in zip(line.characters, line.frames) where !character.isWhitespace {
                let distances = kanji.compactMap { index in
                    distance(from: frame, to: glyphs[index].frame, isVertical: line.isVertical).map { (index, $0) }
                }
                guard let nearest = distances.min(by: { $0.1 < $1.1 })?.0 else { continue }
                readings[nearest].text.append(Script.hiragana(String(character)))
                readings[nearest].frame = readings[nearest].frame.union(frame)
            }
        }
        return readings
    }

    private static func distance(from furigana: CGRect, to kanji: CGRect?, isVertical: Bool) -> CGFloat? {
        guard let kanji else { return nil }
        let size = max(kanji.width, kanji.height)
        let above = isVertical ? furigana.midX - kanji.midX : kanji.midY - furigana.midY
        let middle = min(furigana.width, furigana.height) / 2 + (isVertical ? furigana.minY : furigana.minX)
        let start = isVertical ? kanji.minY : kanji.minX
        let end = isVertical ? kanji.maxY : kanji.maxX
        let overhang = max(start - middle, middle - end, 0)
        let isNear =
            above > 0 && above < LIMITS.MAX_CENTER_DISTANCE_IN_CHARACTER_SIZES * size
            && overhang < LIMITS.MAX_OVERHANG_IN_CHARACTER_SIZES * size
        return isNear ? overhang : nil
    }
}
