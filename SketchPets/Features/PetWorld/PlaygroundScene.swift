import SpriteKit

final class PlaygroundScene: SKScene {

    private static let frameCount = 30
    private static let frameDuration: TimeInterval = 1.0 / 15.0
    private static let interactiveNames = ["carousel", "jumpRope", "sandbox"]

    var onSelectNode: ((String) -> Void)?

    // First-frame image per interactive node, used for alpha hit-testing since all
    // layers are full-canvas transparent overlays that otherwise fully overlap.
    private var hitTestImages: [String: UIImage] = [:]

    override init(size: CGSize = .zero) {
        super.init(size: size)
        scaleMode = .resizeFill
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = .black
    }
    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        guard children.isEmpty else { return }
        buildScene()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        layoutFullScreenNodes()
    }

    private func buildScene() {
        addLayer(assetFolder: "Background", frameSuffix: "", nodeName: "background", zPosition: 0)
        addLayer(assetFolder: "Sandbox", frameSuffix: " Background Removed", nodeName: "sandbox", zPosition: 1)
        addLayer(assetFolder: "Jump Rope", frameSuffix: " Background Removed", nodeName: "jumpRope", zPosition: 2)
        addLayer(assetFolder: "Carousel", frameSuffix: " Background Removed", nodeName: "carousel", zPosition: 3)
        layoutFullScreenNodes()
    }

    private func addLayer(assetFolder: String, frameSuffix: String, nodeName: String, zPosition: CGFloat) {
        var textures: [SKTexture] = []
        textures.reserveCapacity(Self.frameCount)
        for index in 0..<Self.frameCount {
            let assetName = "\(assetFolder)/frame_\(String(format: "%04d", index))\(frameSuffix)"
            if index == 0, Self.interactiveNames.contains(nodeName) {
                hitTestImages[nodeName] = UIImage(named: assetName)
            }
            textures.append(SKTexture(imageNamed: assetName))
        }

        let node = SKSpriteNode(texture: textures.first)
        node.name = nodeName
        node.zPosition = zPosition
        node.run(.repeatForever(.animate(with: textures, timePerFrame: Self.frameDuration)))
        addChild(node)
    }

    private func layoutFullScreenNodes() {
        guard size.width > 0, size.height > 0 else { return }
        for case let sprite as SKSpriteNode in children {
            guard let textureSize = sprite.texture?.size(), textureSize.width > 0, textureSize.height > 0 else { continue }
            let scale = max(size.width / textureSize.width, size.height / textureSize.height)
            sprite.size = CGSize(width: textureSize.width * scale, height: textureSize.height * scale)
            sprite.position = .zero
        }
    }

    // MARK: - Tap handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        let candidates = nodes(at: location)
            .compactMap { $0 as? SKSpriteNode }
            .filter { node in node.name.map(Self.interactiveNames.contains) ?? false }
            .sorted { $0.zPosition > $1.zPosition }

        for node in candidates {
            guard let name = node.name, isOpaque(at: location, in: node) else { continue }
            onSelectNode?(name)
            return
        }
    }

    private func isOpaque(at scenePoint: CGPoint, in node: SKSpriteNode) -> Bool {
        guard let name = node.name,
              let image = hitTestImages[name],
              let cgImage = image.cgImage,
              node.size.width > 0, node.size.height > 0
        else { return false }

        let local = convert(scenePoint, to: node)
        let u = local.x / node.size.width + 0.5
        let v = local.y / node.size.height + 0.5
        guard u >= 0, u <= 1, v >= 0, v <= 1 else { return false }

        let pixelX = Int(u * CGFloat(cgImage.width))
        let pixelY = Int((1 - v) * CGFloat(cgImage.height))
        return alpha(of: cgImage, x: pixelX, y: pixelY) > 0.1
    }

    private func alpha(of cgImage: CGImage, x: Int, y: Int) -> CGFloat {
        guard x >= 0, x < cgImage.width, y >= 0, y < cgImage.height else { return 0 }
        var pixel: UInt8 = 0
        guard let context = CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 1,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
        ) else { return 0 }
        // Shift the image so the target pixel lands on the 1x1 context's single sample.
        context.draw(cgImage, in: CGRect(
            x: -CGFloat(x), y: -CGFloat(cgImage.height - 1 - y),
            width: CGFloat(cgImage.width), height: CGFloat(cgImage.height)
        ))
        return CGFloat(pixel) / 255.0
    }
}
