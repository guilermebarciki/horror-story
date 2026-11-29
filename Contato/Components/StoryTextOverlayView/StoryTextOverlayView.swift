//
//  StoryTextOverlayView.swift
//  Horror Story
//
//  Created by Gustavo Kumasawa on 22/05/22.
//

import UIKit

class StoryTextOverlayView: UIView {
    private lazy var scrollView: UIScrollView = {
        let uiScrollView = UIScrollView()
        uiScrollView.translatesAutoresizingMaskIntoConstraints = false
        return uiScrollView
    }()
    
    private lazy var contentView: UIView = {
        let uiView = UIView()
        uiView.translatesAutoresizingMaskIntoConstraints = false
        return uiView
    }()
    
    private lazy var storyLabel: UILabel = {
        let uiLabel = UILabel()
        uiLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
        uiLabel.text = """
        Em 2018 um historiador digital chamado Eduardo Martinelli descobriu uma carta, em um apartamento abandonado na cidade de Campinas. Conhecida por atividades sobrenaturais e lendas urbanas, Campinas sempre chamou muita atenção de historiadores, investigadores, entusiastas de tecnologia e curiosos.

        De fato, muitos eventos inexplicáveis e crimes sem respostas aconteceram na região, e não se sabe a causa, muito menos há indícios concretos dos acontecimentos. Há apenas um padrão: todas as pessoas que desapareceram tiveram um contato com um artefato digital não identificado.

        Eduardo Martinelli encontrou essa carta, a única pista deixada em um dos locais, e fez registros em seus cadernos de pesquisas da Universidade Federal de São Carlos. Dias depois de sua descoberta, da mesma forma que as outras pessoas, Eduardo desapareceu, sem deixar vestígios.

        Dando continuidade a pesquisa realizada até então, uma equipe de desenvolvedores seguiu todas as instruções deixadas pelo seu professor. Havia uma lista de tarefas e exigências a serem seguidas, que tangibilizariam a descoberta feita antes de seu sumiço. A promessa, é que a aplicação digital construída levaria seus usuários a uma explicação concreta dos fatos ocorridos na cidade Campinas.

        O que você irá experienciar não é uma simulação, e sim, um contato direto com a verdade. Siga as instruções e descubra o resultado da investigação.
        """
        uiLabel.textColor = .white
        uiLabel.numberOfLines = 0
        uiLabel.translatesAutoresizingMaskIntoConstraints = false
        return uiLabel
    }()
    
    private lazy var speechRequestLabel: UILabel = {
        let uiLabel = UILabel()
        uiLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        uiLabel.text = """
        Para iniciar o contato, leia em voz alta, em português, toda a frase abaixo, deixada por Eduardo Martinelli. O microfone está ouvindo: a cena começa quando você disser a frase que contém "ilusão" e "viverá".
        """
        uiLabel.textColor = .white
        uiLabel.numberOfLines = 0
        uiLabel.translatesAutoresizingMaskIntoConstraints = false
        return uiLabel
    }()
    
    private lazy var speechTextLabel: UILabel = {
        let uiLabel = UILabel()
        let phrase = "“Um aplicativo você irá baixar, e com assiduidade ele você vai usar. Ao aceite, cuidado você deve tomar. A melhor experiência de uso você terá, mas dentro de uma ilusão você viverá.”"
        let attributed = NSMutableAttributedString(
            string: phrase,
            attributes: [
                .font: UIFont.systemFont(ofSize: 15, weight: .regular),
                .foregroundColor: UIColor.white
            ]
        )
        for keyword in ["ilusão", "viverá"] {
            let range = (phrase as NSString).range(of: keyword)
            attributed.addAttributes([
                .font: UIFont.systemFont(ofSize: 15, weight: .bold),
                .foregroundColor: UIColor.systemYellow
            ], range: range)
        }
        uiLabel.attributedText = attributed
        uiLabel.numberOfLines = 0
        uiLabel.translatesAutoresizingMaskIntoConstraints = false
        return uiLabel
    }()
    
    // MARK: Indicador de microfone
    
    private lazy var listeningBar: UIView = {
        let bar = UIView()
        bar.backgroundColor = UIColor(white: 1, alpha: 0.12)
        bar.layer.cornerRadius = 12
        bar.translatesAutoresizingMaskIntoConstraints = false
        return bar
    }()
    
    private lazy var micIcon: UIImageView = {
        let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold)
        let imageView = UIImageView(image: UIImage(systemName: "mic.fill", withConfiguration: config))
        imageView.tintColor = .systemRed
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()
    
