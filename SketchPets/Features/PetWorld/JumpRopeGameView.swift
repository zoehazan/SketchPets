import AVFoundation
import SpriteKit
import SwiftUI

struct JumpRopeGameView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var scene = JumpRopeScene()
    @State private var score = 0
    @State private var highScore = 0
    @State private var phase: GamePhase = .ready

    @State private var userId: UUID?
    @State private var walletBalance = 0
    @State private var beatHighScore = false
    @State private var reward: CoinRewardBreakdown?

    private static let minigameId = "jump_rope"

    var body: some View {
        ZStack {
            SpriteView(scene: scene)
                .ignoresSafeArea()

            VStack {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.6))
                        .cornerRadius(12)
                    }
                    Spacer()
                }
                .padding()

                VStack(spacing: 4) {
                    Text("Jumps: \(score)")
                        .font(.title2)
                    Text("High Score: \(highScore)")
                        .font(.subheadline)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.black.opacity(0.6))
                .cornerRadius(12)
                .frame(maxWidth: .infinity)

                Spacer()
            }
            .foregroundStyle(.white)

            switch phase {
            case .ready:
                readyOverlay
            case .countingDown(let value):
                OutlinedText(text: "\(value)", font: .system(size: 80, weight: .bold))
            case .playing:
                EmptyView()
            case .gameOver:
                gameOverOverlay
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            scene.onScoreChange = { newScore in score = newScore }
            scene.onGameOver = { finalScore in
                phase = .gameOver
                Task { await handleGameOver(finalScore: finalScore) }
            }
            scene.loadPet(spriteUrl: appState.currentPet?.spriteUrl, accessToken: appState.accessToken)
            Task { await loadPlayerData() }
        }
    }

    private func loadPlayerData() async {
        guard let session = try? await supabase.auth.session else { return }
        let id = session.user.id
        userId = id
        async let fetchedHighScore = HighScoreService.shared.fetchHighScore(userId: id, minigame: Self.minigameId)
        async let fetchedBalance = WalletService.shared.fetchBalance(userId: id)
        highScore = await fetchedHighScore
        walletBalance = await fetchedBalance
    }

    private func handleGameOver(finalScore: Int) async {
        beatHighScore = finalScore > highScore
        let breakdown = CoinReward.calculate(score: finalScore, beatHighScore: beatHighScore)
        reward = breakdown

        guard let userId else { return }

        if beatHighScore {
            highScore = finalScore
            try? await HighScoreService.shared.updateHighScore(userId: userId, minigame: Self.minigameId, newScore: finalScore)
        }
        if let newBalance = try? await WalletService.shared.addCoins(userId: userId, amount: breakdown.total) {
            walletBalance = newBalance
        }
    }

    private var readyOverlay: some View {
        VStack(spacing: 16) {
            Text("Jump Rope")
                .font(.title)
            Button("Ready?") {
                beginCountdown()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
        .background(Color.black.opacity(0.6))
        .foregroundStyle(.white)
        .cornerRadius(12)
    }

    private var gameOverOverlay: some View {
        VStack(spacing: 16) {
            Text("Game Over")
                .font(.title)
            Text("Score: \(score)")
                .font(.title3)

            if beatHighScore {
                Text("New high score! +50 bonus coins")
                    .font(.headline)
                    .foregroundStyle(.yellow)
            }

            if let reward {
                VStack(alignment: .leading, spacing: 4) {
                    if reward.tenJumpMilestones > 0 {
                        Text("\(reward.tenJumpMilestones) × 10 jumps: +\(reward.tenJumpCoins) coins")
                    }
                    if reward.twentyFiveJumpMilestones > 0 {
                        Text("\(reward.twentyFiveJumpMilestones) × 25 jump bonus: +\(reward.twentyFiveJumpCoins) coins")
                    }
                    if reward.highScoreBonusCoins > 0 {
                        Text("High score bonus: +\(reward.highScoreBonusCoins) coins")
                    }
                    Text("Total earned: +\(reward.total) coins")
                        .fontWeight(.bold)
                }
                .font(.subheadline)

                Text("Wallet balance: \(walletBalance)")
                    .font(.headline)
            }

            Button("Try Again") {
                reward = nil
                beatHighScore = false
                scene.reset()
                beginCountdown()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
        .background(Color.black.opacity(0.6))
        .foregroundStyle(.white)
        .cornerRadius(12)
    }

    private func beginCountdown() {
        Task {
            for value in [3, 2, 1] {
                phase = .countingDown(value)
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
            phase = .playing
            scene.start()
        }
    }
}

private enum GamePhase: Equatable {
    case ready
    case countingDown(Int)
    case playing
    case gameOver
}

// White text with a simulated black outline (SwiftUI's Text has no native
// stroke), built by layering offset black copies behind the white fill.
private struct OutlinedText: View {
    let text: String
    let font: Font
    var strokeWidth: CGFloat = 2

    private static let angles = stride(from: 0.0, to: 360.0, by: 45.0).map { $0 }

    var body: some View {
        ZStack {
            ForEach(Self.angles, id: \.self) { angle in
                let radians = angle * .pi / 180
                Text(text)
                    .font(font)
                    .foregroundStyle(.black)
                    .offset(x: strokeWidth * cos(radians), y: strokeWidth * sin(radians))
            }
            Text(text)
                .font(font)
                .foregroundStyle(.white)
        }
    }
}

// MARK: - Scene

private final class JumpRopeScene: SKScene {

    private static let petSize = CGSize(width: 150, height: 150)
    private static let ropeAspect: CGFloat = 640.0 / 480.0
    private static let ropeSize = CGSize(width: 260, height: 260 * ropeAspect)
    private static let groundYRatio: CGFloat = 0.16
    // The rope's own art only ever occupies the bottom ~43% of its source
    // canvas (measured across all frames), so centering the node on the
    // character actually renders the visible rope well below it. Shift the
    // node up by that same fraction to bring the drawn rope back in line.
    private static let ropeContentCenterOffsetRatio: CGFloat = 0.238
    private static let backgroundFrameCount = 30
    private static let backgroundFPS: Double = 15
    private static let baseRopeFPS: Double = 6
    private static let maxRopeFPS: Double = 26
    private static let fpsPerPoint: Double = 0.6
    private static let jumpHeight: CGFloat = 60
    private static let jumpDuration: TimeInterval = 0.4
    // The rope's drawn art actually passes closest to the character around
    // Frame4/5 of 9 (measured earlier), i.e. roughly the 40-55% mark of each
    // rotation — not at the loop boundary. The window is opened wide around
    // that point (rather than checked at a single instant) to keep the
    // timing forgiving for kids: clearing at any point in that half of the
    // rotation counts as a successful pass.
    private static let dangerWindowStartRatio: Double = 0.25
    private static let dangerWindowDurationRatio: Double = 0.5

    var onScoreChange: ((Int) -> Void)?
    var onGameOver: ((Int) -> Void)?

    private var backgroundNode: SKSpriteNode!
    private var petNode: SKSpriteNode!
    private var ropeNode: SKSpriteNode!
    private var ropeTextures: [SKTexture] = []

    private var score = 0
    private var isJumping = false
    private var isGameOver = false
    private var isPlaying = false
    private var isDangerWindowActive = false
    private var hasClearedDangerWindow = false
    private var audioPlayer: AVAudioPlayer?
    private var didBuild = false
    private var groundPosition: CGPoint = .zero

    override init(size: CGSize = .zero) {
        super.init(size: size)
        scaleMode = .resizeFill
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = .black
    }
    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        guard !didBuild else { return }
        didBuild = true
        buildScene()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        layoutBackground()
        layoutCharacter()
    }

    // MARK: - Setup

    private func buildScene() {
        addBackgroundLayer()

        let pet = SKSpriteNode(color: .clear, size: Self.petSize)
        pet.zPosition = 1
        addChild(pet)
        petNode = pet

        ropeTextures = Self.loadRopeTextures()
        let rope = SKSpriteNode(texture: ropeTextures.first)
        rope.size = Self.ropeSize
        rope.zPosition = 2
        addChild(rope)
        ropeNode = rope

        layoutCharacter()
    }

    // Called once the player dismisses the "Ready?" prompt and the countdown finishes.
    func start() {
        isPlaying = true
        updateRopeAnimation()
        scheduleNextPass()
    }

    // Pet rests low on screen; the rope's rotation axis stays centered on
    // that resting point (it doesn't track the pet up during a jump).
    private func layoutCharacter() {
        guard size.height > 0 else { return }
        groundPosition = CGPoint(x: 0, y: -size.height * Self.groundYRatio)
        let ropeVisualOffset = Self.ropeContentCenterOffsetRatio * Self.ropeSize.height
        ropeNode?.position = CGPoint(x: groundPosition.x, y: groundPosition.y + ropeVisualOffset)
        if !isJumping {
            petNode?.position = groundPosition
        }
    }

    private func addBackgroundLayer() {
        var textures: [SKTexture] = []
        textures.reserveCapacity(Self.backgroundFrameCount)
        for index in 0..<Self.backgroundFrameCount {
            textures.append(SKTexture(imageNamed: "Background/frame_\(String(format: "%04d", index))"))
        }
        let node = SKSpriteNode(texture: textures.first)
        node.zPosition = 0
        node.run(.repeatForever(.animate(with: textures, timePerFrame: 1.0 / Self.backgroundFPS)))
        addChild(node)
        backgroundNode = node
        layoutBackground()
    }

    private func layoutBackground() {
        guard let backgroundNode, let textureSize = backgroundNode.texture?.size(),
              textureSize.width > 0, textureSize.height > 0, size.width > 0, size.height > 0
        else { return }
        let scale = max(size.width / textureSize.width, size.height / textureSize.height)
        backgroundNode.size = CGSize(width: textureSize.width * scale, height: textureSize.height * scale)
        backgroundNode.position = .zero
    }

    private static func loadRopeTextures() -> [SKTexture] {
        var textures: [SKTexture] = []
        var index = 1
        while let image = UIImage(named: "Frame\(index)") {
            textures.append(SKTexture(image: image))
            index += 1
        }
        return textures
    }

    // MARK: - Pet loading (mirrors HomeScene's fetch pattern)

    func loadPet(spriteUrl: String?, accessToken: String?) {
        guard let urlString = spriteUrl,
              let url = URL(string: urlString.replacingOccurrences(of: "/object/public/", with: "/object/"))
        else { return }
        Task { [weak self] in
            guard let image = await Self.fetchImage(from: url, accessToken: accessToken) else { return }
            await MainActor.run {
                self?.petNode.texture = SKTexture(image: image)
                self?.petNode.color = .white
                self?.petNode.colorBlendFactor = 0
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

    // MARK: - Difficulty / rope timing

    private var currentRopeFPS: Double {
        min(Self.baseRopeFPS + Double(score) * Self.fpsPerPoint, Self.maxRopeFPS)
    }

    private func updateRopeAnimation() {
        guard !ropeTextures.isEmpty else { return }
        ropeNode.removeAction(forKey: "spin")
        ropeNode.run(.repeatForever(.animate(with: ropeTextures, timePerFrame: 1.0 / currentRopeFPS)), withKey: "spin")
    }

    // Each rotation opens a "danger window" around the point where the rope's
    // art actually passes closest to the character, rather than checking at a
    // single precise instant. Clearing (being airborne) at any point during
    // that window counts as a successful pass — forgiving on purpose, since
    // this is aimed at kids and exact frame-perfect timing isn't the goal.
    private func scheduleNextPass() {
        guard isPlaying, !ropeTextures.isEmpty else { return }
        let period = Double(ropeTextures.count) / currentRopeFPS
        let windowStart = period * Self.dangerWindowStartRatio
        let windowDuration = period * Self.dangerWindowDurationRatio

        let openWindow = SKAction.run { [weak self] in
            guard let self else { return }
            self.isDangerWindowActive = true
            self.hasClearedDangerWindow = self.isJumping
        }
        let resolveWindow = SKAction.run { [weak self] in self?.resolveDangerWindow() }

        run(.sequence([
            .wait(forDuration: windowStart),
            openWindow,
            .wait(forDuration: windowDuration),
            resolveWindow
        ]), withKey: "passSchedule")
    }

    private func resolveDangerWindow() {
        guard isPlaying else { return }
        isDangerWindowActive = false
        playSwingSound()
        if hasClearedDangerWindow {
            score += 1
            onScoreChange?(score)
            updateRopeAnimation()
            scheduleNextPass()
        } else {
            endGame()
        }
    }

    private func endGame() {
        isGameOver = true
        isPlaying = false
        removeAction(forKey: "passSchedule")
        ropeNode.removeAction(forKey: "spin")
        onGameOver?(score)
    }

    // Resets state and freezes the rope on its first frame; call start() afterward
    // (once the "Ready?"/countdown flow finishes) to actually resume play.
    func reset() {
        isGameOver = false
        isPlaying = false
        isJumping = false
        isDangerWindowActive = false
        hasClearedDangerWindow = false
        score = 0
        petNode.removeAllActions()
        petNode.position = groundPosition
        ropeNode.removeAction(forKey: "spin")
        ropeNode.texture = ropeTextures.first
        onScoreChange?(0)
    }

    // MARK: - Jump input (tap anywhere on screen)

    private func attemptJump() {
        guard isPlaying, !isJumping else { return }
        isJumping = true
        if isDangerWindowActive { hasClearedDangerWindow = true }
        let up = SKAction.moveBy(x: 0, y: Self.jumpHeight, duration: Self.jumpDuration / 2)
        up.timingMode = .easeOut
        let down = SKAction.moveBy(x: 0, y: -Self.jumpHeight, duration: Self.jumpDuration / 2)
        down.timingMode = .easeIn
        petNode.run(.sequence([up, down])) { [weak self] in self?.isJumping = false }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        attemptJump()
    }

    // MARK: - Sound

    private func playSwingSound() {
        if let player = audioPlayer {
            player.currentTime = 0
            player.play()
            return
        }
        guard let url = Bundle.main.url(forResource: "jump_rope", withExtension: "m4a") else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        audioPlayer = try? AVAudioPlayer(contentsOf: url)
        audioPlayer?.play()
    }
}

#Preview {
    JumpRopeGameView()
        .environmentObject(AppState())
}
