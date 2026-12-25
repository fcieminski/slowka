import ApplicationServices

extension AXUIElement {
    func value<T>(_ attribute: String) -> T? {
        var result: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, attribute as CFString, &result) == .success else { return nil }
        return Self.converted(result)
    }

    func value<T>(_ attribute: String, parameter: CFTypeRef) -> T? {
        var result: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(self, attribute as CFString, parameter, &result) == .success else {
            return nil
        }
        return Self.converted(result)
    }

    private static func converted<T>(_ value: CFTypeRef?) -> T? {
        guard let value else { return nil }
        if let expected = CORE_TYPES[ObjectIdentifier(T.self)], expected != CFGetTypeID(value) { return nil }
        return value as? T
    }
}
