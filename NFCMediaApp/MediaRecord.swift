//
//  MediaRecord.swift
//  NFCMediaApp
//
//  Created by 杨申 on 2025/9/9.
//

import Foundation
import SwiftUI
import AVFoundation

// MARK: - 媒体记录数据模型
struct MediaRecord: Identifiable, Codable {
    let id: UUID
    let nfcId: String
    let title: String
    let textContent: String?
    let audioURL: URL?
    let videoURL: URL?
    let imageURLs: [URL]
    let createdAt: Date
    let updatedAt: Date
    
    init(nfcId: String, title: String, textContent: String? = nil, audioURL: URL? = nil, videoURL: URL? = nil, imageURLs: [URL] = []) {
        self.id = UUID()
        self.nfcId = nfcId
        self.title = title
        self.textContent = textContent
        self.audioURL = audioURL
        self.videoURL = videoURL
        self.imageURLs = imageURLs
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

// MARK: - 媒体类型枚举
enum MediaType: String, CaseIterable {
    case text = "文字"
    case audio = "音频"
    case video = "视频"
    case photo = "照片"
    
    var icon: String {
        switch self {
        case .text: return "text.quote"
        case .audio: return "mic"
        case .video: return "video"
        case .photo: return "photo"
        }
    }
}

// MARK: - 媒体记录管理器
class MediaRecordManager: ObservableObject {
    @Published var records: [MediaRecord] = []
    private let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    
    init() {
        loadRecords()
    }
    
    // MARK: - 数据持久化
    private func saveRecords() {
        do {
            let data = try JSONEncoder().encode(records)
            let url = documentsDirectory.appendingPathComponent("media_records.json")
            try data.write(to: url)
        } catch {
            print("保存记录失败: \(error)")
        }
    }
    
    private func loadRecords() {
        let url = documentsDirectory.appendingPathComponent("media_records.json")
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        
        do {
            let data = try Data(contentsOf: url)
            records = try JSONDecoder().decode([MediaRecord].self, from: data)
        } catch {
            print("加载记录失败: \(error)")
        }
    }
    
    // MARK: - 记录管理
    func addRecord(_ record: MediaRecord) {
        records.append(record)
        saveRecords()
    }
    
    func updateRecord(_ record: MediaRecord) {
        if let index = records.firstIndex(where: { $0.id == record.id }) {
            var updatedRecord = record
            updatedRecord = MediaRecord(
                nfcId: record.nfcId,
                title: record.title,
                textContent: record.textContent,
                audioURL: record.audioURL,
                videoURL: record.videoURL,
                imageURLs: record.imageURLs
            )
            records[index] = updatedRecord
            saveRecords()
        }
    }
    
    func deleteRecord(_ record: MediaRecord) {
        // 删除关联的媒体文件
        if let audioURL = record.audioURL {
            try? FileManager.default.removeItem(at: audioURL)
        }
        if let videoURL = record.videoURL {
            try? FileManager.default.removeItem(at: videoURL)
        }
        for imageURL in record.imageURLs {
            try? FileManager.default.removeItem(at: imageURL)
        }
        
        records.removeAll { $0.id == record.id }
        saveRecords()
    }
    
    func getRecord(by nfcId: String) -> MediaRecord? {
        return records.first { $0.nfcId == nfcId }
    }
    
    // MARK: - 文件管理
    func saveAudioFile(from sourceURL: URL) -> URL? {
        let fileName = "audio_\(UUID().uuidString).m4a"
        let destinationURL = documentsDirectory.appendingPathComponent(fileName)
        
        do {
            try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
            return destinationURL
        } catch {
            print("保存音频文件失败: \(error)")
            return nil
        }
    }
    
    func saveVideoFile(from sourceURL: URL) -> URL? {
        let fileName = "video_\(UUID().uuidString).mp4"
        let destinationURL = documentsDirectory.appendingPathComponent(fileName)
        
        do {
            try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
            return destinationURL
        } catch {
            print("保存视频文件失败: \(error)")
            return nil
        }
    }
    
    func saveImageFile(from sourceURL: URL) -> URL? {
        let fileName = "image_\(UUID().uuidString).jpg"
        let destinationURL = documentsDirectory.appendingPathComponent(fileName)
        
        do {
            try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
            return destinationURL
        } catch {
            print("保存图片文件失败: \(error)")
            return nil
        }
    }
}
