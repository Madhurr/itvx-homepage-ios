import Foundation

protocol APIClient {
    func fetchHomeFeed() async throws -> HomeFeed
}

final class HTTPAPIClient: APIClient {
    static let homeFeedURL = URL(string: "https://api.jsonbin.io/v3/b/69df608e36566621a8b675e1")!

    private let session: URLSession
    private let decoder: JSONDecoder
    private let endpoint: URL

    init(session: URLSession = .shared,
         endpoint: URL = HTTPAPIClient.homeFeedURL,
         decoder: JSONDecoder = JSONDecoder()) {
        self.session = session
        self.endpoint = endpoint
        self.decoder = decoder
    }

    func fetchHomeFeed() async throws -> HomeFeed {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.transport(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw APIError.http(status: http.statusCode)
        }
        do {
            return try decoder.decode(HomeFeed.self, from: data)
        } catch {
            throw APIError.decoding(String(describing: error))
        }
    }
}
