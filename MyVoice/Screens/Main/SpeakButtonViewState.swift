//
//  SpeakButtonViewState.swift
//  MyVoice
//
//  Created by Tobiasz Dobrowolski on 31/08/2025.
//

import SwiftUI

// This allows to connect RxSwift, SwiftUI and UIKit together
// The right choice is to store this type of data in ViewModel
// This should be achieved by rewriting the MainViewController with SwiftUI + Combine in the future
class SpeakButtonViewState: ObservableObject {
    @Published var isSpeaking = false
    @Published var systemVolumeState: SystemVolumeState = .mediumVolume
    @Published private(set) var isPhraseSaved = false

    private var phraseSavedResetTask: Task<Void, Never>?

    /// Shows the saved state for a second. Calling it again restarts that second,
    /// so fast taps keep the state on and it goes back only once, after the last tap.
    func confirmPhraseSaved() {
        isPhraseSaved = true

        phraseSavedResetTask?.cancel()
        phraseSavedResetTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 1_000_000_000)

            guard Task.isCancelled == false else { return }

            self?.isPhraseSaved = false
        }
    }
}
