import AppKit
import ImageIO
import ImageText
import Observation
import PDFKit
import UniformTypeIdentifiers

@Observable
final class ImageDocument {
    let name: String
    let pageCount: Int
    private(set) var pageIndex = 0
    private(set) var image: CGImage
    private(set) var state = PageState.reading

    @ObservationIgnored private let reader: ImageReader
    @ObservationIgnored private let render: (Int) -> CGImage?
    @ObservationIgnored private var finished: [Int: PageState] = [:]

    convenience init(file: URL, reader: ImageReader) throws {
        guard file.isFileURL else { throw ImageDocumentError.remote }
        let name = file.lastPathComponent
        if let pdf = PDFDocument(url: file), pdf.pageCount > 0 {
            guard !pdf.isLocked else { throw ImageDocumentError.locked(name) }
            try self.init(name: name, pageCount: pdf.pageCount, reader: reader) { pdf.page(at: $0).flatMap(Self.image(of:)) }
            return
        }
        guard let image = NSImage(contentsOf: file) else { throw ImageDocumentError.unreadable(name) }
        let pages = image.representations
        guard Self.isTIFF(file), pages.count > 1, !Self.isRetinaPair(pages) else {
            try self.init(name: name, image: image, reader: reader)
            return
        }
        try self.init(name: name, pageCount: pages.count, reader: reader) {
            pages[$0].cgImage(forProposedRect: nil, context: nil, hints: nil)
        }
    }

    convenience init(name: String, image: NSImage, reader: ImageReader) throws {
        let pixels = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
        try self.init(name: name, pageCount: 1, reader: reader) { _ in pixels }
    }

    private init(name: String, pageCount: Int, reader: ImageReader, render: @escaping (Int) -> CGImage?) throws {
        guard let first = render(0) else { throw ImageDocumentError.unreadable(name) }
        self.name = name
        self.pageCount = pageCount
        self.reader = reader
        self.render = render
        image = first
    }

    var origin: String { pageCount > 1 ? "\(name), strona \(pageIndex + 1)" : name }

    func turn(by step: Int) {
        let target = pageIndex + step
        guard (0..<pageCount).contains(target), let next = render(target) else { return }
        pageIndex = target
        image = next
        state = finished[target] ?? .reading
    }

    func read() async {
        guard finished[pageIndex] == nil else { return }
        state = .reading
        let index = pageIndex
        let result: PageState
        do {
            result = .ready(try await reader.read(image))
        } catch {
            if Task.isCancelled { return }
            result = .failed(error.localizedDescription)
        }
        finished[index] = result
        if index == pageIndex { state = result }
    }

    private static func isTIFF(_ file: URL) -> Bool {
        CGImageSourceCreateWithURL(file as CFURL, nil).flatMap(CGImageSourceGetType) as String? == UTType.tiff.identifier
    }

    private static func isRetinaPair(_ images: [NSImageRep]) -> Bool {
        images.count == 2 && images[0].size == images[1].size
            && Set(images.map { CGFloat($0.pixelsWide) / $0.size.width }) == [1, 2]
    }

    private static func image(of page: PDFPage) -> CGImage? {
        let bounds = page.bounds(for: .cropBox)
        let isSideways = page.rotation % 180 != 0
        let width = (isSideways ? bounds.height : bounds.width) * PIXELS_PER_PDF_POINT
        let height = (isSideways ? bounds.width : bounds.height) * PIXELS_PER_PDF_POINT
        guard
            let context = CGContext(
                data: nil,
                width: Int(width),
                height: Int(height),
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.setFillColor(.white)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.scaleBy(x: PIXELS_PER_PDF_POINT, y: PIXELS_PER_PDF_POINT)
        page.draw(with: .cropBox, to: context)
        return context.makeImage()
    }
}
