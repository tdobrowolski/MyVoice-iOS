//
//  TypeAndSpeakIntent.swift
//  MyVoice
//
//  Created by Tobiasz Dobrowolski on 28/12/2026.
//

import AppIntents

/// Opens the app with the keyboard ready. Nothing is stored, so a normal launch is never affected.
@available(iOS 18.0, *)
struct TypeAndSpeakIntent: AppIntent {
    static let title: LocalizedStringResource = "Type & Speak"
    static let description = IntentDescription("Opens MyVoice with the keyboard ready.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: .typeAndSpeakRequested, object: nil)

        return .result()
    }
}

extension Notification.Name {
    static let typeAndSpeakRequested = Notification.Name("typeAndSpeakRequested")
}
