import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// A session or task delegate that follows only the redirects its
/// `RedirectPolicy` allows, every hop checked against the task's original
/// request.
public final class RedirectGuard: NSObject, URLSessionTaskDelegate, Sendable {
    public let policy: RedirectPolicy

    public init(policy: RedirectPolicy) {
        self.policy = policy
    }

    /// The request to follow for a redirect of `task` to `request`, or `nil`
    /// to stop at the redirect response.
    public func redirect(_ request: URLRequest, of task: URLSessionTask) -> URLRequest? {
        policy.allows(redirectTo: request.url, from: task.originalRequest?.url) ? request : nil
    }

    public func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest
    ) async -> URLRequest? {
        redirect(request, of: task)
    }
}
