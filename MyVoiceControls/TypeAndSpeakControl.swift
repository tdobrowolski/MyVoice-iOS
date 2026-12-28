//
//  TypeAndSpeakControl.swift
//  MyVoiceControls
//
//  Created by Tobiasz Dobrowolski on 28/12/2026.
//

import SwiftUI
import WidgetKit

/// The intent belongs to both the app and this extension. The system requires that to open the app from a control.
struct TypeAndSpeakControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.infinity.MyVoiceApp.Controls.TypeAndSpeak") {
            ControlWidgetButton(action: TypeAndSpeakIntent()) {
                Label("Type & Speak", systemImage: "text.bubble.fill")
            }
        }
        .displayName("Type & Speak")
        .description("Opens MyVoice with the keyboard ready.")
    }
}
