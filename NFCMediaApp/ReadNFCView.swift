//
//  ReadNFCView.swift
//  NFCMediaApp
//
//  Created by 杨申 on 2025/9/9.
//

import SwiftUI
import AVFoundation
import AVKit

struct ReadNFCView: View {
    @EnvironmentObject var nfcManager: NFCManager
    @EnvironmentObject var mediaRecordManager: MediaRecordManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var currentRecord: MediaRecord?
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var isReading = false
    @State private var showingHistory = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if let record = currentRecord {
                    // 显示找到的记录
                    MediaRecordDetailView(record: record)
                } else {
                    // 显示读取界面
                    VStack(spacing: 30) {
                        Image(systemName: "wave.3.right")
                            .font(.system(size: 80))
                            .foregroundColor(.green)
                        
                        Text("准备读取NFC标签")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("将iPhone靠近NFC标签以读取内容")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Button(action: startReading) {
                            HStack {
                                if isReading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.8)
                                }
                                Text(isReading ? "正在读取..." : "开始读取")
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .cornerRadius(12)
                        }
                        .disabled(isReading)
                        .padding(.horizontal, 40)
                    }
                    .padding(.top, 100)
                }
                
                Spacer()
            }
            .navigationTitle("读取NFC")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingHistory = true }) {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                }
            }
        }
        .onReceive(nfcManager.$lastReadMessage) { message in
            if !message.isEmpty {
                handleNFCMessage(message)
            }
        }
        .onReceive(nfcManager.$errorMessage) { error in
            if !error.isEmpty {
                alertMessage = error
                showingAlert = true
                isReading = false
            }
        }
        .alert("提示", isPresented: $showingAlert) {
            Button("确定") { }
        } message: {
            Text(alertMessage)
        }
        .sheet(isPresented: $showingHistory) {
            ScanHistoryView()
        }
    }
    
    private func startReading() {
        // 清空之前的结果
        currentRecord = nil
        nfcManager.lastReadMessage = ""
        nfcManager.errorMessage = ""
        
        isReading = true
        nfcManager.startReading()
    }
    
    private func handleNFCMessage(_ message: String) {
        isReading = false
        
        // 尝试查找对应的媒体记录
        if let record = mediaRecordManager.getRecord(by: message) {
            currentRecord = record
        } else {
            alertMessage = "未找到对应的媒体记录"
            showingAlert = true
        }
    }
}

// MARK: - 媒体记录详情视图
struct MediaRecordDetailView: View {
    let record: MediaRecord
    @EnvironmentObject var nfcManager: NFCManager
    @State private var showingImageFullscreen = false
    @State private var selectedImageIndex = 0
    @State private var audioPlayer: AVAudioPlayer?
    @State private var isPlaying = false
    @State private var isRescanning = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 标题
                Text(record.title)
                    .font(.title)
                    .fontWeight(.bold)
                    .padding(.horizontal)
                
                // 创建时间和重新扫描按钮
                HStack {
                    Text("创建时间: \(record.createdAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Button(action: rescanNFC) {
                        HStack {
                            if isRescanning {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                                    .scaleEffect(0.8)
                            }
                            Text(isRescanning ? "扫描中..." : "重新扫描")
                        }
                        .font(.caption)
                        .foregroundColor(.blue)
                    }
                    .disabled(isRescanning)
                }
                .padding(.horizontal)
                
                // 文字内容
                if let textContent = record.textContent, !textContent.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("文字内容")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        Text(textContent)
                            .padding()
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(8)
                            .padding(.horizontal)
                    }
                }
                
                // 音频内容
                if let audioURL = record.audioURL {
                    AudioPlayerView(audioURL: audioURL)
                        .padding(.horizontal)
                }
                
                // 视频内容
                if let videoURL = record.videoURL {
                    VideoPlayerView(videoURL: videoURL)
                        .padding(.horizontal)
                }
                
                // 图片内容
                if !record.imageURLs.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("照片 (\(record.imageURLs.count) 张)")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                            ForEach(Array(record.imageURLs.enumerated()), id: \.offset) { index, imageURL in
                                Button(action: {
                                    selectedImageIndex = index
                                    showingImageFullscreen = true
                                }) {
                                    AsyncImage(url: imageURL) { image in
                                        image
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                    } placeholder: {
                                        Rectangle()
                                            .fill(Color.gray.opacity(0.3))
                                    }
                                    .frame(height: 100)
                                    .clipped()
                                    .cornerRadius(8)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
        }
        .sheet(isPresented: $showingImageFullscreen) {
            ImageFullscreenView(imageURLs: record.imageURLs, selectedIndex: $selectedImageIndex)
        }
    }
    
    private func rescanNFC() {
        isRescanning = true
        nfcManager.lastReadMessage = ""
        nfcManager.errorMessage = ""
        nfcManager.startReading()
        
        // 监听扫描结果
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            if !nfcManager.isScanning {
                isRescanning = false
            }
        }
    }
}

