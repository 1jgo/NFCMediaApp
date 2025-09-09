//
//  WriteNFCView.swift
//  NFCMediaApp
//
//  Created by 杨申 on 2025/9/9.
//

import SwiftUI
import PhotosUI
import AVFoundation

struct WriteNFCView: View {
    @EnvironmentObject var nfcManager: NFCManager
    @EnvironmentObject var mediaRecordManager: MediaRecordManager
    @EnvironmentObject var mediaCaptureManager: MediaCaptureManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var title = ""
    @State private var selectedMediaTypes: Set<MediaType> = []
    @State private var showingImagePicker = false
    @State private var showingVideoPicker = false
    @State private var showingCamera = false
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var isWriting = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // 标题输入
                    VStack(alignment: .leading, spacing: 8) {
                        Text("记录标题")
                            .font(.headline)
                        TextField("请输入记录标题", text: $title)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                    
                    // 媒体类型选择
                    VStack(alignment: .leading, spacing: 12) {
                        Text("选择媒体类型")
                            .font(.headline)
                        
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                            ForEach(MediaType.allCases, id: \.self) { mediaType in
                                MediaTypeCard(
                                    mediaType: mediaType,
                                    isSelected: selectedMediaTypes.contains(mediaType)
                                ) {
                                    toggleMediaType(mediaType)
                                }
                            }
                        }
                    }
                    
                    // 媒体内容区域
                    if !selectedMediaTypes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("媒体内容")
                                .font(.headline)
                            
                            // 文字内容
                            if selectedMediaTypes.contains(.text) {
                                TextContentSection()
                            }
                            
                            // 音频录制
                            if selectedMediaTypes.contains(.audio) {
                                AudioRecordingSection()
                            }
                            
                            // 照片选择
                            if selectedMediaTypes.contains(.photo) {
                                PhotoSelectionSection()
                            }
                            
                            // 视频选择
                            if selectedMediaTypes.contains(.video) {
                                VideoSelectionSection()
                            }
                        }
                    }
                    
                    // 写入按钮
                    Button(action: writeToNFC) {
                        HStack {
                            if isWriting {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            }
                            Text(isWriting ? "正在写入..." : "写入NFC标签")
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(canWrite ? Color.blue : Color.gray)
                        .cornerRadius(12)
                    }
                    .disabled(!canWrite || isWriting)
                }
                .padding()
            }
            .navigationTitle("写入NFC")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showingImagePicker) {
            ImagePicker(selectedImages: $mediaCaptureManager.selectedImages)
        }
        .sheet(isPresented: $showingVideoPicker) {
            VideoPicker(selectedVideoURL: $mediaCaptureManager.selectedVideoURL)
        }
        .sheet(isPresented: $showingCamera) {
            CameraView(selectedImages: $mediaCaptureManager.selectedImages)
        }
        .alert("提示", isPresented: $showingAlert) {
            Button("确定") { }
        } message: {
            Text(alertMessage)
        }
    }
    
    private var canWrite: Bool {
        !title.isEmpty && !selectedMediaTypes.isEmpty && hasContent
    }
    
    private var hasContent: Bool {
        if selectedMediaTypes.contains(.text) && !mediaCaptureManager.textContent.isEmpty {
            return true
        }
        if selectedMediaTypes.contains(.audio) && mediaCaptureManager.audioURL != nil {
            return true
        }
        if selectedMediaTypes.contains(.photo) && !mediaCaptureManager.selectedImages.isEmpty {
            return true
        }
        if selectedMediaTypes.contains(.video) && mediaCaptureManager.selectedVideoURL != nil {
            return true
        }
        return false
    }
    
    private func toggleMediaType(_ mediaType: MediaType) {
        if selectedMediaTypes.contains(mediaType) {
            selectedMediaTypes.remove(mediaType)
            // 清理对应的媒体内容
            switch mediaType {
            case .text:
                mediaCaptureManager.clearTextContent()
            case .audio:
                mediaCaptureManager.stopAudioRecording()
            case .photo:
                mediaCaptureManager.clearImages()
            case .video:
                mediaCaptureManager.clearVideo()
            }
        } else {
            selectedMediaTypes.insert(mediaType)
        }
    }
    
    private func writeToNFC() {
        guard canWrite else { return }
        
        // 生成唯一的NFC ID
        let nfcId = UUID().uuidString
        
        // 保存媒体文件
        var audioURL: URL?
        var videoURL: URL?
        var imageURLs: [URL] = []
        
        if let audio = mediaCaptureManager.audioURL {
            audioURL = mediaRecordManager.saveAudioFile(from: audio)
        }
        
        if let video = mediaCaptureManager.selectedVideoURL {
            videoURL = mediaRecordManager.saveVideoFile(from: video)
        }
        
        for image in mediaCaptureManager.selectedImages {
            if let imageData = image.jpegData(compressionQuality: 0.8) {
                let fileName = "image_\(UUID().uuidString).jpg"
                let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                let imageURL = documentsDirectory.appendingPathComponent(fileName)
                
                do {
                    try imageData.write(to: imageURL)
                    imageURLs.append(imageURL)
                } catch {
                    print("保存图片失败: \(error)")
                }
            }
        }
        
        // 创建媒体记录
        let record = MediaRecord(
            nfcId: nfcId,
            title: title,
            textContent: selectedMediaTypes.contains(.text) ? mediaCaptureManager.textContent : nil,
            audioURL: audioURL,
            videoURL: videoURL,
            imageURLs: imageURLs
        )
        
        // 保存记录
        mediaRecordManager.addRecord(record)
        
        // 写入NFC标签
        isWriting = true
        nfcManager.startWriting(message: nfcId)
        
        // 监听写入完成
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isWriting = false
            if nfcManager.errorMessage.isEmpty {
                alertMessage = "写入成功！"
                showingAlert = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    dismiss()
                }
            } else {
                alertMessage = nfcManager.errorMessage
                showingAlert = true
            }
        }
    }
}

