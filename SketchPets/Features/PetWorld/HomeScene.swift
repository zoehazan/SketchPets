import SpriteKit

final class HomeScene: SKScene {

    // MARK: - Colors
    private let wallColor      = UIColor(red: 245/255, green: 236/255, blue: 215/255, alpha: 1) // #F5ECD7
    private let floorColor     = UIColor(red: 200/255, green: 169/255, blue: 126/255, alpha: 1) // #C8A97E
    private let baseboardColor = UIColor(red: 212/255, green: 184/255, blue: 150/255, alpha: 1) // #D4B896

    // MARK: - Layout
    private let floorRatio:      CGFloat = 0.35
    private let baseboardHeight: CGFloat = 6
    private let petSize = CGSize(width: 150, height: 150)

    private var seamY: CGFloat { -size.height / 2 + size.height * floorRatio }

    // MARK: - State
    private var pet: GeneratedPet?
    private var petNode: SKSpriteNode?
    private var accessToken: String?

    // MARK: - Init
    override init(size: CGSize = .zero) {
        super.init(size: size)
        scaleMode = .resizeFill
        anchorPoint = CGPoint(x: 0.5, y: 0.5) // center origin — matches coordinate math below
        backgroundColor = wallColor
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle
    // Size is set by SKViewHost.layoutSubviews before this is called.
    override func didMove(to view: SKView) {
        rebuildScene()
    }

    // MARK: - Public
    func updatePet(_ newPet: GeneratedPet?, accessToken: String?) {
        guard newPet?.spriteUrl != pet?.spriteUrl else { return }
        pet = newPet
        self.accessToken = accessToken
        guard size.width > 0 else { return }
        petNode?.removeFromParent()
        petNode = nil
        addPetNode()
    }

    // MARK: - Private
    private func rebuildScene() {
        removeAllChildren()
        petNode = nil
        addRoomNodes()
        addPetNode()
    }

    private func addRoomNodes() {
        let w = size.width
        let h = size.height

        // Wall — top 65%
        let wall = SKSpriteNode(color: wallColor,
                                size: CGSize(width: w, height: h * (1 - floorRatio)))
        wall.anchorPoint = CGPoint(x: 0.5, y: 1)
        wall.position    = CGPoint(x: 0, y: h / 2)
        wall.zPosition   = 0
        wall.name        = "wall"
        addChild(wall)

        // Floor — bottom 35%
        let floor = SKSpriteNode(color: floorColor,
                                 size: CGSize(width: w, height: h * floorRatio))
        floor.anchorPoint = CGPoint(x: 0.5, y: 0)
        floor.position    = CGPoint(x: 0, y: -h / 2)
        floor.zPosition   = 0
        floor.name        = "floor"
        addChild(floor)

        // Baseboard — thin strip sitting on the seam
        let baseboard = SKSpriteNode(color: baseboardColor,
                                     size: CGSize(width: w, height: baseboardHeight))
        baseboard.position  = CGPoint(x: 0, y: seamY)
        baseboard.zPosition = 1
        baseboard.name      = "baseboard"
        addChild(baseboard)
    }

    private func addPetNode() {
        guard let urlString = pet?.spriteUrl,
              let url = URL(string: urlString.replacingOccurrences(of: "/object/public/", with: "/object/"))
        else { return }

        let node = SKSpriteNode(color: .clear, size: petSize)
        node.anchorPoint = CGPoint(x: 0.5, y: 0)
        node.position    = CGPoint(x: 0, y: seamY - size.height * floorRatio * 0.4)
        node.zPosition   = 2
        node.name        = "pet"
        node.alpha       = 0
        addChild(node)
        petNode = node

        let token = accessToken
        Task { [weak node] in
            guard let image = await Self.fetchImage(from: url, accessToken: token) else { return }
            let texture = SKTexture(image: image)
            await MainActor.run {
                node?.texture = texture
                node?.color = .white
                node?.colorBlendFactor = 0
                node?.run(SKAction.fadeIn(withDuration: 0.3))
            }
        }
    }

    private static func fetchImage(from url: URL, accessToken: String?) async -> UIImage? {
        var request = URLRequest(url: url)
        if let token = accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue(supabaseAnonKey, forHTTPHeaderField: "apikey")
        }
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let image = UIImage(data: data) else { return nil }
        return image
    }
}
