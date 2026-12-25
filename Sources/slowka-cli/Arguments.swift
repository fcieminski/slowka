import CoreGraphics

struct Arguments {
    private var values: [String] = []
    private var options: [String: String] = [:]

    init(_ raw: some Sequence<String>) {
        var rest = raw.makeIterator()
        while let next = rest.next() {
            if OPTIONS.WITHOUT_VALUE.contains(next) {
                options[next] = ""
            } else if next.hasPrefix("--") {
                options[next] = rest.next()
            } else {
                values.append(next)
            }
        }
    }

    var command: String? { values.first }

    func value(_ number: Int) throws -> String {
        guard values.indices.contains(number) else { throw CommandError.usage }
        return values[number]
    }

    func option(_ name: String) -> String? { options[name] }

    func has(_ name: String) -> Bool { options[name] != nil }

    func points() throws -> [CGPoint]? {
        try option(OPTIONS.POINTS)?.split(separator: ";").map { point in
            let numbers = point.split(separator: ",", omittingEmptySubsequences: false).map { Double($0) }
            guard numbers.count == 2, let x = numbers[0], let y = numbers[1] else {
                throw CommandError.badPoint(String(point))
            }
            return CGPoint(x: x, y: y)
        }
    }
}
