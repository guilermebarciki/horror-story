//
//  HorrorScene.swift
//  Contato
//
//  Cena de terror montada em código. Substitui o antigo HorrorSceneTest.rcproject
//  (Reality Composer), que o Xcode 26 não compila mais. Reproduz os fantasmas
//  g1…g9, seus movimentos, órbitas, gatilhos de proximidade e sons espaciais.
//

import ARKit
import Combine
import RealityKit
import UIKit

final class HorrorScene {
    // MARK: - Dados da cena

    private struct GhostSpec {
        let name: String
        let position: SIMD3<Float>
        let yawDegrees: Float
    }

    private static let ghostSpecs: [GhostSpec] = [
        GhostSpec(name: "g1", position: [-1.1377, 0.0036, 1.9719], yawDegrees: 177.38),
        GhostSpec(name: "g2", position: [-2.6613, 0.0036, -1.9201], yawDegrees: 67.47),
        GhostSpec(name: "g3", position: [4.5900, 0.0036, -2.1230], yawDegrees: -49.23),
        GhostSpec(name: "g4", position: [-1.3022, 0.0036, -4.8189], yawDegrees: 20.58),
        GhostSpec(name: "g5", position: [-4.8521, 0.0036, 1.9353], yawDegrees: -45.65),
        GhostSpec(name: "g6", position: [-3.6328, 0.0036, -7.5597], yawDegrees: 11.52),
        GhostSpec(name: "g7", position: [2.8100, 0.0036, -4.5963], yawDegrees: -45.45),
        GhostSpec(name: "g8", position: [-1.1850, 0.0036, -11.1458], yawDegrees: 6.60),
        GhostSpec(name: "g9", position: [3.7059, 0.0036, -11.7498], yawDegrees: -26.19),
    ]

    private struct Move {
        let target: String
        let destination: SIMD3<Float>
        let duration: Float
    }

    private struct Orbit {
        let target: String
        let pivot: String
        let rotations: Float
        let duration: Float
        let clockwise: Bool
        let orientToPath: Bool
    }

    // Ordem importa: um pivô precisa ser atualizado antes de quem orbita em torno dele.
    private static let moves: [Move] = [
        Move(target: "g1", destination: [4.7857, 0.0307, -14.1637], duration: 26.444),
        Move(target: "g8", destination: [1.7033, 0.0036, 3.2421], duration: 29.605),
    ]

    private static let orbits: [Orbit] = [
        Orbit(target: "g5", pivot: "g1", rotations: 2, duration: 300, clockwise: true, orientToPath: false),
        Orbit(target: "g2", pivot: "g1", rotations: 1, duration: 159.799, clockwise: true, orientToPath: false),
        Orbit(target: "g4", pivot: "g5", rotations: 2, duration: 263.942, clockwise: true, orientToPath: false),
        Orbit(target: "g3", pivot: "g4", rotations: 3, duration: 300, clockwise: true, orientToPath: false),
        Orbit(target: "g6", pivot: "g8", rotations: 2, duration: 250.714, clockwise: false, orientToPath: true),
    ]

    /// Sons tocados assim que a cena começa: (fantasma, arquivo, volume 0…1).
    private static let startSounds: [(String, String, Float)] = [
        ("g1", "respiracao.mp3", 1),
        ("g2", "Espirito artomentado 2_1.wav", 1),
        ("g3", "semi consciente 1_1-MP3.mp3", 1),
        ("g4", "Espirito artomentado 4_1-MP3.mp3", 0.5),
        ("g6", "Espirito artomentado 7_1-MP3.mp3", 1),
    ]

    /// Segundos após o início em que cada fantasma aparece (e começa a se mover/falar).
    /// Um pivô de órbita sempre aparece antes de quem orbita em torno dele.
    private static let spawnTimes: [String: Float] = [
        "g1": 0, "g2": 12, "g5": 25, "g4": 40, "g3": 55,
        "g8": 70, "g6": 85, "g7": 100, "g9": 125,
    ]
    /// Duração do "fade" (crescimento) de um fantasma recém-instanciado.
    private static let spawnFadeDuration: Float = 2.5

    private static let ghostModelName = "Ghost_3d-inktober2019"

    // MARK: - Estado

    enum LoadState {
        case loading
        case ready(Entity)
        case failed
    }

    let anchor: AnchorEntity
    private(set) var ghosts: [Entity] = []
    private weak var arView: ARView?
    private var loadState: LoadState = .loading
    private var loadCancellable: AnyCancellable?
    private var updateSubscription: Cancellable?
    private var startRequested = false
    private var isRunning = false
    private var elapsed: Float = 0
    private var insideProximity = Set<String>()
    private var audioCache: [String: AudioFileResource] = [:]
    private var ghostByName: [String: Entity] = [:]
    private var initialPositions: [String: SIMD3<Float>] = [:]
    private var initialOrientations: [String: simd_quatf] = [:]
    private var sequenceID = 0
    private var spawned = Set<String>()

