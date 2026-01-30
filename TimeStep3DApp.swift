import SwiftUI
import RealityKit

// MARK: - Game State
enum GameState {
    case playing, won, lost
}

// MARK: - Game Model
struct GameModel {
    var playerPos = SIMD3<Float>(0, 0, 0)
    var enemyPos = SIMD3<Float>(2, 0, -4)
    var enemyAlive = true
    var state: GameState = .playing

    mutating func movePlayer(_ dir: SIMD3<Float>) {
        guard state == .playing else { return }
        playerPos += dir
        moveEnemy()   // ⏱ TIME MOVES ONLY HERE
        checkState()
    }

    mutating func moveEnemy() {
        guard enemyAlive else { return }
        let d = normalize(playerPos - enemyPos)
        enemyPos += d * 0.4
    }

    mutating func shoot() {
        if distance(playerPos, enemyPos) < 1.5 {
            enemyAlive = false
            state = .won
        }
    }

    mutating func checkState() {
        if distance(playerPos, enemyPos) < 0.5 {
            state = .lost
        }
    }
}

// MARK: - ARView Wrapper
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
        let cameraAnchor = AnchorEntity(world: [0, 3, 6])
        camera.look(at: .zero, from: cameraAnchor.position, relativeTo: nil)
        cameraAnchor.addChild(camera)
        arView.scene.addAnchor(cameraAnchor)

        // Light
        let light = DirectionalLight()
        light.light.intensity = 25_000
        let lightAnchor = AnchorEntity(world: [5, 10, 5])
        lightAnchor.addChild(light)
        arView.scene.addAnchor(lightAnchor)

        // Ground
        let ground = ModelEntity(
            mesh: .generatePlane(width: 20, depth: 20),
            materials: [SimpleMaterial(color: .brown, roughness: 1, isMetallic: false)]
        )
        let groundAnchor = AnchorEntity(world: .zero)
        groundAnchor.addChild(ground)
        arView.scene.addAnchor(groundAnchor)

        // Props (western rocks / crates)
        for i in -2...2 {
            let prop = ModelEntity(
                mesh: .generateBox(size: 0.6),
                materials: [SimpleMaterial(color: .gray, isMetallic: false)]
            )
            prop.position = SIMD3<Float>(Float(i) * 2, 0.3, -6)
            let propAnchor = AnchorEntity(world: .zero)
            propAnchor.addChild(prop)
            arView.scene.addAnchor(propAnchor)
        }
    }
}

// MARK: - Main View
struct ContentView: View {

    @State private var game = GameModel()
    @State private var arView = ARView(frame: .zero)

    @State private var playerEntity = ModelEntity()
    @State private var enemyEntity = ModelEntity()
    @State private var cameraAnchor = AnchorEntity()

    var body: some View {
        ZStack {
            ARViewContainer(arView: arView)
                .ignoresSafeArea()

            if game.state == .playing {
                controls
            } else {
                endUI
            }
        }
        .onAppear {
            spawnEntities()
        }
    }

    // MARK: - Spawn / Update
    func spawnEntities() {
        arView.scene.anchors.removeAll()

        let anchor = AnchorEntity(world: .zero)

        // Player (replace with .usdz easily)
        playerEntity = ModelEntity(
            mesh: .generateBox(size: 0.5),
            materials: [SimpleMaterial(color: .blue, isMetallic: false)]
        )
        playerEntity.position = game.playerPos

        // Enemy
        enemyEntity = ModelEntity(
            mesh: .generateBox(size: 0.5),
            materials: [SimpleMaterial(color: .red, isMetallic: false)]
        )
        enemyEntity.position = game.enemyPos

        anchor.addChild(playerEntity)
        if game.enemyAlive {
            anchor.addChild(enemyEntity)
        }

        arView.scene.addAnchor(anchor)

        updateCamera()
    }

    // MARK: - Camera Follow
    func updateCamera() {
        let offset = SIMD3<Float>(0, 3, 6)
        let cam = PerspectiveCamera()
        cameraAnchor = AnchorEntity(world: playerEntity.position + offset)
        cam.look(at: playerEntity.position, from: cameraAnchor.position, relativeTo: nil)
        cameraAnchor.addChild(cam)
        arView.scene.addAnchor(cameraAnchor)
    }

    // MARK: - Controls
    var controls: some View {
        VStack {
            Spacer()
            VStack(spacing: 12) {
                Button("⬆️") { move(0, 0, -0.5) }
                HStack {
                    Button("⬅️") { move(-0.5, 0, 0) }
                    Button("➡️") { move(0.5, 0, 0) }
                }
                Button("⬇️") { move(0, 0, 0.5) }
                Button("🔫 Shoot") { shoot() }
            }
            .font(.largeTitle)
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(20)
            .padding()
        }
    }

    // MARK: - End UI
    var endUI: some View {
        VStack(spacing: 20) {
            Text(game.state == .won ? "YOU WIN 🤠" : "YOU LOST ☠️")
                .font(.largeTitle)
            Button("Restart") {
                game = GameModel()
                spawnEntities()
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }

    // MARK: - Actions
    func move(_ x: Float, _ y: Float, _ z: Float) {
        game.movePlayer(SIMD3<Float>(x, y, z))
        spawnEntities()
    }

    func shoot() {
        game.shoot()
        spawnEntities()
    }
}
