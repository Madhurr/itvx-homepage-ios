import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        let viewModel = HomeViewModel(client: HTTPAPIClient())
        let root = HomeViewController(viewModel: viewModel)
        window.rootViewController = root
        window.makeKeyAndVisible()
        self.window = window
    }
}
