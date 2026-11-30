import UIKit
import SpriteKit
import COR

@MainActor var game = UserDefaults.standard.loadGame()
@MainActor var settings: Settings = UserDefaults.standard.settings {
	didSet { UserDefaults.standard.settings = settings }
}
@MainActor let sounds = Sounds()
@MainActor let controller = ViewController()
@MainActor let view = View()

@MainActor
func saveGame() {
	UserDefaults.standard.save(game)
}

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {

	func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {

		let cfg = UISceneConfiguration(name: "Main", sessionRole: connectingSceneSession.role)
		cfg.sceneClass = UIWindowScene.self
		cfg.delegateClass = SceneDelegate.self

		return cfg
	}

	override func buildMenu(with builder: UIMenuBuilder) {
		super.buildMenu(with: builder)
		guard builder.system == .main else { return }
		builder.remove(menu: .file)
		builder.remove(menu: .view)
		builder.remove(menu: .format)
		builder.remove(menu: .edit)
		builder.remove(menu: .window)
		builder.remove(menu: .help)
	}
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
	var window: UIWindow?

	func scene(
		_ scene: UIScene,
		willConnectTo session: UISceneSession,
		options connectionOptions: UIScene.ConnectionOptions
	) {
		guard let scene = scene as? UIWindowScene else { return }

		let win = UIWindow(windowScene: scene)
		win.rootViewController = controller
		win.makeKeyAndVisible()
		window = win

		view.present(TACScene())
		_ = sounds
	}
}
