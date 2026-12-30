import CoreGraphics

extension CGPoint {
    func distance(to other: CGPoint) -> CGFloat { hypot(x - other.x, y - other.y) }
}

extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
    var transposed: CGRect { CGRect(x: minY, y: minX, width: height, height: width) }

    var thickness: CGFloat { min(width, height) }
    var lengthInThicknesses: CGFloat { max(width, height) / thickness }

    func flipped(inHeight total: CGFloat) -> CGRect { CGRect(x: minX, y: total - maxY, width: width, height: height) }

    func transform(to target: CGRect) -> CGAffineTransform {
        CGAffineTransform(translationX: -minX, y: -minY)
            .concatenating(CGAffineTransform(scaleX: target.width / width, y: target.height / height))
            .concatenating(CGAffineTransform(translationX: target.minX, y: target.minY))
    }

    func distance(to point: CGPoint) -> CGFloat {
        hypot(max(minX - point.x, point.x - maxX, 0), max(minY - point.y, point.y - maxY, 0))
    }
}

extension [CGRect] {
    var union: CGRect { reduce(.null) { $0.union($1) } }
}

extension [CGFloat] {
    var median: CGFloat? { isEmpty ? nil : sorted()[(count - 1) / 2] }
}
