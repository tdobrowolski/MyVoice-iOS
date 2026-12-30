//
//  TypeAndSpeakIntent.swift
//  MyVoice
//
//  Created by Tobiasz Dobrowolski on 28/12/2026.
//

import AppIntents

@available(iOS 16.0, *)
struct TypeAndSpeakIntent: AppIntent {
    static let title: LocalizedStringResource = "Type & Speak"
    static let description = IntentDescription("Opens MyVoice with the keyboard ready.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        TypeAndSpeakRequest.isPending = true
        NotificationCenter.default.post(name: .typeAndSpeakRequested, object: nil)

        return .result()
    }
}

enum TypeAndSpeakRequest {
    static var isPending = false
}

extension Notification.Name {
    static let typeAndSpeakRequested = Notification.Name("typeAndSpeakRequested")
}
