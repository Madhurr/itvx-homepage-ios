import XCTest
@testable import CandyspaceTechTest

final class APIClientTests: XCTestCase {
    private var session: URLSession!

    override func setUp() {
        super.setUp()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        session = URLSession(configuration: config)
    }

    override func tearDown() {
        StubURLProtocol.handler = nil
        session = nil
        super.tearDown()
    }

    func test_fetch_returnsDecodedFeed_on200() async throws {
        StubURLProtocol.handler = { _ in
            let body = """
            {"record":{"page":{"id":"p","name":"P"},"sections":[
              {"id":"s","collection":{"id":"c","title":"T","imageAspectRatio":"2x3"},
               "items":[{"id":"i","type":"film","title":"Hi","imageUrl":"https://e.com/x.jpg"}]}
            ]}}
            """.data(using: .utf8)!
            let response = HTTPURLResponse(url: URL(string: "https://stub")!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, body)
        }
        let client = HTTPAPIClient(session: session, endpoint: URL(string: "https://stub/feed")!)
        let feed = try await client.fetchHomeFeed()
        XCTAssertEqual(feed.sections.first?.items.first?.title, "Hi")
    }

    func test_fetch_throwsHTTPError_onNon2xx() async {
        StubURLProtocol.handler = { _ in
            let response = HTTPURLResponse(url: URL(string: "https://stub")!, statusCode: 503, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }
        let client = HTTPAPIClient(session: session, endpoint: URL(string: "https://stub/feed")!)
        do {
            _ = try await client.fetchHomeFeed()
            XCTFail("expected throw")
        } catch let error as APIError {
            XCTAssertEqual(error, .http(status: 503))
        } catch {
            XCTFail("wrong error: \(error)")
        }
    }

    func test_fetch_throwsDecoding_onMalformedJSON() async {
        StubURLProtocol.handler = { _ in
            let response = HTTPURLResponse(url: URL(string: "https://stub")!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data("not json".utf8))
        }
        let client = HTTPAPIClient(session: session, endpoint: URL(string: "https://stub/feed")!)
        do {
            _ = try await client.fetchHomeFeed()
            XCTFail("expected throw")
        } catch let error as APIError {
            if case .decoding = error { return }
            XCTFail("expected .decoding, got \(error)")
        } catch {
            XCTFail("wrong error type: \(error)")
        }
    }

    func test_fetch_throwsTransport_onNetworkFailure() async {
        StubURLProtocol.handler = { _ in
            throw NSError(domain: NSURLErrorDomain, code: NSURLErrorNotConnectedToInternet)
        }
        let client = HTTPAPIClient(session: session, endpoint: URL(string: "https://stub/feed")!)
        do {
            _ = try await client.fetchHomeFeed()
            XCTFail("expected throw")
        } catch let error as APIError {
            if case .transport = error { return }
            XCTFail("expected .transport, got \(error)")
        } catch {
            XCTFail("wrong error type: \(error)")
        }
    }
}

final class StubURLProtocol: URLProtocol {
    static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = StubURLProtocol.handler else {
            client?.urlProtocol(self, didFailWithError: NSError(domain: "stub", code: 0))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