    /// Chamado (na thread principal) quando o modelo dos fantasmas não pôde ser carregado.
    var onLoadFailure: (() -> Void)?
    /// Chamado quando a cena foi adicionada ao ARView e está em execução.
    var onStarted: (() -> Void)?

    init(arView: ARView) {
        self.arView = arView
        anchor = AnchorEntity(plane: .horizontal, classification: .any, minimumBounds: [0.1, 0.1])
        preloadModel()
    }

    deinit {
        updateSubscription?.cancel()
        loadCancellable?.cancel()
    }

    // MARK: - Carregamento

    private func preloadModel() {
        guard let url = Bundle.main.url(forResource: Self.ghostModelName, withExtension: "usdz") else {
            loadState = .failed
            return
        }
        loadCancellable = Entity.loadAsync(contentsOf: url)
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { [weak self] completion in
                guard let self = self else { return }
                if case .failure = completion {
                    self.loadState = .failed
                    if self.startRequested { self.onLoadFailure?() }
                }
            }, receiveValue: { [weak self] entity in
                guard let self = self else { return }
                self.loadState = .ready(entity)
                if self.startRequested { self.buildAndRun(template: entity) }
            })
    }

    // MARK: - Ciclo de vida

    func start() {
        guard !isRunning else { return }
        startRequested = true
        switch loadState {
        case .loading:
            break // buildAndRun é chamado quando o carregamento terminar
        case .ready(let template):
            buildAndRun(template: template)
        case .failed:
            onLoadFailure?()
        }
    }

    private func buildAndRun(template: Entity) {
        guard !isRunning, let arView = arView else { return }
        isRunning = true
        elapsed = 0

        for spec in Self.ghostSpecs {
            let ghost = Entity()
            ghost.name = spec.name
            let model = template.clone(recursive: true)
            model.scale = SIMD3<Float>(repeating: 0.01)
            ghost.addChild(model)
            ghost.position = spec.position
            ghost.orientation = simd_quatf(angle: spec.yawDegrees * .pi / 180, axis: [0, 1, 0])
            ghost.isEnabled = false // aparece só no horário de spawnTimes
            ghost.scale = SIMD3<Float>(repeating: 0.001)
            anchor.addChild(ghost)
            ghosts.append(ghost)
            ghostByName[spec.name] = ghost
            initialPositions[spec.name] = spec.position
            initialOrientations[spec.name] = ghost.orientation
        }

        arView.scene.anchors.append(anchor)

        updateSubscription = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            self?.update(deltaTime: Float(event.deltaTime))
        }
        onStarted?()
    }

    /// Para tudo e remove a cena do ARView.
    func stop() {
        sequenceID += 1
        updateSubscription?.cancel()
        updateSubscription = nil
        loadCancellable?.cancel()
        loadCancellable = nil
        ghosts.forEach { $0.stopAllAudio() }
        anchor.stopAllAudio()
        anchor.removeFromParent()
        anchor.children.removeAll()
        ghosts.removeAll()
        ghostByName.removeAll()
        insideProximity.removeAll()
        spawned.removeAll()
        isRunning = false
        startRequested = false
    }

    // MARK: - Atualização por frame

    private func update(deltaTime: Float) {
        elapsed += deltaTime
        updateSpawns()

        for move in Self.moves {
            guard let entity = ghostByName[move.target], let start = initialPositions[move.target] else { continue }
            let t = min(localTime(move.target) / move.duration, 1)
            let eased = t * t * (3 - 2 * t) // easeInOut
            entity.position = start + (move.destination - start) * eased
        }

        for orbit in Self.orbits {
            guard let entity = ghostByName[orbit.target],
                  let pivot = ghostByName[orbit.pivot],
                  let start = initialPositions[orbit.target],
                  let pivotStart = initialPositions[orbit.pivot],
                  let initialOrientation = initialOrientations[orbit.target] else { continue }
            let t = min(localTime(orbit.target) / orbit.duration, 1)
            let angle = (orbit.clockwise ? 1 : -1) * 2 * Float.pi * orbit.rotations * t
            let rotation = simd_quatf(angle: angle, axis: [0, -1, 0])
            entity.position = pivot.position + rotation.act(start - pivotStart)
            if orbit.orientToPath {
                entity.orientation = rotation * initialOrientation
            }
        }

        checkProximity()
    }

    /// Fantasmas já instanciados, relativos ao usuário no plano do chão, em metros
    /// (x = direita, y = frente), onde "frente" é para onde o topo do celular aponta.
    func radarBlips() -> [SIMD2<Float>] {
        guard let arView = arView else { return [] }
        let camera = arView.cameraTransform.matrix
        let cameraPosition = SIMD3<Float>(camera.columns.3.x, camera.columns.3.y, camera.columns.3.z)

        func flat(_ v: SIMD4<Float>) -> SIMD2<Float> {
            let planar = SIMD2<Float>(v.x, v.z)
            let length = simd_length(planar)
            return length > 0.0001 ? planar / length : .zero
        }
        let right = flat(camera.columns.0)   // direita da tela
        let forward = flat(camera.columns.1) // topo da tela

        return spawned.compactMap { name in
            guard let ghost = ghostByName[name] else { return nil }
            let d = ghost.position(relativeTo: nil) - cameraPosition
            let planar = SIMD2<Float>(d.x, d.z)
            return SIMD2<Float>(simd_dot(planar, right), simd_dot(planar, forward))
        }
    }

    /// Tempo desde que o fantasma apareceu (0 antes disso).
    private func localTime(_ name: String) -> Float {
        max(0, elapsed - (Self.spawnTimes[name] ?? 0))
    }

    /// Instancia os fantasmas aos poucos: ativa, cresce suavemente e toca o som inicial.
    private func updateSpawns() {
        for (name, time) in Self.spawnTimes {
            guard let ghost = ghostByName[name] else { continue }
            if !spawned.contains(name) {
                guard elapsed >= time else { continue }
                spawned.insert(name)
                ghost.isEnabled = true
                if let sound = Self.startSounds.first(where: { $0.0 == name }) {
                    play(sound.1, on: name, volume: sound.2)
                }
            }
            let p = min((elapsed - time) / Self.spawnFadeDuration, 1)
            if p < 1 {
                ghost.scale = SIMD3<Float>(repeating: max(p * p * (3 - 2 * p), 0.001))
            } else if ghost.scale.x != 1 {
                ghost.scale = SIMD3<Float>(repeating: 1)
            }
        }
    }

    private func checkProximity() {
        guard let arView = arView else { return }
        let camera = arView.cameraTransform.translation

        func inside(_ name: String, within distance: Float) -> Bool {
            guard spawned.contains(name), let entity = ghostByName[name] else { return false }
            return simd_distance(entity.position(relativeTo: nil), camera) < distance
        }

        func entered(_ name: String, within distance: Float) -> Bool {
            if inside(name, within: distance) {
                return insideProximity.insert(name).inserted
            }
            insideProximity.remove(name)
            return false
        }

        if entered("g5", within: 4) {
            play("Espirito artomentado 1_1.wav", on: "g5")
        }
        if entered("g7", within: 4) {
            play("Audio 20_1.wav", on: "g7")
        }
        if entered("g9", within: 8) {
            runG9Sequence()
        }
    }

    /// g9 corre até perto do usuário enquanto fala três frases em sequência.
    private func runG9Sequence() {
        guard let g9 = ghostByName["g9"] else { return }
        let id = sequenceID
        let from = g9.position
        let to = SIMD3<Float>(0.1075, 0.0036, -5.5497)
        let duration: Float = 3.99
        let began = elapsed
        let moveSubscription = arView?.scene.subscribe(to: SceneEvents.Update.self) { [weak self, weak g9] _ in
            guard let self = self, let g9 = g9, self.sequenceID == id else { return }
            let t = min((self.elapsed - began) / duration, 1)
            g9.position = from + (to - from) * (t * t * (3 - 2 * t))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(duration)) {
            moveSubscription?.cancel()
        }

        let phrases = ["demo - eu conheço vc.mp3", "demo - eu sei onde vc mora.mp3", "demo -  vc é meu.mp3"]
        playSequence(phrases[...], on: "g9", sequenceID: id)
    }

    private func playSequence(_ files: ArraySlice<String>, on name: String, sequenceID id: Int) {
        guard let file = files.first, id == sequenceID else { return }
        let rest = files.dropFirst()
        play(file, on: name, volume: 1) { [weak self] in
            DispatchQueue.main.async {
                self?.playSequence(rest, on: name, sequenceID: id)
            }
        }
    }

    // MARK: - Áudio

    private func audioResource(_ file: String) -> AudioFileResource? {
        if let cached = audioCache[file] { return cached }
        let ns = file as NSString
        let base = ns.deletingPathExtension
        guard let url = Bundle.main.url(forResource: base, withExtension: ns.pathExtension),
              let resource = try? AudioFileResource.load(
                contentsOf: url,
                inputMode: .spatial,
                loadingStrategy: .preload,
                shouldLoop: false
              ) else { return nil }
        audioCache[file] = resource
        return resource
    }

    private func play(_ file: String, on ghost: String, volume: Float = 1, completion: (() -> Void)? = nil) {
        guard let entity = ghostByName[ghost], let resource = audioResource(file) else {
            completion?()
            return
        }
        let controller = entity.playAudio(resource)
        controller.gain = Double(20 * log10(max(volume, 0.001)))
        if let completion = completion {
            controller.completionHandler = completion
        }
    }
}
