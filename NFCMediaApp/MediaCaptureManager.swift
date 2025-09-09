//
//  MediaCaptureManager.swift
//  NFCMediaApp
//
//  Created by 杨申 on 2025/9/9.
//

import Foundation
import SwiftUI
import AVFoundation
import PhotosUI

class MediaCaptureManager: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var audioRecorder: AVAudioRecorder?
    @Published var audioURL: URL?
    @Published var selectedImages: [UIImage] = []
    @Published var selectedVideoURL: URL?
    @Published var textContent: String = ""
    
    private var audioSession: AVAudioSession = AVAudioSession.sharedInstance()
    
    override init() {
        super.init()
        setupAudioSession()
    }
    
    // MARK: - 音频录制
    private func setupAudioSession() {
        do {
            try audioSession.setCategory(.playAndRecord, mode: .default)
            try audioSession.setActive(true)
        } catch {
            print("音频会话设置失败: \(error)")
        }
    }
    
    func startAudioRecording() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioFilename = documentsPath.appendingPathComponent("recording_\(UUID().uuidString).m4a")
        
        let settings = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 2,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        do {
            audioRecorder = try AVAudioRecorder(url: audioFilename, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.record()
            isRecording = true
            audioURL = audioFilename
        } catch {
            print("音频录制启动失败: \(error)")
        }
    }
    
    func stopAudioRecording() {
        audioRecorder?.stop()
        isRecording = false
    }
    
    // MARK: - 图片选择
    func addImage(_ image: UIImage) {
        selectedImages.append(image)
    }
    
    func removeImage(at index: Int) {
        guard index < selectedImages.count else { return }
        selectedImages.remove(at: index)
    }
    
    func clearImages() {
        selectedImages.removeAll()
    }
    
    // MARK: - 视频选择
    func setVideoURL(_ url: URL) {
        selectedVideoURL = url
    }
    
    func clearVideo() {
        selectedVideoURL = nil
    }
    
    // MARK: - 文本内容
    func updateTextContent(_ text: String) {
        textContent = text
    }
    
    func clearTextContent() {
        textContent = ""
    }
    
    // MARK: - 清理所有数据
    func clearAllData() {
        stopAudioRecording()
        clearImages()
        clearVideo()
        clearTextContent()
        audioURL = nil
    }
}

// MARK: - AVAudioRecorderDelegate
extension MediaCaptureManager: AVAudioRecorderDelegate {
    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        if !flag {
            print("音频录制失败")
            audioURL = nil
        }
        isRecording = false
    }
}
