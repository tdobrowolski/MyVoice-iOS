//
//  MainBackgroundView.swift
//  MyVoice
//
//  Created by Tobiasz Dobrowolski on 15/12/2026.
//

import SwiftUI

/// Faint orange gradient behind the top of the main screen that fades into the background at its bottom edge.
struct MainBackgroundView: View {
    private let background = Color.background ?? .white

    var body: some View {
        LinearGradient(
            colors: [.orangeLight ?? .orange, .orangeMain ?? .orange],
            startPoint: .leading,
            endPoint: .trailing
        )
        .opacity(0.2)
        .overlay(alignment: .bottom) {
            LinearGradient(
                colors: [background.opacity(0.0), background],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 128.0)
        }
        .background(background)
        .ignoresSafeArea()
    }
}
