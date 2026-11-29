//
//  OnboardingWarningView.swift
//  Horror Story
//
//  Created by Gustavo Kumasawa on 20/05/22.
//

import UIKit

class OnboardingWarningView: UIView {
    private lazy var popupView: UIView = {
        let uiView = UIView()
        uiView.layer.borderWidth = 4
        uiView.layer.borderColor = UIColor.tertiarySystemFill.cgColor
        uiView.layer.cornerRadius = 10
        uiView.translatesAutoresizingMaskIntoConstraints = false
        return uiView
    }()
    
    private lazy var warningLabel: UILabel = {
        let uiLabel = UILabel()
        uiLabel.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        uiLabel.text = "Aviso"
        uiLabel.textColor = .systemYellow
        uiLabel.translatesAutoresizingMaskIntoConstraints = false
        return uiLabel
    }()
    
    private lazy var warningIcon: UIImageView = {
        let uiImageView = UIImageView()
        
        let iconConfig = UIImage.SymbolConfiguration(font: UIFont.systemFont(ofSize: 28))
        let iconImage = UIImage(systemName: "exclamationmark.triangle.fill", withConfiguration: iconConfig)
        
        uiImageView.image = iconImage
        uiImageView.tintColor = .systemYellow
        uiImageView.translatesAutoresizingMaskIntoConstraints = false
        return uiImageView
    }()
    
    private lazy var scrollView: UIScrollView = {
        let uiScrollView = UIScrollView()
        uiScrollView.alwaysBounceVertical = false
        uiScrollView.translatesAutoresizingMaskIntoConstraints = false
        return uiScrollView
    }()
    
