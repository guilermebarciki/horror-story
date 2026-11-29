//
//  PermissionsManager.swift
//  Contato
//
//  Pede, em sequência, as permissões que a experiência exige:
//  câmera (AR), microfone e reconhecimento de fala.
//

import AVFoundation
import Speech
import UIKit

enum PermissionKind: CaseIterable {
    case camera
    case microphone
    case speech

    /// Nome amigável, em português, para as telas de permissão negada.
    var displayName: String {
        switch self {
        case .camera: return "Câmera"
        case .microphone: return "Microfone"
        case .speech: return "Reconhecimento de fala"
        }
    }

    /// Por que o app precisa dessa permissão.
    var explanation: String {
        switch self {
        case .camera:
            return "A câmera mostra o mundo ao seu redor em realidade aumentada. Nenhuma imagem é gravada."
        case .microphone:
            return "O microfone ouve você ler em voz alta a frase que inicia o contato. Nada é gravado."
        case .speech:
            return "O reconhecimento de fala identifica a frase que você diz para iniciar o contato."
        }
    }
}

enum PermissionsManager {
    /// Permissões que ainda não estão concedidas (negadas ou restritas).
    static func missingPermissions() -> [PermissionKind] {
        PermissionKind.allCases.filter { !isGranted($0) }
    }

    static func isGranted(_ kind: PermissionKind) -> Bool {
        switch kind {
        case .camera:
            return AVCaptureDevice.authorizationStatus(for: .video) == .authorized
        case .microphone:
            return microphoneStatus() == .granted
        case .speech:
            return SFSpeechRecognizer.authorizationStatus() == .authorized
        }
    }

    /// Pede todas as permissões que faltam. O resultado traz as que continuam sem acesso
    /// e é sempre entregue na thread principal.
    static func requestAll(completion: @escaping ([PermissionKind]) -> Void) {
        requestCamera {
            requestMicrophone {
                requestSpeech {
                    DispatchQueue.main.async {
                        completion(missingPermissions())
                    }
                }
            }
        }
    }

    static func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    // MARK: - Pedidos individuais

    private static func requestCamera(then next: @escaping () -> Void) {
        if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { _ in next() }
        } else {
            next()
        }
    }

    private static func requestMicrophone(then next: @escaping () -> Void) {
        guard microphoneStatus() == .undetermined else {
            next()
            return
        }
        if #available(iOS 17.0, *) {
            AVAudioApplication.requestRecordPermission { _ in next() }
        } else {
            AVAudioSession.sharedInstance().requestRecordPermission { _ in next() }
        }
    }

    private static func requestSpeech(then next: @escaping () -> Void) {
        if SFSpeechRecognizer.authorizationStatus() == .notDetermined {
            SFSpeechRecognizer.requestAuthorization { _ in next() }
        } else {
            next()
        }
    }

    // MARK: - Estado do microfone (API diferente a partir do iOS 17)

    private enum MicrophoneStatus { case undetermined, denied, granted }

    private static func microphoneStatus() -> MicrophoneStatus {
        if #available(iOS 17.0, *) {
            switch AVAudioApplication.shared.recordPermission {
            case .granted: return .granted
            case .denied: return .denied
            default: return .undetermined
            }
        } else {
            switch AVAudioSession.sharedInstance().recordPermission {
            case .granted: return .granted
            case .denied: return .denied
            default: return .undetermined
            }
        }
    }
}
