//
//  RadarView.swift
//  Contato
//
//  Radar mostrado quando o iPhone fica paralelo ao chão. O topo do radar é
//  para onde o topo do celular aponta; cada ponto é um fantasma.
//

import UIKit
import simd

final class RadarView: UIView {
    /// Alcance do radar em metros; fantasmas além disso ficam colados na borda.
    static let range: Float = 12

    /// Posição de cada fantasma relativa ao usuário, em metros: x = direita, y = frente.
    var blips: [SIMD2<Float>] = [] {
        didSet { setNeedsDisplay() }
    }

    private let color = UIColor(red: 0.30, green: 1.0, blue: 0.45, alpha: 1)
    private let startDate = Date()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        isAccessibilityElement = true
        accessibilityLabel = "Radar de presenças"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = min(bounds.width, bounds.height) * 0.42

        ctx.setFillColor(UIColor(white: 0, alpha: 0.78).cgColor)
        ctx.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))

        ctx.setStrokeColor(color.withAlphaComponent(0.45).cgColor)
        ctx.setLineWidth(1)
        for i in 1...3 {
            let r = radius * CGFloat(i) / 3
            ctx.strokeEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
        }
        ctx.move(to: CGPoint(x: center.x - radius, y: center.y)); ctx.addLine(to: CGPoint(x: center.x + radius, y: center.y))
        ctx.move(to: CGPoint(x: center.x, y: center.y - radius)); ctx.addLine(to: CGPoint(x: center.x, y: center.y + radius))
        ctx.strokePath()

        // Varredura: um leque que gira e se apaga atrás da linha.
        let time = Date().timeIntervalSince(startDate)
        let sweep = CGFloat(time * 1.6).truncatingRemainder(dividingBy: 2 * .pi)
        for step in 0..<18 {
            let a = sweep - CGFloat(step) * 0.05
            ctx.setStrokeColor(color.withAlphaComponent(0.5 * (1 - CGFloat(step) / 18)).cgColor)
            ctx.setLineWidth(2)
            ctx.move(to: center)
            ctx.addLine(to: CGPoint(x: center.x + sin(a) * radius, y: center.y - cos(a) * radius))
            ctx.strokePath()
        }

        // Fantasmas como num sonar: acendem quando a varredura passa por eles
        // e vão se apagando até a próxima passada.
        for blip in blips {
            let distance = simd_length(blip)
            let angle = CGFloat(atan2(blip.x, blip.y)) // 0 = frente, horário
            var sinceSweep = (sweep - angle).truncatingRemainder(dividingBy: 2 * .pi)
            if sinceSweep < 0 { sinceSweep += 2 * .pi }
            let fade = pow(max(0, 1 - sinceSweep / (2 * .pi)), 1.6)
            guard fade > 0.02 else { continue }

            let scale = CGFloat(min(distance, Self.range) / Self.range) * radius
            let direction = distance > 0.001 ? blip / distance : SIMD2<Float>(0, 0)
            let jitter = CGFloat(distance < 3 ? 2.5 : 0.8)
            let x = center.x + CGFloat(direction.x) * scale + CGFloat.random(in: -jitter...jitter)
            let y = center.y - CGFloat(direction.y) * scale + CGFloat.random(in: -jitter...jitter)
            let outOfRange = distance > Self.range
            let alpha = fade * (outOfRange ? 0.6 : 1)
            let size: CGFloat = outOfRange ? 6 : 10

            // Pulso logo após a varredura passar.
            if sinceSweep < 0.5 {
                let pulse = size + 22 * (sinceSweep / 0.5)
                ctx.setStrokeColor(UIColor(red: 1, green: 0.25, blue: 0.2, alpha: alpha * (1 - sinceSweep / 0.5)).cgColor)
                ctx.setLineWidth(1.5)
                ctx.strokeEllipse(in: CGRect(x: x - pulse / 2, y: y - pulse / 2, width: pulse, height: pulse))
            }
            ctx.setFillColor(UIColor(red: 1, green: 0.25, blue: 0.2, alpha: alpha).cgColor)
            ctx.fillEllipse(in: CGRect(x: x - size / 2, y: y - size / 2, width: size, height: size))
        }

        // Você: triângulo no centro apontando para cima.
        ctx.setFillColor(color.cgColor)
        ctx.move(to: CGPoint(x: center.x, y: center.y - 8))
        ctx.addLine(to: CGPoint(x: center.x - 6, y: center.y + 6))
        ctx.addLine(to: CGPoint(x: center.x + 6, y: center.y + 6))
        ctx.closePath()
        ctx.fillPath()
    }
}
