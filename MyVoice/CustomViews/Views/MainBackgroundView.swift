//
//  MainBackgroundView.swift
//  MyVoice
//
//  Created by Tobiasz Dobrowolski on 15/12/2026.
//

import UIKit

/// Warm backdrop behind the top of the main screen: a faint orange gradient, strongest on the right,
/// that fades into the screen background at its bottom edge.
@available(iOS 26.0, *)
final class MainBackgroundView: UIView {
    /// Fixed rather than a fraction of the view's height: the view shrinks while the main screen scrolls,
    /// and a proportional fade would get squeezed into a hard-looking line under the navigation bar.
    static let fadeHeight: CGFloat = 128.0

    private let horizontalGradientView = GradientView()
    private let bottomFadeView = GradientView()

    override init(frame: CGRect) {
        super.init(frame: frame)

        setupLayout()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)

        setupLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        horizontalGradientView.frame = bounds

        let fadeHeight = min(Self.fadeHeight, bounds.height)
        bottomFadeView.frame = CGRect(
            x: .zero,
            y: bounds.height - fadeHeight,
            width: bounds.width,
            height: fadeHeight
        )
    }

    private func setupLayout() {
        isUserInteractionEnabled = false
        backgroundColor = .background

        horizontalGradientView.alpha = 0.2
        horizontalGradientView.gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.5)
        horizontalGradientView.gradientLayer.endPoint = CGPoint(x: 1.0, y: 0.5)
        addSubview(horizontalGradientView)
        addSubview(bottomFadeView)

        updateGradientColors()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, _: UITraitCollection) in
            self.updateGradientColors()
        }
    }

    /// Gradient layers take CGColors, which don't follow light and dark mode on their own.
    private func updateGradientColors() {
        let background = (UIColor.background ?? .systemBackground).resolvedColor(with: traitCollection)
        let orangeLight = (UIColor.orangeLight ?? .orange).resolvedColor(with: traitCollection)
        let orangeMain = (UIColor.orangeMain ?? .orange).resolvedColor(with: traitCollection)

        horizontalGradientView.gradientLayer.colors = [orangeLight.cgColor, orangeMain.cgColor]
        // A transparent background colour rather than .clear, which would fade through grey.
        bottomFadeView.gradientLayer.colors = [
            background.withAlphaComponent(0.0).cgColor,
            background.cgColor
        ]
    }
}

/// Backed by a gradient layer, so it resizes with the view without implicit layer animations.
private final class GradientView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    var gradientLayer: CAGradientLayer {
        // Always a CAGradientLayer: layerClass says so.
        layer as! CAGradientLayer
    }
}
