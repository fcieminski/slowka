import Capture
import Hummingbird
import NIOCore
import WordStore

struct ErrorTranslator: RouterMiddleware {
    func handle(
        _ request: Request, context: VisitorContext, next: (Request, VisitorContext) async throws -> Response
    ) async throws -> Response {
        do {
            return try await next(request, context)
        } catch let error as CaptureError {
            throw HTTPError(.unprocessableContent, message: MESSAGES.BY_CAPTURE_ERROR[error, default: error.localizedDescription])
        } catch WordStoreError.duplicate(let word) {
            throw HTTPError(.conflict, message: WordStoreError.duplicate(word).localizedDescription)
        } catch let error as UnknownAccountError {
            throw HTTPError(.notFound, message: error.localizedDescription)
        } catch let error as NoAccountsError {
            throw HTTPError(.conflict, message: error.localizedDescription)
        } catch is NIOTooManyBytesError {
            throw HTTPError(.contentTooLarge, message: MESSAGES.TOO_LONG)
        } catch let error as UnsentMailError {
            context.logger.error("\(error)")
            throw HTTPError(.badGateway, message: MESSAGES.CODE_NOT_SENT)
        } catch let error as any FailedBackupError {
            context.logger.error("\(error)")
            throw HTTPError(.internalServerError, message: error.localizedDescription)
        } catch let error as any HTTPResponseError {
            throw error
        } catch {
            context.logger.error("\(error)")
            throw HTTPError(.internalServerError, message: MESSAGES.FAILED)
        }
    }
}
