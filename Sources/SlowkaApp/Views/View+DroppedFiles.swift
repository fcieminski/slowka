import SwiftUI

extension View {
    func opensDroppedFiles(_ open: @escaping ([URL]) -> Void) -> some View {
        dropDestination(for: URL.self) { files, _ in
            open(files)
            return true
        }
    }
}
