//
//  FullScreenMessageView.swift
//  Contato
//
//  Tela cheia reutilizável: ícone, título, texto e até dois botões.
//  Usada para aviso recusado, permissões negadas, erros e fim da experiência.
//

import UIKit

class FullScreenMessageView: UIView {
    struct Content {
        var symbolName: String
        var title: String
        var message: String
        /// Linhas extras exibidas abaixo do texto (ex.: lista de permissões).
        var details: [String] = []
        var primaryTitle: String
        var secondaryTitle: String?
    }
    
    var onPrimary: (() -> Void)?
    var onSecondary: (() -> Void)?
    
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let detailsLabel = UILabel()
    private let primaryButton = UIButton(type: .system)
    private let secondaryButton = UIButton(type: .system)
    
    init(content: Content) {
        super.init(frame: .zero)
        backgroundColor = UIColor(red: 0.03, green: 0.02, blue: 0.04, alpha: 1)
        setupViews()
        configure(with: content)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(with content: Content) {
        let config = UIImage.SymbolConfiguration(pointSize: 44, weight: .regular)
        iconView.image = UIImage(systemName: content.symbolName, withConfiguration: config)
        titleLabel.text = content.title
        messageLabel.text = content.message
        detailsLabel.text = content.details.map { "• \($0)" }.joined(separator: "\n")
        detailsLabel.isHidden = content.details.isEmpty
        primaryButton.setTitle(content.primaryTitle, for: .normal)
        secondaryButton.setTitle(content.secondaryTitle, for: .normal)
        secondaryButton.isHidden = content.secondaryTitle == nil
    }
    
    private func setupViews() {
        iconView.tintColor = .systemYellow
        iconView.contentMode = .scaleAspectFit
        
        titleLabel.font = .systemFont(ofSize: 26, weight: .bold)
        titleLabel.textColor = .white
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        
        messageLabel.font = .systemFont(ofSize: 16)
        messageLabel.textColor = .lightGray
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
        
        detailsLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        detailsLabel.textColor = .white
        detailsLabel.numberOfLines = 0
        
        var primaryConfig = UIButton.Configuration.filled()
        primaryConfig.baseBackgroundColor = .systemRed
        primaryConfig.baseForegroundColor = .white
        primaryConfig.cornerStyle = .capsule
        primaryConfig.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 28, bottom: 14, trailing: 28)
        primaryButton.configuration = primaryConfig
        primaryButton.addAction(UIAction { [weak self] _ in self?.onPrimary?() }, for: .touchUpInside)
        
        secondaryButton.titleLabel?.font = .systemFont(ofSize: 16)
        secondaryButton.addAction(UIAction { [weak self] _ in self?.onSecondary?() }, for: .touchUpInside)
        
        let stack = UIStackView(arrangedSubviews: [
            iconView, titleLabel, messageLabel, detailsLabel, primaryButton, secondaryButton
        ])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.setCustomSpacing(28, after: detailsLabel)
        stack.setCustomSpacing(28, after: messageLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        
        let guide = safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: guide.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -28),
            stack.topAnchor.constraint(greaterThanOrEqualTo: guide.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: guide.bottomAnchor, constant: -20),
            detailsLabel.leadingAnchor.constraint(equalTo: stack.leadingAnchor),
            detailsLabel.trailingAnchor.constraint(equalTo: stack.trailingAnchor),
        ])
    }
}
