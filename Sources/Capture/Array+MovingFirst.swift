extension Array {
    func movingFirst(_ matches: (Element) -> Bool) -> [Element] { filter(matches) + filter { !matches($0) } }
}