// MARK: - 媒体类型卡片
struct MediaTypeCard: View {
    let mediaType: MediaType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: mediaType.icon)
                    .font(.title)
                    .foregroundColor(isSelected ? .white : .blue)
                
                Text(mediaType.rawValue)
                    .font(.caption)
                    .foregroundColor(isSelected ? .white : .primary)
            }
            .frame(height: 80)
            .frame(maxWidth: .infinity)
            .background(isSelected ? Color.blue : Color.gray.opacity(0.1))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.gray.opacity(0.3), lineWidth: 2)
            )
        }
    }
}

// MARK: - 文字内容区域
struct TextContentSection: View {
    @EnvironmentObject var mediaCaptureManager: MediaCaptureManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("文字内容")
                .font(.subheadline)
                .fontWeight(.medium)
            
            TextEditor(text: $mediaCaptureManager.textContent)
                .frame(height: 100)
                .padding(8)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
        }
    }
}

// MARK: - 音频录制区域
struct AudioRecordingSection: View {
    @EnvironmentObject var mediaCaptureManager: MediaCaptureManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("音频录制")
                .font(.subheadline)
                .fontWeight(.medium)
            
            HStack {
                Button(action: {
                    if mediaCaptureManager.isRecording {
                        mediaCaptureManager.stopAudioRecording()
                    } else {
                        mediaCaptureManager.startAudioRecording()
                    }
                }) {
                    HStack {
                        Image(systemName: mediaCaptureManager.isRecording ? "stop.fill" : "mic.fill")
                        Text(mediaCaptureManager.isRecording ? "停止录制" : "开始录制")
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(mediaCaptureManager.isRecording ? Color.red : Color.blue)
                    .cornerRadius(8)
                }
                
                if mediaCaptureManager.audioURL != nil {
                    Text("✓ 已录制")
                        .foregroundColor(.green)
                        .font(.caption)
                }
                
                Spacer()
            }
        }
    }
}

// MARK: - 照片选择区域
struct PhotoSelectionSection: View {
    @EnvironmentObject var mediaCaptureManager: MediaCaptureManager
    @State private var showingImagePicker = false
    @State private var showingCamera = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("照片选择")
                .font(.subheadline)
                .fontWeight(.medium)
            
            HStack {
                Button("选择照片") {
                    showingImagePicker = true
                }
                .foregroundColor(.blue)
                
                Button("拍照") {
                    showingCamera = true
                }
                .foregroundColor(.blue)
                
                Spacer()
                
                Text("\(mediaCaptureManager.selectedImages.count) 张")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if !mediaCaptureManager.selectedImages.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(mediaCaptureManager.selectedImages.enumerated()), id: \.offset) { index, image in
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 60, height: 60)
                                .clipped()
                                .cornerRadius(8)
                                .overlay(
                                    Button(action: {
                                        mediaCaptureManager.removeImage(at: index)
                                    }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.red)
                                            .background(Color.white)
                                            .clipShape(Circle())
                                    }
                                    .offset(x: 25, y: -25),
                                    alignment: .topTrailing
                                )
                        }
                    }
                    .padding(.horizontal, 4)
                }
            }
        }
        .sheet(isPresented: $showingImagePicker) {
            ImagePicker(selectedImages: $mediaCaptureManager.selectedImages)
        }
        .sheet(isPresented: $showingCamera) {
            CameraView(selectedImages: $mediaCaptureManager.selectedImages)
        }
    }
}

// MARK: - 视频选择区域
struct VideoSelectionSection: View {
    @EnvironmentObject var mediaCaptureManager: MediaCaptureManager
    @State private var showingVideoPicker = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("视频选择")
                .font(.subheadline)
                .fontWeight(.medium)
            
            HStack {
                Button("选择视频") {
                    showingVideoPicker = true
                }
                .foregroundColor(.blue)
                
                Spacer()
                
                if mediaCaptureManager.selectedVideoURL != nil {
                    Text("✓ 已选择")
                        .foregroundColor(.green)
                        .font(.caption)
                }
            }
        }
        .sheet(isPresented: $showingVideoPicker) {
            VideoPicker(selectedVideoURL: $mediaCaptureManager.selectedVideoURL)
        }
    }
}
