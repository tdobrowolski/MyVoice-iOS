//
//  MyVoiceShortcuts.swift
//  MyVoice
//
//  Created by Tobiasz Dobrowolski on 28/12/2026.
//

import AppIntents

@available(iOS 18.0, *)
struct MyVoiceShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: TypeAndSpeakIntent(),
            phrases: [
                "Type in \(.applicationName)",
                "Type and speak with \(.applicationName)"
            ],
            shortTitle: "Type & Speak",
            systemImageName: "person.wave.2.fill"
        )
    }
}
