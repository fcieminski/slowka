import CoreGraphics

enum FuriganaRemover {
    static func moveFurigana(from text: inout GrayMap, to furigana: inout GrayMap, lines: [TextLine]) -> Bool {
        var isFound = false
        for isVertical in [false, true] {
            let lines = measured(lines.filter { $0.isVertical == isVertical }, imageWidth: text.width)
            guard lines.contains(where: \.isJapanese) else { continue }
            if isVertical { (text, furigana) = (text.rotatedLeft(), furigana.rotatedLeft()) }
            let words = findWords(on: text, lines: lines)
            var moved: Set<Int> = []
            for word in words { move(word, from: &text, to: &furigana, moved: &moved) }
            if isVertical { (text, furigana) = (text.rotatedRight(), furigana.rotatedRight()) }
            isFound = isFound || !words.isEmpty
        }
        return isFound
    }

    private static func measured(_ lines: [TextLine], imageWidth: Int) -> [MeasuredLine] {
        let frames = lines.map { $0.horizontalFrames(imageWidth: imageWidth) }
        let steps = zip(lines, frames).map(characterSteps)
        guard let typical = steps.flatMap(\.self).median else { return [] }
        return lines.indices.map { index in
            let box = frames[index].union
            let size = min(steps[index].median ?? typical, box.height)
            let isTypical =
                size > LIMITS.MAX_FURIGANA_SIZE_IN_CHARACTER_SIZES * typical
                && typical > LIMITS.MAX_FURIGANA_SIZE_IN_CHARACTER_SIZES * size
            let kana = lines[index].characters.count(where: \.isKana)
            let kanji = lines[index].characters.count(where: \.isKanji)
            return MeasuredLine(
                box: box, characterSize: isTypical ? typical : size, isJapanese: kana + kanji > 0, isMostlyKana: kana > kanji)
        }
    }

    private static func characterSteps(_ line: TextLine, _ frames: [CGRect]) -> [CGFloat] {
        zip(frames.indices, frames.indices.dropFirst()).compactMap { index, next in
            guard line.characters[index].isUnspaced, line.characters[next].isUnspaced, frames[next].midX > frames[index].maxX
            else { return nil }
            return frames[next].midX - frames[index].midX
        }
    }

    private static func findWords(on map: GrayMap, lines: [MeasuredLine]) -> [FuriganaWord] {
        let textLines = lines.filter { line in !lines.contains { isFurigana(line, over: $0) } }
        var strips = strips(on: map, lines: textLines)
        let words = words(above: strips, lines: textLines)
        guard words.isEmpty else { return words }
        for index in strips.indices { strips[index].addFaintInk() }
        return Self.words(above: strips, lines: textLines)
    }

    private static func isFurigana(_ line: MeasuredLine, over base: MeasuredLine) -> Bool {
        let top = base.box.minY
        let commonWidth = min(line.box.maxX, base.box.maxX) - max(line.box.minX, base.box.minX)
        return line.isMostlyKana && base.isJapanese
            && line.characterSize < LIMITS.MAX_FURIGANA_SIZE_IN_CHARACTER_SIZES * base.characterSize
            && commonWidth > line.box.width / 2
            && line.box.minY < top + base.characterSize / 2 && line.box.maxY > top - base.characterSize / 2
    }

    private static func strips(on map: GrayMap, lines: [MeasuredLine]) -> [InkStrip] {
        var strips = lines.map {
            InkStrip(
                map, box: $0.box, sideMargin: $0.characterSize,
                heightAbove: $0.characterSize * LIMITS.SEARCH_HEIGHT_IN_CHARACTER_SIZES)
        }
        let japanese = strips.indices.filter { lines[$0].isJapanese }
        let sharpness = LIMITS.TRIED_SLOPES_IN_PIXELS_PER_COLUMN.map { slope in
            (slope: slope, total: japanese.reduce(0) { $0 + strips[$1].sharpness(slope: slope) })
        }
        let slope = sharpness.max { $0.total < $1.total }!.slope
        for index in strips.indices { strips[index].findTextBand(slope: slope, characterSize: lines[index].characterSize) }
        return strips
    }

    private static func words(above strips: [InkStrip], lines: [MeasuredLine]) -> [FuriganaWord] {
        var separate: [FuriganaWord] = []
        var touchingText: [FuriganaWord] = []
        for (strip, line) in zip(strips, lines) where line.isJapanese {
            let blobs = strip.blobsAboveTextBand().filter { blob in !strips.contains { isText(blob, in: $0) } }
            let isSeparate = { (blob: InkStrip.Blob) in blob.box.midY < strip.textBand.lowerBound }
            let parts = blobs.filter { !isSeparate($0) }.map(strip.partAboveTextBand)
            separate += words(from: blobs.filter(isSeparate), above: strip, characterSize: line.characterSize)
            touchingText += words(from: parts, above: strip, characterSize: line.characterSize)
        }
        return separate.isEmpty ? [] : separate + touchingText
    }

    private static func isText(_ blob: InkStrip.Blob, in strip: InkStrip) -> Bool {
        strip.box.minX < blob.box.maxX && blob.box.minX < strip.box.maxX && strip.textBand.contains(blob.box.midY)
    }

    private static func words(from blobs: [InkStrip.Blob], above strip: InkStrip, characterSize: CGFloat) -> [FuriganaWord] {
        var groups: [[InkStrip.Blob]] = []
        var end = -CGFloat.infinity
        for blob in blobs.sorted(by: { $0.box.minX < $1.box.minX }) {
            if blob.box.minX - end > LIMITS.MAX_GAP_IN_WORD_IN_CHARACTER_SIZES * characterSize { groups.append([]) }
            groups[groups.count - 1].append(blob)
            end = max(end, blob.box.maxX)
        }
        return groups.compactMap { group in
            let box = group.map(\.box).union
            guard box.height > LIMITS.MIN_FURIGANA_SIZE_IN_CHARACTER_SIZES * characterSize,
                box.height < LIMITS.MAX_FURIGANA_SIZE_IN_CHARACTER_SIZES * characterSize
            else { return nil }
            return FuriganaWord(
                pixels: group.flatMap(\.pixels), backgroundShade: strip.backgroundShade(at: box.midX),
                edge: max(1, Int((LIMITS.ERASED_EDGE_IN_CHARACTER_SIZES * characterSize).rounded())))
        }
    }

    private static func move(
        _ word: FuriganaWord, from text: inout GrayMap, to furigana: inout GrayMap, moved: inout Set<Int>
    ) {
        var pixels: Set<Int> = []
        for pixel in word.pixels {
            let column = pixel % text.width
            let row = pixel / text.width
            for nearRow in max(0, row - word.edge)...min(text.height - 1, row + word.edge) {
                for nearColumn in max(0, column - word.edge)...min(text.width - 1, column + word.edge) {
                    pixels.insert(nearRow * text.width + nearColumn)
                }
            }
        }
        for pixel in pixels.subtracting(moved) {
            furigana.pixels[pixel] = text.pixels[pixel]
            text.pixels[pixel] = word.backgroundShade
        }
        moved.formUnion(pixels)
    }
}
