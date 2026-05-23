import XCTest
@testable import CandyspaceTechTest

@MainActor
final class HomeViewModelTests: XCTestCase {

    func test_load_transitionsFromLoadingToLoaded_onSuccess() async {
        let client = StubAPIClient(result: .success(makeFeed()))
        let vm = HomeViewModel(client: client)

        let exp = expectation(description: "loaded")
        var observed: [HomeViewModel.State] = []
        vm.onStateChange = { state in
            observed.append(state)
            if case .loaded = state { exp.fulfill() }
        }
        vm.load()
        await fulfillment(of: [exp], timeout: 1.0)

        guard case .loaded(let sections) = vm.state else {
            return XCTFail("expected .loaded, got \(vm.state)")
        }
        XCTAssertEqual(sections.count, 1)
        XCTAssertEqual(observed.first, .loading)
    }

    func test_load_transitionsToFailed_onError() async {
        let client = StubAPIClient(result: .failure(APIError.http(status: 500)))
        let vm = HomeViewModel(client: client)

        let exp = expectation(description: "failed")
        vm.onStateChange = { state in
            if case .failed = state { exp.fulfill() }
        }
        vm.load()
        await fulfillment(of: [exp], timeout: 1.0)

        guard case .failed(let message) = vm.state else {
            return XCTFail("expected .failed, got \(vm.state)")
        }
        XCTAssertEqual(message, APIError.http(status: 500).userMessage)
    }

    func test_loadedState_skipsSectionsWithNoItems() async {
        let empty = HomeSection(id: "empty", name: "Empty", type: "rail", collection: nil, items: [])
        let populated = HomeSection(
            id: "pop", name: "Pop", type: "rail", collection: nil,
            items: [ContentItem(id: "i", kind: .brand, title: "Hi")]
        )
        let client = StubAPIClient(result: .success(HomeFeed(page: PageInfo(id: "p", name: "P"), sections: [empty, populated])))
        let vm = HomeViewModel(client: client)

        let exp = expectation(description: "loaded")
        vm.onStateChange = { if case .loaded = $0 { exp.fulfill() } }
        vm.load()
        await fulfillment(of: [exp], timeout: 1.0)

        guard case .loaded(let sections) = vm.state else {
            return XCTFail("expected loaded")
        }
        XCTAssertEqual(sections.map(\.id), ["pop"])
    }

    private func makeFeed() -> HomeFeed {
        let item = ContentItem(id: "i", kind: .brand, title: "Title")
        let section = HomeSection(id: "s", name: "Section", type: "rail", collection: nil, items: [item])
        return HomeFeed(page: PageInfo(id: "p", name: "P"), sections: [section])
    }
}

private final class StubAPIClient: APIClient {
    let result: Result<HomeFeed, Error>
    init(result: Result<HomeFeed, Error>) { self.result = result }

    func fetchHomeFeed() async throws -> HomeFeed {
        try await Task.sleep(nanoseconds: 5_000_000)
        switch result {
        case .success(let feed): return feed
        case .failure(let error): throw error
        }
    }
}