    private lazy var listeningLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .bold)
        label.textColor = .white
        label.text = "Aguardando o microfone…"
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var transcriptLabel: UILabel = {
        let label = UILabel()
        label.font = .italicSystemFont(ofSize: 13)
        label.textColor = .lightGray
        label.numberOfLines = 2
        label.text = "Role até o fim do texto e leia a frase em voz alta."
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    /// Liga/desliga o indicador visual de que o microfone está ouvindo.
    func setListening(_ listening: Bool) {
        listeningLabel.text = listening ? "Ouvindo… o microfone está ativo" : "Microfone parado"
        micIcon.tintColor = listening ? .systemRed : .systemGray
        micIcon.layer.removeAnimation(forKey: "pulse")
        guard listening else { return }
        let pulse = CABasicAnimation(keyPath: "opacity")
        pulse.fromValue = 1
        pulse.toValue = 0.25
        pulse.duration = 0.8
        pulse.autoreverses = true
        pulse.repeatCount = .infinity
        micIcon.layer.add(pulse, forKey: "pulse")
    }
    
    /// Mostra, ao vivo, o que o reconhecimento de fala entendeu.
    func setTranscript(_ text: String) {
        transcriptLabel.text = text.isEmpty ? "Role até o fim do texto e leia a frase em voz alta." : "“\(text)”"
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }
    
    private func setup() {
        self.translatesAutoresizingMaskIntoConstraints = false
        self.layer.cornerRadius = 15
        self.backgroundColor = .init(red: 0, green: 0, blue: 0, alpha: 0.7)
        
        setupSubviews()
    }
    
    private func setupSubviews() {
        self.addSubview(scrollView)
        self.addSubview(listeningBar)
        listeningBar.addSubview(micIcon)
        listeningBar.addSubview(listeningLabel)
        listeningBar.addSubview(transcriptLabel)
        setupListeningBarConstraints()
        setupScrollView()
    }
    
    private func setupScrollView() {
        scrollView.addSubview(contentView)
        setupScrollViewConstraints()
        
        setupContentView()
    }
    
    private func setupContentView() {
        setupContentViewConstraints()
        
        contentView.addSubview(storyLabel)
        contentView.addSubview(speechRequestLabel)
        contentView.addSubview(speechTextLabel)
        setupStoryLabelConstraints()
        setupSpeechRequestLabelConstraints()
        setupSpeechTextLabelConstraints()
    }
    
    private func setupScrollViewConstraints() {
        let scrollViewConstraints: [NSLayoutConstraint] = [
            scrollView.topAnchor.constraint(equalTo: self.topAnchor, constant: 20),
            scrollView.bottomAnchor.constraint(equalTo: listeningBar.topAnchor, constant: -12),
            scrollView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 20),
            scrollView.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -5),
        ]
        NSLayoutConstraint.activate(scrollViewConstraints)
    }
    
    private func setupListeningBarConstraints() {
        NSLayoutConstraint.activate([
            listeningBar.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 14),
            listeningBar.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -14),
            listeningBar.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -14),
            
            micIcon.leadingAnchor.constraint(equalTo: listeningBar.leadingAnchor, constant: 14),
            micIcon.centerYAnchor.constraint(equalTo: listeningBar.centerYAnchor),
            micIcon.widthAnchor.constraint(equalToConstant: 24),
            
            listeningLabel.topAnchor.constraint(equalTo: listeningBar.topAnchor, constant: 10),
            listeningLabel.leadingAnchor.constraint(equalTo: micIcon.trailingAnchor, constant: 12),
            listeningLabel.trailingAnchor.constraint(equalTo: listeningBar.trailingAnchor, constant: -14),
            
            transcriptLabel.topAnchor.constraint(equalTo: listeningLabel.bottomAnchor, constant: 4),
            transcriptLabel.leadingAnchor.constraint(equalTo: listeningLabel.leadingAnchor),
            transcriptLabel.trailingAnchor.constraint(equalTo: listeningLabel.trailingAnchor),
            transcriptLabel.bottomAnchor.constraint(equalTo: listeningBar.bottomAnchor, constant: -10),
        ])
    }
    
    private func setupContentViewConstraints() {
        let contentViewConstraints: [NSLayoutConstraint] = [
            contentView.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor)
        ]
        NSLayoutConstraint.activate(contentViewConstraints)
    }
    
    private func setupStoryLabelConstraints() {
        let storyLabelConstraints: [NSLayoutConstraint] = [
            storyLabel.topAnchor.constraint(equalTo: contentView.topAnchor),
            storyLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            storyLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15),
        ]
        NSLayoutConstraint.activate(storyLabelConstraints)
    }
    
    private func setupSpeechRequestLabelConstraints() {
        let speechRequestLabelConstraints: [NSLayoutConstraint] = [
            speechRequestLabel.topAnchor.constraint(equalTo: storyLabel.bottomAnchor, constant: 30),
            speechRequestLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            speechRequestLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15),
        ]
        NSLayoutConstraint.activate(speechRequestLabelConstraints)
    }
    
    private func setupSpeechTextLabelConstraints() {
        let speechTextLabelConstraints: [NSLayoutConstraint] = [
            speechTextLabel.topAnchor.constraint(equalTo: speechRequestLabel.bottomAnchor, constant: 15),
            speechTextLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            speechTextLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            speechTextLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15),
        ]
        NSLayoutConstraint.activate(speechTextLabelConstraints)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
