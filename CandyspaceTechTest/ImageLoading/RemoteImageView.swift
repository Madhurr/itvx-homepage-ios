import UIKit

final class RemoteImageView: UIImageView {
    private var currentURL: URL?
    private var loadTask: Task<Void, Never>?
    private let loader: ImageLoading

    init(loader: ImageLoading = ImageLoader.shared) {
        self.loader = loader
        super.init(frame: .zero)
        clipsToBounds = true
        contentMode = .scaleAspectFill
        backgroundColor = .placeholder
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    func setImage(url: URL?) {
        cancel()
        currentURL = url
        guard let url else {
            image = nil
            return
        }
        if let cached = loader.cachedImage(for: url) {
            image = cached
            return
        }
        image = nil
        loadTask = Task { [weak self] in
            guard let self else { return }
            let loaded = try? await self.loader.image(for: url)
            await MainActor.run {
                guard self.currentURL == url else { return }
                if let loaded {
                    UIView.transition(with: self, duration: 0.15, options: .transitionCrossDissolve) {
                        self.image = loaded
                    }
                }
            }
        }
    }

    func cancel() {
        loadTask?.cancel()
        loadTask = nil
        currentURL = nil
    }
}

private extension UIColor {
    static let placeholder = UIColor(white: 1.0, alpha: 0.08)
}
