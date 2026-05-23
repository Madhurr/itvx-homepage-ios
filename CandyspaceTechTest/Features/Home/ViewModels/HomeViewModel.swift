import Foundation

@MainActor
final class HomeViewModel {
    enum State: Equatable {
        case idle
        case loading
        case loaded([HomeSection])
        case failed(String)
    }

    private(set) var state: State = .idle {
        didSet { onStateChange?(state) }
    }
    var onStateChange: ((State) -> Void)?

    private let client: APIClient
    private var loadTask: Task<Void, Never>?

    init(client: APIClient) {
        self.client = client
    }

    func load() {
        loadTask?.cancel()
        if case .loaded = state {} else { state = .loading }
        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let feed = try await self.client.fetchHomeFeed()
                if Task.isCancelled { return }
                let renderable = feed.sections.filter { !$0.items.isEmpty }
                self.state = .loaded(renderable)
            } catch is CancellationError {
                return
            } catch let error as APIError {
                if Task.isCancelled { return }
                self.state = .failed(error.userMessage)
            } catch {
                if Task.isCancelled { return }
                self.state = .failed(APIError.transport(error.localizedDescription).userMessage)
            }
        }
    }

    func refresh() async {
        do {
            let feed = try await client.fetchHomeFeed()
            state = .loaded(feed.sections.filter { !$0.items.isEmpty })
        } catch let error as APIError {
            state = .failed(error.userMessage)
        } catch {
            state = .failed(APIError.transport(error.localizedDescription).userMessage)
        }
    }
}
