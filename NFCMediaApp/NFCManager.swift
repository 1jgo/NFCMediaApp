//
//  NFCManager.swift
//  NFCMediaApp
//
//  Created by 杨申 on 2025/9/9.
//

import Foundation
import CoreNFC
import SwiftUI

class NFCManager: NSObject, ObservableObject {
    @Published var isScanning = false
    @Published var lastReadMessage: String = ""
    @Published var errorMessage: String = ""
    @Published var scanHistory: [String] = []
    
    private var session: NFCNDEFReaderSession?
    private var writeSession: NFCNDEFReaderSession?
    private var messageToWrite: NFCNDEFMessage?
    
    override init() {
        super.init()
    }
    
    // MARK: - NFC Reading
    func startReading() {
        guard NFCNDEFReaderSession.readingAvailable else {
            DispatchQueue.main.async {
                self.errorMessage = "NFC读取不可用，请确保设备支持NFC功能"
            }
            return
        }
        
        session = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: true)
        session?.alertMessage = "将iPhone靠近NFC标签"
        session?.begin()
        isScanning = true
    }
    
    // MARK: - NFC Writing
    func startWriting(message: String) {
        guard NFCNDEFReaderSession.readingAvailable else {
            DispatchQueue.main.async {
                self.errorMessage = "NFC写入不可用，请确保设备支持NFC功能"
            }
            return
        }
        
        // 创建NDEF消息
        let payload = message.data(using: .utf8) ?? Data()
        let record = NFCNDEFPayload(format: .nfcWellKnown, type: "T".data(using: .utf8)!, identifier: Data(), payload: payload)
        messageToWrite = NFCNDEFMessage(records: [record])
        
        writeSession = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
        writeSession?.alertMessage = "将iPhone靠近NFC标签进行写入"
        writeSession?.begin()
        isScanning = true
    }
    
    func stopSession() {
        session?.invalidate()
        writeSession?.invalidate()
        session = nil
        writeSession = nil
        isScanning = false
    }
    
    func addToHistory(_ message: String) {
        if !message.isEmpty && !scanHistory.contains(message) {
            scanHistory.insert(message, at: 0) // 最新的记录放在前面
            // 限制历史记录数量，最多保存20条
            if scanHistory.count > 20 {
                scanHistory = Array(scanHistory.prefix(20))
            }
        }
    }
    
    func clearHistory() {
        scanHistory.removeAll()
    }
}

// MARK: - NFCNDEFReaderSessionDelegate
extension NFCManager: NFCNDEFReaderSessionDelegate {
    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        DispatchQueue.main.async {
            self.isScanning = false
            if let nfcError = error as? NFCReaderError {
                switch nfcError.code {
                case .readerSessionInvalidationErrorUserCanceled:
                    self.errorMessage = "用户取消了操作"
                case .readerSessionInvalidationErrorSessionTimeout:
                    self.errorMessage = "会话超时"
                case .readerSessionInvalidationErrorSessionTerminatedUnexpectedly:
                    self.errorMessage = "会话意外终止"
                case .readerSessionInvalidationErrorSystemIsBusy:
                    self.errorMessage = "系统繁忙"
                case .readerSessionInvalidationErrorFirstNDEFTagRead:
                    self.errorMessage = "第一个NDEF标签读取错误"
                default:
                    self.errorMessage = "NFC错误: \(nfcError.localizedDescription)"
                }
            } else {
                self.errorMessage = "未知错误: \(error.localizedDescription)"
            }
        }
    }
    
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        DispatchQueue.main.async {
            if let message = messages.first,
               let record = message.records.first,
               let payload = String(data: record.payload, encoding: .utf8) {
                self.lastReadMessage = payload
                self.addToHistory(payload) // 添加到历史记录
                self.errorMessage = ""
            } else {
                self.errorMessage = "无法读取NFC标签内容"
            }
            self.isScanning = false
        }
    }
    
    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        guard let tag = tags.first else { return }
        
        session.connect(to: tag) { error in
            if let error = error {
                DispatchQueue.main.async {
                    self.errorMessage = "连接标签失败: \(error.localizedDescription)"
                    self.isScanning = false
                }
                return
            }
            
            // 如果是写入会话
            if session === self.writeSession, let message = self.messageToWrite {
                tag.writeNDEF(message) { error in
                    DispatchQueue.main.async {
                        if let error = error {
                            self.errorMessage = "写入失败: \(error.localizedDescription)"
                        } else {
                            self.errorMessage = ""
                            session.alertMessage = "写入成功！"
                        }
                        self.isScanning = false
                        session.invalidate()
                    }
                }
            } else {
                // 读取标签
                tag.readNDEF { message, error in
                    DispatchQueue.main.async {
                        if let error = error {
                            self.errorMessage = "读取失败: \(error.localizedDescription)"
                        } else if let message = message,
                                  let record = message.records.first,
                                  let payload = String(data: record.payload, encoding: .utf8) {
                            self.lastReadMessage = payload
                            self.addToHistory(payload) // 添加到历史记录
                            self.errorMessage = ""
                        } else {
                            self.errorMessage = "无法读取标签内容"
                        }
                        self.isScanning = false
                        session.invalidate()
                    }
                }
            }
        }
    }
}
