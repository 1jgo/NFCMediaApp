//
//  ContentView.swift
//  NFCMediaApp
//
//  Created by 杨申 on 2025/9/9.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var nfcManager: NFCManager
    @EnvironmentObject var mediaRecordManager: MediaRecordManager
    @State private var showingWriteView = false
    @State private var showingReadView = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                // 应用标题
                VStack(spacing: 10) {
                    Image(systemName: "wave.3.right")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    
                    Text("NFC媒体记录")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("轻触NFC标签，记录和分享您的媒体内容")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 50)
                
                Spacer()
                
                // 主要功能按钮
                VStack(spacing: 20) {
                    // 写入NFC按钮
                    Button(action: {
                        showingWriteView = true
                    }) {
                        HStack {
                            Image(systemName: "square.and.pencil")
                                .font(.title2)
                            Text("写入NFC标签")
                                .font(.headline)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(12)
                    }
                    
                    // 读取NFC按钮
                    Button(action: {
                        showingReadView = true
                    }) {
                        HStack {
                            Image(systemName: "doc.text.magnifyingglass")
                                .font(.title2)
                            Text("读取NFC标签")
                                .font(.headline)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .cornerRadius(12)
                    }
                }
                .padding(.horizontal, 40)
                
                Spacer()
                
                // 记录统计
                VStack(spacing: 10) {
                    Text("已保存记录")
                        .font(.headline)
                    Text("\(mediaRecordManager.records.count) 条")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                }
                .padding(.bottom, 50)
            }
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showingWriteView) {
            WriteNFCView()
        }
        .sheet(isPresented: $showingReadView) {
            ReadNFCView()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(NFCManager())
        .environmentObject(MediaRecordManager())
        .environmentObject(MediaCaptureManager())
}
