class Checks:
    def __init__(self):
        self.results = []
        self.remarks = []

    def equal(self, what, actual, expected):
        self.results.append({"what": what, "ok": actual == expected, "actual": actual, "expected": expected})

    def none(self, what, errors):
        self.equal(what, sorted(map(str, errors)), [])

    def failed(self):
        return [result for result in self.results if not result["ok"]]
