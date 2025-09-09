//
//  NFCMediaAppApp.swift
//  NFCMediaApp
//
//  Created by 杨申 on 2025/9/9.
//

import SwiftUI

@main
struct NFCMediaAppApp: App {
    @StateObject private var nfcManager = NFCManager()
    @StateObject private var mediaRecordManager = MediaRecordManager()
    @StateObject private var mediaCaptureManager = MediaCaptureManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(nfcManager)
                .environmentObject(mediaRecordManager)
                .environmentObject(mediaCaptureManager)
        }
    }
}
