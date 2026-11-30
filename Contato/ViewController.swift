//
//  ViewController.swift
//  Horror Story
//
//  Created by Gustavo Kumasawa on 04/05/22.
//

import UIKit
import RealityKit

class ViewController: UIViewController, SpeechRecognizerDelegate {
    /// Etapas da experiência, na ordem em que acontecem.
    private enum Stage {
        case warning
        case warningDeclined
        case requestingPermissions
        case permissionDenied
        case headphones
        case speechInstructions
        case horror
        case error
        case ended
    }
    
    /// Duração da cena de terror antes do final automático.
    private let horrorDuration: TimeInterval = 180
    
    private var stage: Stage = .warning
    private var cameraView: CameraView?
    private lazy var speechRecognizer = SpeechRecognizer(delegate: self)
    private var wasListeningBeforeInactive = false
    private var horrorTimer: Timer?
    private var messageView: FullScreenMessageView?
    
    private lazy var onboardingWarning: OnboardingWarningView = {
        let onboardingWarningView = OnboardingWarningView(frame: self.view.bounds)
        onboardingWarningView.translatesAutoresizingMaskIntoConstraints = false
        onboardingWarningView.notAcceptButton.addAction(for: .touchUpInside, { [weak self] in self?.notAcceptTermsPress() })
        onboardingWarningView.acceptButton.addAction(for: .touchUpInside, { [weak self] in self?.acceptTermsPress() })
        return onboardingWarningView
    }()
    private lazy var storyTextOverlay: StoryTextOverlayView = {
        let storyTextOverlayView = StoryTextOverlayView(frame: self.view.frame)
        storyTextOverlayView.translatesAutoresizingMaskIntoConstraints = false
        return storyTextOverlayView
    }()
    private lazy var headphoneOnboarding: HeadPhoneOnboardingView = {
        let headphoneOnboardingView = HeadPhoneOnboardingView()
        headphoneOnboardingView.button.addAction(for: .touchUpInside, { [weak self] in self?.headphonesUnderstoodPress() })
        headphoneOnboardingView.translatesAutoresizingMaskIntoConstraints = false
        return headphoneOnboardingView
    }()
    private lazy var exitButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Encerrar"
        config.image = UIImage(systemName: "xmark")
        config.imagePadding = 6
        config.cornerStyle = .capsule
        config.baseBackgroundColor = UIColor(white: 0, alpha: 0.6)
        config.baseForegroundColor = .white
        config.buttonSize = .small
        let button = UIButton(configuration: config)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addAction(for: .touchUpInside, { [weak self] in self?.endExperience() })
        return button
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .systemBackground
        showWarning()
    }
    
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
    
    // MARK: - Telas cheias
    
    private func pin(_ subview: UIView) {
        subview.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(subview)
        NSLayoutConstraint.activate([
            subview.topAnchor.constraint(equalTo: view.topAnchor),
            subview.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            subview.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            subview.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }
    
    private func showWarning() {
        stage = .warning
        removeMessageView()
        onboardingWarning.alpha = 1
        if onboardingWarning.superview == nil {
            pin(onboardingWarning)
        }
        view.bringSubviewToFront(onboardingWarning)
    }
    
    private func present(_ content: FullScreenMessageView.Content,
                         primary: @escaping () -> Void,
                         secondary: (() -> Void)? = nil) {
        removeMessageView()
        let messageView = FullScreenMessageView(content: content)
        messageView.onPrimary = primary
        messageView.onSecondary = secondary
        messageView.alpha = 0
        pin(messageView)
        self.messageView = messageView
        UIView.animate(withDuration: 0.4) { messageView.alpha = 1 }
    }
    
    private func removeMessageView() {
        messageView?.removeFromSuperview()
        messageView = nil
    }
    
    // MARK: - Aviso legal
    
    func notAcceptTermsPress() {
        stage = .warningDeclined
        onboardingWarning.removeFromSuperview()
        present(
            FullScreenMessageView.Content(
                symbolName: "hand.raised.fill",
                title: "Aviso não aceito",
                message: "Sem aceitar o aviso e as condições, o contato não pode ser iniciado. Você pode voltar e rever o aviso quando quiser.",
                primaryTitle: "Rever aviso"
            ),
            primary: { [weak self] in self?.showWarning() }
        )
    }
    
    func acceptTermsPress() {
        guard stage == .warning else { return }
        stage = .requestingPermissions
        PermissionsManager.requestAll { [weak self] denied in
            guard let self = self else { return }
            if denied.isEmpty {
                self.beginExperience()
            } else {
                self.showPermissionDenied(denied)
            }
        }
    }
    
    // MARK: - Permissões negadas
    
    private func showPermissionDenied(_ denied: [PermissionKind]) {
        stage = .permissionDenied
        onboardingWarning.removeFromSuperview()
        present(
            FullScreenMessageView.Content(
                symbolName: "exclamationmark.lock.fill",
                title: "Permissões necessárias",
                message: "O contato só funciona com acesso às permissões abaixo. Abra os Ajustes, ative cada uma e volte ao aplicativo.",
                details: denied.map { "\($0.displayName): \($0.explanation)" },
                primaryTitle: "Abrir Ajustes",
                secondaryTitle: "Tentar novamente"
            ),
            primary: { PermissionsManager.openSettings() },
            secondary: { [weak self] in self?.recheckPermissions() }
        )
    }
    
    private func recheckPermissions() {
        guard stage == .permissionDenied else { return }
        let missing = PermissionsManager.missingPermissions()
        if missing.isEmpty {
            beginExperience()
        } else {
            showPermissionDenied(missing)
        }
    }
    
    // MARK: - Início da experiência
    
    private func beginExperience() {
        removeMessageView()
        stage = .headphones
        StoryProgress.shared.goToStep(.speechInstructions)
        
        UIView.animate(withDuration: 1, animations: {
            self.onboardingWarning.alpha = 0
        }, completion: { _ in
            self.onboardingWarning.removeFromSuperview()
            guard self.stage == .headphones else { return }
            
            let camera = CameraView(
                frame: self.view.bounds,
                cameraMode: .ar,
                automaticallyConfigureSession: false
            )
            camera.translatesAutoresizingMaskIntoConstraints = false
            camera.onSessionFailure = { [weak self] _ in
                self?.showError(
                    title: "Câmera indisponível",
                    message: "Não foi possível manter a câmera de realidade aumentada funcionando. Verifique se outro aplicativo não está usando a câmera e tente de novo."
                )
            }
            camera.onSceneLoadFailure = { [weak self] in
                self?.showError(
                    title: "Falha ao carregar a cena",
                    message: "Não foi possível carregar os elementos da experiência. Feche e abra o aplicativo ou tente de novo."
                )
            }
            self.cameraView = camera
            self.pin(camera)
            camera.startHeadTracking()
            
            self.view.addSubview(self.exitButton)
            NSLayoutConstraint.activate([
                self.exitButton.topAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.topAnchor, constant: 8),
                self.exitButton.trailingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            ])
            
            self.headphoneOnboarding.alpha = 0
            self.view.addSubview(self.headphoneOnboarding)
            self.setupHeadphoneOnboarding()
            self.view.bringSubviewToFront(self.exitButton)
            
            UIView.animate(withDuration: 1) {
                self.headphoneOnboarding.alpha = 1
            }
        })
    }
    
    func headphonesUnderstoodPress() {
        guard stage == .headphones else { return }
        stage = .speechInstructions
        UIView.animate(withDuration: 1, animations: {
            self.headphoneOnboarding.alpha = 0
        }, completion: { _ in
            self.headphoneOnboarding.removeFromSuperview()
            guard self.stage == .speechInstructions else { return }
            
            self.storyTextOverlay.alpha = 0
            self.view.addSubview(self.storyTextOverlay)
            self.setupStoryTextOverlay()
            self.view.bringSubviewToFront(self.exitButton)
            
            UIView.animate(withDuration: 1, animations: {
                self.storyTextOverlay.alpha = 1
            }, completion: nil)
            
            self.startSpeechRecognizer()
        })
    }
    
    // MARK: - Reconhecimento de fala
    
    private func startSpeechRecognizer() {
        storyTextOverlay.setListening(true)
        speechRecognizer.start()
    }
    
    private func stopSpeechRecognizer() {
        speechRecognizer.stop()
        storyTextOverlay.setListening(false)
    }
    
    /// A frase vale mesmo que o reconhecedor troque maiúsculas ou acentos.
    private func isTriggerPhrase(_ speech: String) -> Bool {
        let folded = speech.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
        return folded.contains("ilusao") && folded.contains("vivera")
    }
    
    func speechCallback(speech: String) {
        guard stage == .speechInstructions else { return }
        storyTextOverlay.setTranscript(speech)
        if isTriggerPhrase(speech) {
            startHorror()
        }
    }
    
    func speechRecognizerDidFail(_ failure: SpeechRecognizer.Failure) {
        guard stage == .speechInstructions else { return }
        storyTextOverlay.setListening(false)
        
        let message: String
        switch failure {
        case .recognizerUnavailable:
            message = "O reconhecimento de fala em português (Brasil) não está disponível agora neste aparelho. Verifique a conexão com a internet e se o idioma está disponível em Ajustes > Geral > Teclado > Ditado."
        case .noMicrophoneInput:
            message = "Não foi possível acessar o microfone. Verifique se outro aplicativo não o está usando e tente de novo."
        case .audioFailure, .tooManyFailures:
            message = "O reconhecimento de fala parou de responder. Tente de novo."
        }
        showError(title: "Microfone indisponível", message: message)
    }
    
    // MARK: - Cena de terror
    
    private func startHorror() {
        guard stage == .speechInstructions else { return }
        stage = .horror
        stopSpeechRecognizer()
        storyTextOverlay.removeFromSuperview()
        
        StoryProgress.shared.goToStep(.lookingForSouls)
        NoiseSoundPlayer.shared.startSound()
        cameraView?.startHorror()
        
        horrorTimer = Timer.scheduledTimer(withTimeInterval: horrorDuration, repeats: false) { [weak self] _ in
            self?.endExperience()
        }
    }
    
    // MARK: - Erros
    
    private func showError(title: String, message: String) {
        guard stage != .error, stage != .ended else { return }
        tearDownExperience()
        stage = .error
        present(
            FullScreenMessageView.Content(
                symbolName: "exclamationmark.triangle.fill",
                title: title,
                message: message,
                primaryTitle: "Tentar novamente",
                secondaryTitle: "Voltar ao início"
            ),
            primary: { [weak self] in
                self?.stage = .warning
                self?.removeMessageView()
                self?.acceptTermsPressAfterError()
            },
            secondary: { [weak self] in self?.restart() }
        )
    }
    
    private func acceptTermsPressAfterError() {
        stage = .requestingPermissions
        PermissionsManager.requestAll { [weak self] denied in
            guard let self = self else { return }
            if denied.isEmpty {
                self.beginExperience()
            } else {
                self.showPermissionDenied(denied)
            }
        }
    }
    
    // MARK: - Fim
    
    /// Final da experiência: por tempo, ou quando o usuário toca em "Encerrar".
    private func endExperience() {
        guard stage != .ended else { return }
        tearDownExperience()
        stage = .ended
        StoryProgress.shared.goToStep(.end)
        present(
            FullScreenMessageView.Content(
                symbolName: "moon.stars.fill",
                title: "O contato foi encerrado",
                message: "Você voltou. Nem todos voltam. Obrigado por participar. Quando quiser, você pode iniciar a experiência de novo.",
                primaryTitle: "Reiniciar"
            ),
            primary: { [weak self] in self?.restart() }
        )
    }
    
    private func restart() {
        tearDownExperience()
        StoryProgress.shared.reset()
        showWarning()
    }
    
    /// Para áudio, filtros, head tracking, sessão de AR e remove as telas da experiência.
    private func tearDownExperience() {
        horrorTimer?.invalidate()
        horrorTimer = nil
        
        speechRecognizer.stop()
        wasListeningBeforeInactive = false
        NoiseSoundPlayer.shared.stopBackgroundMusic()
        
        cameraView?.teardown()
        cameraView?.removeFromSuperview()
        cameraView = nil
        
        storyTextOverlay.removeFromSuperview()
        storyTextOverlay.setListening(false)
        storyTextOverlay.setTranscript("")
        headphoneOnboarding.removeFromSuperview()
        exitButton.removeFromSuperview()
    }
    
    // MARK: - Ciclo de vida do app
    
    func appWillResignActive() {
        if speechRecognizer.isListening {
            wasListeningBeforeInactive = true
            speechRecognizer.stop()
        }
        cameraView?.pauseExperience()
        NoiseSoundPlayer.shared.pause()
    }
    
    func appDidBecomeActive() {
        switch stage {
        case .permissionDenied:
            // O usuário pode ter ativado as permissões nos Ajustes.
            recheckPermissions()
        case .speechInstructions:
            if wasListeningBeforeInactive {
                wasListeningBeforeInactive = false
                startSpeechRecognizer()
            }
        case .horror:
            NoiseSoundPlayer.shared.resume()
        default:
            break
        }
        if stage == .headphones || stage == .speechInstructions || stage == .horror {
            cameraView?.resumeExperience()
        }
    }
    
    // MARK: - Layout
    
    func setupHeadphoneOnboarding() {
        let headphoneOnboardinConstraints: [NSLayoutConstraint] = [
            headphoneOnboarding.centerXAnchor.constraint(equalTo: self.view.centerXAnchor),
            headphoneOnboarding.centerYAnchor.constraint(equalTo: self.view.centerYAnchor),
        ]
        NSLayoutConstraint.activate(headphoneOnboardinConstraints)
    }
    
    func setupStoryTextOverlay() {
        let safeAreaGuide = self.view.safeAreaLayoutGuide
        
        let storyTextOverlayConstraints: [NSLayoutConstraint] = [
            storyTextOverlay.topAnchor.constraint(equalTo: safeAreaGuide.topAnchor, constant: 48),
            storyTextOverlay.bottomAnchor.constraint(equalTo: safeAreaGuide.bottomAnchor, constant: -20),
            storyTextOverlay.leadingAnchor.constraint(equalTo: safeAreaGuide.leadingAnchor, constant: 14),
            storyTextOverlay.trailingAnchor.constraint(equalTo: safeAreaGuide.trailingAnchor, constant: -14),
        ]
        NSLayoutConstraint.activate(storyTextOverlayConstraints)
    }
}
