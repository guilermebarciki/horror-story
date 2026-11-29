//
//  CameraView+HeadTracking.swift
//  Horror Story
//
//  Created by Guilerme Barciki on 19/05/22.
//

import Foundation
import CoreMotion
import RealityKit

class HeadTrackingManager: NSObject, CMHeadphoneMotionManagerDelegate {
    let headMotionManager = CMHeadphoneMotionManager()
    private weak var parentARView: ARView?
    private var parentListener: Entity?
    private var listenerAnchor: AnchorEntity?
    
    init(parentARView: ARView) {
        self.parentARView = parentARView
        super.init()
        
        let listener = Entity()
        let anchor = AnchorEntity(world: .zero)
        anchor.addChild(listener)
        parentARView.scene.anchors.append(anchor)
        parentARView.audioListener = listener
        parentListener = listener
        listenerAnchor = anchor
        
        headMotionManager.delegate = self
    }
    
    /// Começa a ler o movimento dos fones (AirPods com sensores). Sem fones compatíveis não faz nada.
    func start() {
        guard headMotionManager.isDeviceMotionAvailable,
              !headMotionManager.isDeviceMotionActive else {
            return
        }
        // Handler na fila principal: as entidades do RealityKit só devem ser alteradas nela.
        headMotionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
            guard let motion = motion, error == nil else { return }
            self?.handleMotion(motion)
        }
    }
    
    func stop() {
        if headMotionManager.isDeviceMotionActive {
            headMotionManager.stopDeviceMotionUpdates()
        }
    }
    
    private func handleMotion(_ motion: CMDeviceMotion) {
        guard let arView = parentARView,
              let parentListener = parentListener,
              let cameraFrame = arView.session.currentFrame else {
            return
        }
        
        let c3 = cameraFrame.camera.transform.columns.3
        let yaw = Float(-motion.attitude.yaw)
        
        let airMatrix = simd_float4x4(simd_quatf(angle: yaw, axis: SIMD3<Float>(0, 1, 0)))
        let am0 = airMatrix.columns.0
        let am1 = airMatrix.columns.1
        let am2 = airMatrix.columns.2
        
        var position = simd_float4x4(
            [am0.x, am1.x, am2.x, c3.x],
            [am0.y, am1.y, am2.y, c3.y],
            [am0.z, am1.z, am2.z, c3.z],
            [am0.w, am1.w, am2.w, c3.w]
        )
        position.columns.3 = simd_float4(c3.x, c3.y, c3.z, c3.w)
        
        parentListener.transform = Transform(matrix: position)
    }
    
    // MARK: - CMHeadphoneMotionManagerDelegate
    
    func headphoneMotionManagerDidDisconnect(_ manager: CMHeadphoneMotionManager) {
        stop()
    }
    
    func headphoneMotionManagerDidConnect(_ manager: CMHeadphoneMotionManager) {
        start()
    }
}