// MARK: - 音频播放器视图
struct AudioPlayerView: View {
    let audioURL: URL
    @State private var audioPlayer: AVAudioPlayer?
    @State private var isPlaying = false
    @State private var currentTime: TimeInterval = 0
    @State private var duration: TimeInterval = 0
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("音频内容")
                .font(.headline)
            
            HStack {
                Button(action: togglePlayback) {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("音频文件")
                        .font(.subheadline)
                    
                    if duration > 0 {
                        Text("\(formatTime(currentTime)) / \(formatTime(duration))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
        }
        .onAppear {
            setupAudioPlayer()
        }
        .onDisappear {
            audioPlayer?.stop()
        }
    }
    
    private func setupAudioPlayer() {
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: audioURL)
            audioPlayer?.delegate = AudioPlayerDelegate(
                onPlaybackFinished: {
                    isPlaying = false
                }
            )
            duration = audioPlayer?.duration ?? 0
        } catch {
            print("音频播放器设置失败: \(error)")
        }
    }
    
    private func togglePlayback() {
        guard let player = audioPlayer else { return }
        
        if isPlaying {
            player.pause()
        } else {
            player.play()
        }
        isPlaying.toggle()
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

// MARK: - 视频播放器视图
struct VideoPlayerView: View {
    let videoURL: URL
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("视频内容")
                .font(.headline)
            
            VideoPlayer(player: AVPlayer(url: videoURL))
                .frame(height: 200)
                .cornerRadius(8)
        }
    }
}

// MARK: - 图片全屏视图
struct ImageFullscreenView: View {
    let imageURLs: [URL]
    @Binding var selectedIndex: Int
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            TabView(selection: $selectedIndex) {
                ForEach(Array(imageURLs.enumerated()), id: \.offset) { index, imageURL in
                    AsyncImage(url: imageURL) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                    } placeholder: {
                        ProgressView()
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .always))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 扫描历史记录视图
struct ScanHistoryView: View {
    @EnvironmentObject var nfcManager: NFCManager
    @EnvironmentObject var mediaRecordManager: MediaRecordManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            List {
                if nfcManager.scanHistory.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        
                        Text("暂无扫描历史")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("扫描NFC标签后，历史记录将显示在这里")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 50)
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(Array(nfcManager.scanHistory.enumerated()), id: \.offset) { index, message in
                        HistoryItemView(message: message, index: index)
                    }
                }
            }
            .navigationTitle("扫描历史")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !nfcManager.scanHistory.isEmpty {
                        Button("清空") {
                            nfcManager.clearHistory()
                        }
                        .foregroundColor(.red)
                    }
                }
            }
        }
    }
}

// MARK: - 历史记录项视图
struct HistoryItemView: View {
    let message: String
    let index: Int
    @EnvironmentObject var mediaRecordManager: MediaRecordManager
    @State private var record: MediaRecord?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("#\(index + 1)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(4)
                
                Spacer()
                
                Text("扫描时间")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Text(message)
                .font(.body)
                .lineLimit(2)
            
            if let record = record {
                Text(record.title)
                    .font(.caption)
                    .foregroundColor(.blue)
            } else {
                Text("未找到对应记录")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
        .padding(.vertical, 4)
        .onAppear {
            record = mediaRecordManager.getRecord(by: message)
        }
    }
}

// MARK: - 音频播放器代理
class AudioPlayerDelegate: NSObject, AVAudioPlayerDelegate {
    let onPlaybackFinished: () -> Void
    
    init(onPlaybackFinished: @escaping () -> Void) {
        self.onPlaybackFinished = onPlaybackFinished
    }
    
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        onPlaybackFinished()
    }
}
