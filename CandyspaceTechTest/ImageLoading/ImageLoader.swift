import UIKit

protocol ImageLoading: AnyObject {
    func image(for url: URL) async throws -> UIImage
    func cachedImage(for url: URL) -> UIImage?
}

final class ImageLoader: ImageLoading {
    static let shared = ImageLoader()

    private let cache: NSCache<NSURL, UIImage>
    private let session: URLSession
    private let inFlight = InFlightStore()

    init(session: URLSession = .shared, memoryLimitBytes: Int = 64 * 1024 * 1024) {
        self.session = session
        self.cache = NSCache<NSURL, UIImage>()
        self.cache.totalCostLimit = memoryLimitBytes
    }

    func cachedImage(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    func image(for url: URL) async throws -> UIImage {
        if let cached = cachedImage(for: url) { return cached }

        if let existing = await inFlight.task(for: url) {
            return try await existing.value
        }

        let task = Task<UIImage, Error> { [session, cache] in
            let (data, response) = try await session.data(from: url)
            if let http = response as? HTTPURLResponse,
               !(200..<300).contains(http.statusCode) {
                throw APIError.http(status: http.statusCode)
            }
            guard let image = UIImage(data: data) else {
                throw APIError.decoding("image")
            }
            cache.setObject(image, forKey: url as NSURL, cost: data.count)
            return image
        }
        await inFlight.set(task, for: url)
        defer { Task { await inFlight.remove(for: url) } }
        return try await task.value
    }
}

private actor InFlightStore {
    private var tasks: [URL: Task<UIImage, Error>] = [:]

    func task(for url: URL) -> Task<UIImage, Error>? { tasks[url] }
    func set(_ task: Task<UIImage, Error>, for url: URL) { tasks[url] = task }
    func remove(for url: URL) { tasks[url] = nil }
}
