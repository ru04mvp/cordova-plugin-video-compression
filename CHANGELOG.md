# 更新日誌

所有重要的變更都會記錄在此檔案中。

格式基於 [Keep a Changelog](https://keepachangelog.com/zh-TW/1.0.0/)，
並且此專案遵循 [語意化版本](https://semver.org/spec/v2.0.0.html)。

## [1.0.0] - 2025-01-XX

### 新增

- 初始版本發布
- 支援 Android 和 iOS 平台
- 實作基本影片壓縮功能
- 支援即時進度回調
- 支援檔案大小檢查
- 支援影片資訊獲取
- 支援壓縮任務取消
- 支援臨時檔案清理
- 提供完整的 JavaScript API
- 支援自定義壓縮選項（品質、解析度、檔案大小限制）
- 自動檔案路徑管理
- 完善的錯誤處理機制

### 技術特色

- Android 使用 Media3 Transformer 進行壓縮
- iOS 使用 AVFoundation 進行壓縮
- 支援 H.264 編碼格式
- 自動計算最佳壓縮參數
- 異步處理，不阻塞 UI
- 記憶體優化設計

### 文件

- 完整的 README 文件
- API 參考文件
- 使用範例
- 故障排除指南
