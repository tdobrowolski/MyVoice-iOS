//
//  MainTextViewBackgroundView.swift
//  MyVoice
//
//  Created by Tobiasz Dobrowolski on 07/03/2021.
//

import UIKit

final class MainTextViewBackgroundView: UIView {
    required init?(coder: NSCoder) {
        super.init(coder: coder)

        setupLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        if #unavailable(iOS 26.0) {
            setupLegacyShadow()
        }
    }

    private func setupLayout() {
        layer.cornerRadius = System.cornerRadius

        if #available(iOS 26.0, *) {
            setupLiquidBackground()
        } else {
            backgroundColor = .whiteCustom
        }
    }

    @available(iOS 26.0, *)
    private func setupLiquidBackground() {
        backgroundColor = .clear

        let glassEffect = UIGlassEffect()
        glassEffect.tintColor = .whiteCustom
        glassEffect.isInteractive = true

        let liquidBackgroundView = UIVisualEffectView(effect: glassEffect)
        liquidBackgroundView.frame = bounds
        liquidBackgroundView.autoresizingMask = [.flexibleHeight, .flexibleWidth]
        liquidBackgroundView.cornerConfiguration = .corners(radius: .init(floatLiteral: System.cornerRadius))
        addSubview(liquidBackgroundView)
    }

    private func setupLegacyShadow() {
        switch traitCollection.userInterfaceStyle {
        case .light:
            applyShadow(color: .blueDark ?? .black, alpha: 0.1, y: 2.0, blur: 12.0, spread: -2.0)
        default:
            applyShadow(color: .blueDark ?? .black, alpha: 0.0, y: 2.0, blur: 12.0, spread: -2.0)
        }
    }
}