    private lazy var contentStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [mainText, healthWarningText, conditionsText])
        stack.axis = .vertical
        stack.spacing = 22
        stack.arrangedSubviews.forEach { $0.setContentCompressionResistancePriority(.required, for: .vertical) }
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()
    
    private lazy var mainText: UILabel = {
        let uiLabel = UILabel()
        uiLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
        uiLabel.text = """
        Este aplicativo foi desenvolvido por uma equipe de estudantes, seguindo instruções de seu professor desaparecido.
        
        As instruções não revelam as consequências de uso, apenas citam um possível contato com o sobrenatural, uma outra dimensão.
        
        As consequências causadas pelo uso deste aplicativo são de sua total responsabilidade. Leia os termos abaixo e aceite as condições para continuar.
        """
        uiLabel.numberOfLines = 0
        return uiLabel
    }()
    
    private lazy var healthWarningText: UILabel = {
        let uiLabel = UILabel()
        uiLabel.numberOfLines = 0
        
        let body = UIFont.systemFont(ofSize: 15, weight: .regular)
        let heading = UIFont.systemFont(ofSize: 15, weight: .bold)
        let text = NSMutableAttributedString()
        func section(_ title: String, _ content: String, last: Bool = false) {
            text.append(NSAttributedString(string: title + "\n", attributes: [
                .font: heading, .foregroundColor: UIColor.systemYellow
            ]))
            text.append(NSAttributedString(string: content + (last ? "" : "\n\n"), attributes: [
                .font: body, .foregroundColor: UIColor.label
            ]))
        }
        section(
            "Sensibilidade à luz",
            "A experiência usa efeitos que piscam, alternam cores e invertem a imagem da câmera. Isso pode causar crises em pessoas com fotossensibilidade ou epilepsia. Se sentir tontura, mal-estar ou desconforto, toque em \"Encerrar\" ou feche o aplicativo."
        )
        section(
            "Conteúdo de terror",
            "Há sons altos e repentinos, vozes e imagens perturbadoras. Use fones de ouvido com o volume moderado. Não recomendado para crianças, gestantes ou pessoas sensíveis a sustos."
        )
        section(
            "Segurança",
            "A câmera ficará ativa e a experiência acontece ao seu redor. Olhe ao redor e não ande olhando para a tela. Use em um local seguro, plano e livre de obstáculos, longe de escadas, ruas e trânsito.",
            last: true
        )
        uiLabel.attributedText = text
        return uiLabel
    }()
    
    private lazy var conditionsText: UILabel = {
        let uiLabel = UILabel()
        uiLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
        uiLabel.text = """
        Condições
        
        • Não armazenamos seus dados pessoais
        • Não armazenamos sua localização
        • Não armazenamos imagens e gravações
        • A fala é usada só para reconhecer a frase que inicia o contato
        • Não nos responsabilizamos pela sua segurança psicológica
        """
        uiLabel.textColor = .secondaryLabel
        uiLabel.numberOfLines = 0
        return uiLabel
    }()
    
    lazy var notAcceptButton: UIButton = {
        let uiButton = UIButton()
        uiButton.setTitle("Não aceito", for: .normal)
        uiButton.setTitleColor(UIColor.systemBlue, for: .normal)
        uiButton.titleLabel?.font = .systemFont(ofSize: 15)
        uiButton.translatesAutoresizingMaskIntoConstraints = false
        uiButton.addAction(for: .touchDown, {
            uiButton.alpha = 0.7
        })
        uiButton.addAction(for: .touchUpInside, {
            Timer.scheduledTimer(withTimeInterval: 0.1, repeats: false, block: {_ in
                uiButton.alpha = 1
            })
        })
        uiButton.addAction(for: .touchUpOutside, {
            Timer.scheduledTimer(withTimeInterval: 0.1, repeats: false, block: {_ in
                uiButton.alpha = 1
            })
        })
        
        return uiButton
    }()
    
    lazy var acceptButton: UIButton = {
        let uiButton = UIButton()
        uiButton.setTitle("Aceito as condições", for: .normal)
        uiButton.setTitleColor(UIColor.systemBlue, for: .normal)
        uiButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .bold)
        uiButton.translatesAutoresizingMaskIntoConstraints = false
        uiButton.addAction(for: .touchDown, {
            uiButton.alpha = 0.7
        })
        uiButton.addAction(for: .touchUpInside, {
            Timer.scheduledTimer(withTimeInterval: 0.1, repeats: false, block: {_ in
                uiButton.alpha = 1
            })
        })
        uiButton.addAction(for: .touchUpOutside, {
            Timer.scheduledTimer(withTimeInterval: 0.1, repeats: false, block: {_ in
                uiButton.alpha = 1
            })
        })
        
        return uiButton
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupSubviews()
        setupConstraints()
    }
    
    private func setupSubviews() {
        self.addSubview(popupView)
        addPopupViewStrokes()
        popupView.addSubview(warningLabel)
        popupView.addSubview(warningIcon)
        popupView.addSubview(scrollView)
        scrollView.addSubview(contentStack)
        popupView.addSubview(notAcceptButton)
        popupView.addSubview(acceptButton)
    }
    
    private func addPopupViewStrokes() {
        let topStroke = UIView()
        topStroke.backgroundColor = .tertiarySystemFill
        topStroke.translatesAutoresizingMaskIntoConstraints = false
        let bottomStroke = UIView()
        bottomStroke.backgroundColor = .tertiarySystemFill
        bottomStroke.translatesAutoresizingMaskIntoConstraints = false
        let middleStroke = UIView()
        middleStroke.backgroundColor = .tertiarySystemFill
        middleStroke.translatesAutoresizingMaskIntoConstraints = false
        
        popupView.addSubview(topStroke)
        popupView.addSubview(bottomStroke)
        popupView.addSubview(middleStroke)
        
        let topStrokeConstraints: [NSLayoutConstraint] = [
            topStroke.leadingAnchor.constraint(equalTo: popupView.leadingAnchor, constant: 4),
            topStroke.trailingAnchor.constraint(equalTo: popupView.trailingAnchor, constant: -4),
            topStroke.topAnchor.constraint(equalTo: popupView.topAnchor, constant: 60),
            topStroke.heightAnchor.constraint(equalToConstant: 2)
        ]
        NSLayoutConstraint.activate(topStrokeConstraints)
        
        let bottomStrokeConstraints: [NSLayoutConstraint] = [
            bottomStroke.leadingAnchor.constraint(equalTo: popupView.leadingAnchor, constant: 4),
            bottomStroke.trailingAnchor.constraint(equalTo: popupView.trailingAnchor, constant: -4),
            bottomStroke.bottomAnchor.constraint(equalTo: popupView.bottomAnchor, constant: -62),
            bottomStroke.heightAnchor.constraint(equalToConstant: 2)
        ]
        NSLayoutConstraint.activate(bottomStrokeConstraints)
        
        let middleStrokeConstraints: [NSLayoutConstraint] = [
            middleStroke.topAnchor.constraint(equalTo: bottomStroke.bottomAnchor),
            middleStroke.bottomAnchor.constraint(equalTo: popupView.bottomAnchor, constant: -4),
            middleStroke.centerXAnchor.constraint(equalTo: popupView.centerXAnchor),
            middleStroke.widthAnchor.constraint(equalToConstant: 2)
        ]
        NSLayoutConstraint.activate(middleStrokeConstraints)
    }
    
    private func setupConstraints() {
        setupPopupViewConstraints()
        setupWarningLabelConstraints()
        setupWarningIconConstraints()
        setupScrollViewConstraints()
        setupNotAcceptButtonConstraints()
        setupAcceptButtonConstraints()
    }
    
    private func setupPopupViewConstraints() {
        // A altura acompanha o conteúdo; em telas pequenas o texto rola.
        let fitContent = popupView.heightAnchor.constraint(equalTo: contentStack.heightAnchor, constant: 66 + 68 + 30)
        fitContent.priority = .defaultHigh
        let popupViewConstraints: [NSLayoutConstraint] = [
            popupView.centerXAnchor.constraint(equalTo: self.centerXAnchor),
            popupView.centerYAnchor.constraint(equalTo: self.safeAreaLayoutGuide.centerYAnchor),
            popupView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 20),
            popupView.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -20),
            popupView.topAnchor.constraint(greaterThanOrEqualTo: self.safeAreaLayoutGuide.topAnchor, constant: 12),
            popupView.bottomAnchor.constraint(lessThanOrEqualTo: self.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            fitContent
        ]
        NSLayoutConstraint.activate(popupViewConstraints)
    }
    
    private func setupWarningLabelConstraints() {
        let warningLabelConstraints: [NSLayoutConstraint] = [
            warningLabel.leadingAnchor.constraint(equalTo: popupView.leadingAnchor, constant: 13),
            warningLabel.topAnchor.constraint(equalTo: popupView.topAnchor, constant: 15),
        ]
        NSLayoutConstraint.activate(warningLabelConstraints)
    }
    
    private func setupWarningIconConstraints() {
        let warningIconConstraints: [NSLayoutConstraint] = [
            warningIcon.trailingAnchor.constraint(equalTo: popupView.trailingAnchor, constant: -13),
            warningIcon.topAnchor.constraint(equalTo: popupView.topAnchor, constant: 15),
        ]
        NSLayoutConstraint.activate(warningIconConstraints)
    }
    
    private func setupScrollViewConstraints() {
        let scrollViewConstraints: [NSLayoutConstraint] = [
            scrollView.topAnchor.constraint(equalTo: popupView.topAnchor, constant: 66),
            scrollView.bottomAnchor.constraint(equalTo: popupView.bottomAnchor, constant: -68),
            scrollView.leadingAnchor.constraint(equalTo: popupView.leadingAnchor, constant: 13),
            scrollView.trailingAnchor.constraint(equalTo: popupView.trailingAnchor, constant: -13),
            
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 15),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -15),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
        ]
        NSLayoutConstraint.activate(scrollViewConstraints)
    }
    
    private func setupNotAcceptButtonConstraints() {
        let notAcceptButtonConstraints: [NSLayoutConstraint] = [
            notAcceptButton.leadingAnchor.constraint(equalTo: popupView.leadingAnchor, constant: 48),
            notAcceptButton.bottomAnchor.constraint(equalTo: popupView.bottomAnchor, constant: -18)
        ]
        NSLayoutConstraint.activate(notAcceptButtonConstraints)
    }
    
    private func setupAcceptButtonConstraints() {
        let acceptButtonConstraints: [NSLayoutConstraint] = [
            acceptButton.trailingAnchor.constraint(equalTo: popupView.trailingAnchor, constant: -14),
            acceptButton.bottomAnchor.constraint(equalTo: popupView.bottomAnchor, constant: -18)
        ]
        NSLayoutConstraint.activate(acceptButtonConstraints)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
