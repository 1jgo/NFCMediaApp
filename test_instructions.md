# iPhone测试指南

## 🚀 快速开始

### 1. 连接设备
```bash
# 检查设备连接
xcrun devicectl list devices
```

### 2. 清理和构建
```bash
# 清理项目
xcodebuild clean -project NFCMediaApp.xcodeproj -scheme NFCMediaApp

# 构建项目
xcodebuild build -project NFCMediaApp.xcodeproj -scheme NFCMediaApp -destination 'platform=iOS,name=你的iPhone名称'
```

### 3. 安装到设备
```bash
# 安装到连接的iPhone
xcodebuild install -project NFCMediaApp.xcodeproj -scheme NFCMediaApp -destination 'platform=iOS,name=你的iPhone名称'
```

## 📱 在iPhone上测试

### 测试步骤
1. **启动应用** - 检查界面是否正常显示
2. **写入测试** - 点击"写入NFC标签"，添加一些内容
3. **NFC写入** - 将iPhone靠近NFC标签进行写入
4. **读取测试** - 点击"读取NFC标签"，将iPhone靠近已写入的标签
5. **内容验证** - 检查读取的内容是否正确显示

### 测试数据
- **文字**: "测试文字内容"
- **音频**: 录制一段简短音频
- **照片**: 拍摄或选择1-2张照片
- **视频**: 选择一段短视频（可选）

## 🔧 故障排除

### 常见问题
1. **应用无法启动**
   - 检查签名配置
   - 确保Bundle ID唯一

2. **NFC功能不可用**
   - 确保在真机上测试
   - 检查iPhone是否支持NFC

3. **媒体文件无法保存**
   - 检查存储权限
   - 确保有足够的存储空间

### 调试信息
在Xcode控制台中查看日志：
- 成功消息
- 错误信息
- NFC读写状态

## 📊 测试报告模板

### 设备信息
- iPhone型号: 
- iOS版本: 
- 测试时间: 

### 功能测试结果
- [ ] 应用启动
- [ ] 界面显示
- [ ] NFC写入
- [ ] NFC读取
- [ ] 音频录制
- [ ] 照片功能
- [ ] 视频功能
- [ ] 文字输入

### 问题记录
- 问题描述:
- 重现步骤:
- 解决方案:

## 🎯 下一步
测试完成后，可以：
1. 优化用户体验
2. 添加更多功能
3. 准备App Store发布
4. 收集用户反馈
