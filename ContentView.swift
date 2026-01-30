import SwiftUI
import RealityKit

// MARK: - Game Logic
struct GameModel {
    var playerPos = SIMD3<Float>(0, 0, 0)
    var enemyPos = SIMD3<Float>(2, 0, -2)

    mutating func movePlayer(_ dir: SIMD3<Float>) {
        playerPos += dir
        moveEnemy() // ⏱ Time moves ONLY when player moves
    }

    mutating func moveEnemy() {
        let direction = normalize(playerPos - enemyPos)
        enemyPos += direction * 0.25
    }
}

// MARK: - ARView Wrapper (REQUIRED)
struct ARViewContainer: UIViewRepresentable {

    let arView = ARView(frame: .zero)

    func makeUIView(context: Context) -> ARView {
        setupScene()
        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {}

    // MARK: - Scene Setup
    func setupScene() {
        arView.environment.background = .color(.black)

        // Camera
        let camera = PerspectiveCamera()
        let cameraAnchor = AnchorEntity(world: [0, 5, 8])
        camera.look(at: .zero, from: cameraAnchor.position, relativeTo: nil)
        cameraAnchor.addChild(camera)
        arView.scene.addAnchor(cameraAnchor)

        // Light
        let light = DirectionalLight()
        light.light.intensity = 20_000
        let lightAnchor = AnchorEntity(world: [5, 10, 5])
        lightAnchor.addChild(light)
        arView.scene.addAnchor(lightAnchor)

        // Ground
        let ground = ModelEntity(
            mesh: .generatePlane(width: 10, depth: 10),
            materials: [SimpleMaterial(color: .brown, roughness: 1, isMetallic: false)]
        )
        let groundAnchor = AnchorEntity(world: .zero)
        groundAnchor.addChild(ground)
        arView.scene.addAnchor(groundAnchor)
    }
}

// MARK: - Main View
struct ContentView: View {

    @State private var game = GameModel()
    let arView = ARView(frame: .zero)

    var body: some View {
        ZStack {
            ARViewContainer()
                .ignoresSafeArea()

            controls
        }
        .onAppear {
            spawnEntities()
        }
    }

    // MARK: - Entities
    func spawnEntities() {
        arView.scene.anchors.removeAll()

        let anchor = AnchorEntity(world: .zero)

        // Player
        let player = ModelEntity(
            mesh: .generateBox(size: 0.4),
            materials: [SimpleMaterial(color: .blue, isMetallic: false)]
        )
        player.name = "player"
        player.position = game.playerPos

        // Enemy
        let enemy = ModelEntity(
            mesh: .generateBox(size: 0.4),
            materials: [SimpleMaterial(color: .red, isMetallic: false)]
        )
        enemy.name = "enemy"
        enemy.position = game.enemyPos

        anchor.addChild(player)
        anchor.addChild(enemy)
        arView.scene.addAnchor(anchor)
    }

    // MARK: - Controls
    var controls: some View {
        VStack {
            Spacer()
            VStack(spacing: 12) {
                Button("⬆️") { move(0, 0, -0.4) }
                HStack {
                    Button("⬅️") { move(-0.4, 0, 0) }
                    Button("➡️") { move(0.4, 0, 0) }
                }
                Button("⬇️") { move(0, 0, 0.4) }
            }
            .font(.largeTitle)
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(20)
            .padding(.bottom)
        }
    }

    func move(_ x: Float, _ y: Float, _ z: Float) {
        game.movePlayer(SIMD3<Float>(x, y, z))
        spawnEntities()
    }
}
