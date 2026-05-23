import Foundation

enum APIError: Error, Equatable {
    case invalidResponse
    case http(status: Int)
    case decoding(String)
    case transport(String)

    var userMessage: String {
        switch self {
        case .invalidResponse:
            return "We couldn't read the response from the server."
        case .http(let status):
            return "The server returned an error (\(status)). Please try again."
        case .decoding:
            return "We received an unexpected response from the server."
        case .transport:
            return "Couldn't reach the server. Check your connection and try again."
        }
    }
}
