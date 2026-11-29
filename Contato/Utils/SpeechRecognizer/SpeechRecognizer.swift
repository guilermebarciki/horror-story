//
//  SpeechRecognizer.swift
//  Horror Story
//
//  Created by Gustavo Kumasawa on 16/05/22.
//

import Speech
import AVFoundation

protocol SpeechRecognizerDelegate: AnyObject {
    /// Transcrição parcial ou final do que o usuário está falando (thread principal).
    func speechCallback(speech: String)
    /// O reconhecimento não pôde começar ou continuar (thread principal).
    func speechRecognizerDidFail(_ failure: SpeechRecognizer.Failure)
}

class SpeechRecognizer: NSObject, SFSpeechRecognizerDelegate {
    enum Failure: Error {
        /// Reconhecedor de pt-BR inexistente ou indisponível neste aparelho/momento.
        case recognizerUnavailable
        /// Sem entrada de áudio utilizável (microfone ocupado ou inexistente).
        case noMicrophoneInput
        /// Falha ao configurar a sessão de áudio ou iniciar o motor de áudio.
        case audioFailure(Error)
        /// O reconhecimento caiu repetidas vezes seguidas.
        case tooManyFailures
    }
    
    // MARK: Properties
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "pt-BR"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private weak var delegate: SpeechRecognizerDelegate?
    private var shouldListen = false
    private var consecutiveFailures = 0
    private let maxConsecutiveFailures = 5
    
    var isListening: Bool { shouldListen }
    
    /// `true` quando o reconhecimento roda no aparelho. Se o iOS não tiver o modelo de pt-BR
    /// offline, o app usa o reconhecimento padrão da Apple (exige internet).
    var usesOnDeviceRecognition: Bool {
        speechRecognizer?.supportsOnDeviceRecognition ?? false
    }
    
    init(delegate: SpeechRecognizerDelegate) {
        self.delegate = delegate
        super.init()
        speechRecognizer?.delegate = self
        
        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(audioSessionInterrupted(_:)),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(audioEngineConfigurationChanged),
            name: .AVAudioEngineConfigurationChange,
            object: audioEngine
        )
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        stop()
    }
    
    // MARK: Controle
    
    func start() {
        guard !shouldListen else { return }
        shouldListen = true
        consecutiveFailures = 0
        beginSession()
    }
    
    func stop() {
        shouldListen = false
        endSession()
    }
    
    // MARK: Sessão de reconhecimento
    
    private func beginSession() {
        endSession()
        guard shouldListen else { return }
        
        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            fail(.recognizerUnavailable)
            return
        }
        
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(
                .playAndRecord,
                mode: .default,
                options: [.defaultToSpeaker, .allowBluetoothA2DP]
            )
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            fail(.audioFailure(error))
            return
        }
        
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        guard recordingFormat.sampleRate > 0, recordingFormat.channelCount > 0 else {
            fail(.noMicrophoneInput)
            return
        }
        
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = speechRecognizer.supportsOnDeviceRecognition
        recognitionRequest = request
        
        recognitionTask = speechRecognizer.recognitionTask(with: request) { [weak self] result, error in
            let transcript = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            DispatchQueue.main.async {
                self?.handleRecognition(
                    request: request,
                    transcript: transcript,
                    ended: isFinal || error != nil
                )
            }
        }
        
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak request] buffer, _ in
            request?.append(buffer)
        }
        
        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            fail(.audioFailure(error))
        }
    }
    
    private func endSession() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
    }
    
    private func handleRecognition(request: SFSpeechAudioBufferRecognitionRequest, transcript: String?, ended: Bool) {
        // Ignora respostas de sessões antigas (já canceladas ou reiniciadas).
        guard request === recognitionRequest, shouldListen else { return }
        
        if let transcript = transcript {
            consecutiveFailures = 0
            delegate?.speechCallback(speech: transcript)
        }
        
        guard ended else { return }
        // O reconhecedor encerra a tarefa sozinho (silêncio, limite de tempo): recomeça.
        consecutiveFailures += 1
        guard consecutiveFailures <= maxConsecutiveFailures else {
            fail(.tooManyFailures)
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self = self, self.shouldListen else { return }
            self.beginSession()
        }
    }
    
    private func fail(_ failure: Failure) {
        shouldListen = false
        endSession()
        DispatchQueue.main.async { [weak self] in
            self?.delegate?.speechRecognizerDidFail(failure)
        }
    }
    
    // MARK: Interrupções
    
    @objc private func audioSessionInterrupted(_ notification: Notification) {
        guard let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: rawType) else { return }
        
        switch type {
        case .began:
            if shouldListen { endSession() }
        case .ended:
            if shouldListen { DispatchQueue.main.async { [weak self] in self?.beginSession() } }
        @unknown default:
            break
        }
    }
    
    @objc private func audioEngineConfigurationChanged() {
        // Fones conectados/desconectados mudam o formato do microfone.
        guard shouldListen else { return }
        DispatchQueue.main.async { [weak self] in self?.beginSession() }
    }
    
    // MARK: SFSpeechRecognizerDelegate
    
    func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {
        guard !available, shouldListen else { return }
        DispatchQueue.main.async { [weak self] in
            self?.fail(.recognizerUnavailable)
        }
    }
}
