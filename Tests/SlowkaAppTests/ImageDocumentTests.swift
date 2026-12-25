import AppKit
import ImageIO
import ImageText
import TestSupport
import Testing
import UniformTypeIdentifiers

@testable import SlowkaApp

struct ImageDocumentTests {
    private static let TURNED_RIGHT: [CFString: Any] = [kCGImagePropertyOrientation: 6]

    private let folder = TemporaryFolder()

    private func document(_ type: UTType, widths: [Int], properties: [[CFString: Any]] = []) throws -> ImageDocument {
        let file = folder.url.appending(path: "pages").appendingPathExtension(for: type)
        let destination = try #require(
            CGImageDestinationCreateWithURL(file as CFURL, type.identifier as CFString, widths.count, nil))
        for (index, width) in widths.enumerated() {
            let settings = properties.isEmpty ? [:] : properties[index]
            CGImageDestinationAddImage(destination, try image(width: width), settings as CFDictionary)
        }
        try #require(CGImageDestinationFinalize(destination))
        return try ImageDocument(file: file, reader: ImageReader(languages: ["en"]))
    }

    private func image(width: Int) throws -> CGImage {
        let context = CGContext(
            data: nil,
            width: width,
            height: width / 2,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: try #require(CGColorSpace(name: CGColorSpace.sRGB)),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        return try #require(context?.makeImage())
    }

    private func resolution(_ dpi: Int) -> [CFString: Any] {
        [kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi]
    }

    @Test func scanInOneTIFFHasAllPages() throws {
        let document = try document(.tiff, widths: [200, 300, 400])
        #expect(document.pageCount == 3)
        #expect(document.image.width == 200)
        #expect(document.origin == "pages.tiff, strona 1")
        document.turn(by: 1)
        document.turn(by: 1)
        #expect(document.image.width == 400)
        #expect(document.origin == "pages.tiff, strona 3")
        document.turn(by: 1)
        #expect(document.pageIndex == 2)
        document.turn(by: -1)
        #expect(document.image.width == 300)
    }

    @Test func rotationTagOfEveryPageIsUsed() throws {
        let document = try document(.tiff, widths: [200, 300], properties: [[:], Self.TURNED_RIGHT])
        document.turn(by: 1)
        #expect(document.image.width == 150)
        #expect(document.image.height == 300)
    }

    @Test func pagesOfDifferentQualityAreSeparate() throws {
        let document = try document(.tiff, widths: [200, 400], properties: [resolution(150), resolution(300)])
        #expect(document.pageCount == 2)
    }

    @Test func samePictureForTwoScreensIsOnePage() throws {
        let document = try document(.tiff, widths: [200, 400], properties: [resolution(72), resolution(144)])
        #expect(document.pageCount == 1)
        #expect(document.image.width == 400)
    }

    @Test func pageWithoutTextKeepsItsErrorAfterTurningThereAndBack() async throws {
        let document = try document(.tiff, widths: [200, 300])
        await document.read()
        document.turn(by: 1)
        document.turn(by: -1)
        guard case .failed = document.state else {
            Issue.record("the error is gone: \(document.state)")
            return
        }
    }

    @Test func pageLeftWhileBeingReadIsReadAgain() async throws {
        let document = try document(.tiff, widths: [200, 300])
        let reading = Task { await document.read() }
        await Task.yield()
        document.turn(by: 1)
        reading.cancel()
        await reading.value
        document.turn(by: -1)
        guard case .reading = document.state else {
            Issue.record("the page counts as finished: \(document.state)")
            return
        }
    }

    @Test(arguments: [(UTType.tiff, [200]), (.gif, [200, 200]), (.heic, [200, 300])])
    func otherImagesHaveOnePage(type: UTType, widths: [Int]) throws {
        #expect(try document(type, widths: widths).pageCount == 1)
    }

    @Test func turnedPhotoIsShownUpright() throws {
        let photo = try document(.jpeg, widths: [200], properties: [Self.TURNED_RIGHT])
        #expect(photo.image.width == 100)
        #expect(photo.origin == "pages.jpeg")
    }
}
