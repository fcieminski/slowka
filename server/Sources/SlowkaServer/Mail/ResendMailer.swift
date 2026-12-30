import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

struct ResendMailer: Mailer {
    let key: String
    var address = ADDRESS

    func send(_ mail: Mail) async throws {
        var request = URLRequest(url: address, timeoutInterval: Self.TIMEOUT_IN_SECONDS)
        request.httpMethod = "POST"
        request.httpBody = try JSONEncoder().encode(mail)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let (data, response) = try await answer(to: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard Self.SUCCESS.contains(status) else {
            throw UnsentMailError(details: "\(status) \(String(decoding: data, as: UTF8.self))")
        }
    }

    private func answer(to request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            throw UnsentMailError(details: "\(error.code) \(error.localizedDescription)")
        }
    }
}
