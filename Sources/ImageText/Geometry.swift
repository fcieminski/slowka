import CoreGraphics

extension CGPoint {
    func distance(to other: CGPoint) -> CGFloat { hypot(x - other.x, y - other.y) }
}

extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
    var transposed: CGRect { CGRect(x: minY, y: minX, width: height, height: width) }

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
