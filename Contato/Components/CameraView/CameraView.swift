//
//  CameraView.swift
//  Horror Story
//
//  Created by Gustavo Kumasawa on 16/05/22.
//

import RealityKit
import CoreImage
import UIKit
import ARKit

class CameraView: ARView, ARSessionDelegate {
    private var filtersCIContext: CIContext?
    private lazy var filterHandler = CameraFilterHandler()
    var headTrackingManager: HeadTrackingManager?
    private(set) var entities = [Entity]()
    private lazy var horrorScene = HorrorScene(arView: self)
    private var hasStartedHorror = false
    
    /// Chamado quando a sessão de AR falha (câmera indisponível, erro do sensor etc.).
    var onSessionFailure: ((Error) -> Void)?
    /// Chamado quando os modelos 3D da cena não puderam ser carregados.
    var onSceneLoadFailure: (() -> Void)?
    
    override init(
        frame frameRect: CGRect,
        cameraMode: ARView.CameraMode,
        automaticallyConfigureSession: Bool
    ) {
        super.init(
            frame: frameRect,
            cameraMode: cameraMode,
            automaticallyConfigureSession: automaticallyConfigureSession
        )
        
        headTrackingManager = HeadTrackingManager(parentARView: self)
        session.delegate = self
        self.renderCallbacks.prepareWithDevice = { [weak self] device in
            self?.filtersCIContext = CIContext(mtlDevice: device)
        }
        self.renderCallbacks.postProcess = { [weak self] context in
            self?.postProcessARViewFrames(context: context)
        }
        horrorScene.onLoadFailure = { [weak self] in
            self?.onSceneLoadFailure?()
        }
        horrorScene.onStarted = { [weak self] in
            self?.sceneDidStart()
        }
    }
    
    @MainActor required dynamic init?(coder decoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    @MainActor required dynamic init(frame frameRect: CGRect) {
        fatalError("init(frame:) has not been implemented")
    }
    
    // MARK: - Ciclo de vida
    
    func startHeadTracking() {
        headTrackingManager?.start()
    }
    
    func startHorror() {
        guard !hasStartedHorror else { return }
        hasStartedHorror = true
        horrorScene.start()
    }
    
    /// Libera tudo: cena, áudio, filtros, head tracking e sessão de AR.
    func teardown() {
        headTrackingManager?.stop()
        horrorScene.stop()
        removeAllFilters()
        entities.removeAll()
        hasStartedHorror = false
        renderCallbacks.postProcess = nil
        session.delegate = nil
        session.pause()
        scene.anchors.removeAll()
    }
    
    /// Pausa o que não deve rodar com o app inativo.
    func pauseExperience() {
        headTrackingManager?.stop()
    }
    
    func resumeExperience() {
        headTrackingManager?.start()
    }
    
    private func sceneDidStart() {
        entities = horrorScene.ghosts
        for entity in entities {
            changeEntityColor(entity, color: UIColor(red: 0, green: 0, blue: 0, alpha: 0.25))
        }
    }
    
    // MARK: - ARSessionDelegate
    
    func session(_ session: ARSession, didFailWithError error: Error) {
        onSessionFailure?(error)
    }
    
    func sessionWasInterrupted(_ session: ARSession) {
        headTrackingManager?.stop()
    }
    
    func sessionInterruptionEnded(_ session: ARSession) {
        headTrackingManager?.start()
    }
    
    // MARK: - Filtros
    
    private func addFilters(_ filters: [CameraFilterHandler.Filters]) {
        for filter in filters where !filterHandler.filtersToApply.contains(filter) {
            filterHandler.filtersToApply.append(filter)
        }
    }
    
    func applyOldFilm() { addFilters([.sepiaTone, .darkScratches]) }
    func applyPixellate() { addFilters([.pixellate]) }
    func applyGlitch() { addFilters([.colorGlitch]) }
    func applyInverter() { addFilters([.colorInvert]) }
    func applyBlink() { addFilters([.blink]) }
    func applyNegativeBlink() { addFilters([.negativeBlink]) }
    func applyRedIncrease() { addFilters([.redIncrease]) }
    
    func removeAllFilters() {
        filterHandler.filtersToApply = []
        filterHandler.intensity = 0
    }
    
    // MARK: - Pós-processamento
    
    private func postProcessARViewFrames(context: ARView.PostProcessContext) {
        if let currentFrame = self.session.currentFrame, !entities.isEmpty {
            let distanceManager = DistanceIntensityManager(camera: currentFrame.camera, entities: entities)
            filterHandler.intensity = CGFloat(distanceManager.getHighestValue())
        }
        
        // Sem CIImage/CIContext o quadro segue sem filtro, em vez de derrubar o app.
        guard let ciContext = self.filtersCIContext,
              let frameImage = CIImage(mtlTexture: context.sourceColorTexture) else {
            return
        }
        
        let filteredImage = filterHandler.applyFilter(image: frameImage)
        
        // Create a render destination and render the filter to the context's command buffer.
        let destination = CIRenderDestination(
            mtlTexture: context.compatibleTargetTexture,
            commandBuffer: context.commandBuffer
        )
        destination.isFlipped = false
        
        _ = try? ciContext.startTask(toRender: filteredImage, to: destination)
    }
    
    private func changeEntityColor(_ entity: Entity, color: UIColor) {
        if let entity = entity as? ModelEntity {
            var newMaterial = SimpleMaterial()
            newMaterial.tintColor = color
            entity.model?.materials = [newMaterial]
        }
        
        entity.children.forEach({ childEntity in
            changeEntityColor(childEntity, color: color)
        })
    }
}
