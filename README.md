# Cordova Video Compression Plugin

一個功能完整的 Cordova 影片壓縮插件，支援 Android 和 iOS 平台，提供即時進度回調和靈活的壓縮選項。

## 功能特色

- ✅ **跨平台支援**：同時支援 Android 和 iOS
- ✅ **即時進度回調**：提供壓縮進度的即時更新
- ✅ **靈活壓縮選項**：支援自定義品質、解析度、檔案大小限制
- ✅ **自動檔案管理**：自動生成壓縮後檔案路徑
- ✅ **錯誤處理**：完善的錯誤處理和狀態管理
- ✅ **取消功能**：支援取消正在進行的壓縮任務
- ✅ **檔案清理**：提供臨時檔案清理功能

## 安裝

### 方法 1：從本地路徑安裝

```bash
cordova plugin add /path/to/cordova-plugin-video-compression
```

### 方法 2：從 Git 倉庫安裝

```bash
cordova plugin add https://github.com/chatisfy/cordova-plugin-video-compression.git
```

## 使用方法

### 基本用法

```javascript
// 壓縮影片
VideoCompression.compressVideo(
  inputPath, // 輸入影片路徑
  {
    // 壓縮選項
    maxSizeMB: 10, // 最大檔案大小 (MB)
    quality: 0.8, // 壓縮品質 (0.1-1.0)
    width: 0, // 輸出寬度 (0 = 自動計算)
    height: 0, // 輸出高度 (0 = 自動計算)
  },
  function (progress) {
    // 進度回調
    console.log("壓縮進度: " + progress + "%");
  },
  function (result) {
    // 成功回調
    console.log("壓縮成功:", result);
    // result.success: true/false
    // result.outputPath: 壓縮後檔案路徑
    // result.originalSize: 原始檔案大小 (MB)
    // result.compressedSize: 壓縮後檔案大小 (MB)
    // result.compressed: 是否進行了壓縮
  },
  function (error) {
    // 錯誤回調
    console.error("壓縮失敗:", error);
  }
);
```

### 檢查檔案大小

```javascript
VideoCompression.getFileSize(
  filePath,
  function (sizeMB) {
    console.log("檔案大小:", sizeMB, "MB");
  },
  function (error) {
    console.error("獲取檔案大小失敗:", error);
  }
);
```

### 獲取影片資訊

```javascript
VideoCompression.getVideoInfo(
  filePath,
  function (info) {
    console.log("影片資訊:", info);
    // info.width: 寬度
    // info.height: 高度
    // info.duration: 時長 (毫秒)
    // info.bitrate: 位元率
    // info.fileSize: 檔案大小 (bytes)
  },
  function (error) {
    console.error("獲取影片資訊失敗:", error);
  }
);
```

### 取消壓縮

```javascript
VideoCompression.cancelCompression(
  function () {
    console.log("壓縮已取消");
  },
  function (error) {
    console.error("取消壓縮失敗:", error);
  }
);
```

### 清理臨時檔案

```javascript
VideoCompression.cleanupTempFiles(
  filePath,
  function () {
    console.log("臨時檔案已清理");
  },
  function (error) {
    console.error("清理檔案失敗:", error);
  }
);
```

## 整合到現有專案

### 修改 main.js 中的壓縮邏輯

```javascript
// 替換現有的壓縮邏輯
compressVideo(file, originalURI, _fileName, _target, _runfunction) {
    console.log('--- 開始原生壓縮影片 ---');
    console.log('--> 原始檔案大小:', (file.size / 1024 / 1024).toFixed(2), 'MB');

    // 調用原生壓縮插件
    VideoCompression.compressVideo(
        originalURI,
        {
            maxSizeMB: 10,
            quality: 0.8
        },
        function(progress) {
            console.log('--> 壓縮進度:', progress + '%');
            // 可以在這裡更新 UI 進度條
        },
        function(result) {
            console.log('--> 壓縮成功:', result);
            if (result.success) {
                console.log('--> 壓縮後檔案路徑:', result.outputPath);
                console.log('--> 原始大小:', result.originalSize, 'MB');
                console.log('--> 壓縮後大小:', result.compressedSize, 'MB');
                console.log('--> 是否壓縮:', result.compressed);

                // 使用壓縮後的檔案進行上傳
                this.uploadMedia(result.outputPath, _fileName, _target, _runfunction);
            }
        }.bind(this),
        function(error) {
            console.error('--> 壓縮失敗:', error);
            this.common.naviteAlert('壓縮失敗', '影片壓縮失敗，請選擇較小的影片');
        }.bind(this)
    );
}
```

### 修改檔案大小檢查邏輯

```javascript
// 在檔案大小檢查中使用原生插件
if (window.resolveLocalFileSystemURL) {
  window.resolveLocalFileSystemURL(
    imageURI,
    function (fileEntry) {
      fileEntry.file(
        function (file) {
          const fileSizeMB = file.size / 1024 / 1024;
          console.log("--> 檔案大小:", fileSizeMB.toFixed(2), "MB");

          if (fileSizeMB > 10) {
            console.warn("--> 檔案大小超過 10MB，開始原生壓縮");
            this.common.naviteAlert(
              "檔案過大",
              `影片檔案大小為 ${fileSizeMB.toFixed(2)}MB，正在壓縮中...`
            );

            // 使用原生壓縮
            this.compressVideo(
              file,
              imageURI,
              _fileName,
              _target,
              _runfunction
            );
            return;
          } else {
            console.log("--> 檔案大小符合要求，繼續上傳");
            this.uploadMedia(imageURI, _fileName, _target, _runfunction);
          }
        }.bind(this),
        function (error) {
          console.error("--> 無法讀取檔案信息:", error);
        }
      );
    }.bind(this),
    function (error) {
      console.error("--> 檔案不存在或無法訪問:", error);
      this.common.naviteAlert("檔案錯誤", "無法找到或讀取影片檔案");
    }.bind(this)
  );
}
```

## API 參考

### compressVideo(inputPath, options, progressCallback, successCallback, errorCallback)

壓縮影片檔案。

**參數：**

- `inputPath` (string): 輸入影片檔案路徑
- `options` (object): 壓縮選項
  - `maxSizeMB` (number): 最大檔案大小 (MB)，預設 10
  - `quality` (number): 壓縮品質 (0.1-1.0)，預設 0.8
  - `width` (number): 輸出寬度，0 表示自動計算
  - `height` (number): 輸出高度，0 表示自動計算
- `progressCallback` (function): 進度回調函數，參數為進度百分比 (0-100)
- `successCallback` (function): 成功回調函數，參數為結果物件
- `errorCallback` (function): 錯誤回調函數，參數為錯誤訊息

**成功回調結果：**

```javascript
{
    success: true,
    outputPath: "/path/to/compressed/video.mp4",
    originalSize: 25.5,      // 原始檔案大小 (MB)
    compressedSize: 8.2,     // 壓縮後檔案大小 (MB)
    compressed: true         // 是否進行了壓縮
}
```

### getFileSize(filePath, successCallback, errorCallback)

獲取檔案大小。

**參數：**

- `filePath` (string): 檔案路徑
- `successCallback` (function): 成功回調函數，參數為檔案大小 (MB)
- `errorCallback` (function): 錯誤回調函數，參數為錯誤訊息

### getVideoInfo(filePath, successCallback, errorCallback)

獲取影片資訊。

**參數：**

- `filePath` (string): 影片檔案路徑
- `successCallback` (function): 成功回調函數，參數為影片資訊物件
- `errorCallback` (function): 錯誤回調函數，參數為錯誤訊息

**成功回調結果：**

```javascript
{
    width: 1920,        // 寬度
    height: 1080,       // 高度
    duration: 30000,    // 時長 (毫秒)
    bitrate: 5000000,   // 位元率
    fileSize: 25000000  // 檔案大小 (bytes)
}
```

### cancelCompression(successCallback, errorCallback)

取消正在進行的壓縮任務。

**參數：**

- `successCallback` (function): 成功回調函數
- `errorCallback` (function): 錯誤回調函數

### cleanupTempFiles(filePath, successCallback, errorCallback)

清理臨時檔案。

**參數：**

- `filePath` (string): 要清理的檔案路徑
- `successCallback` (function): 成功回調函數
- `errorCallback` (function): 錯誤回調函數

## 平台支援

### Android

- 最低 API 等級：21 (Android 5.0)
- 使用 Media3 Transformer 進行壓縮
- 支援 H.264 編碼

### iOS

- 最低版本：iOS 10.0
- 使用 AVFoundation 進行壓縮
- 支援 H.264 編碼

## 權限要求

### Android

```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
<uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />
```

### iOS

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>需要存取相簿來壓縮影片檔案</string>
```

## 注意事項

1. **檔案路徑**：確保輸入的檔案路徑是有效的，且應用程式有讀取權限
2. **記憶體使用**：大檔案壓縮時可能消耗較多記憶體，建議在背景執行緒中進行
3. **進度回調**：進度回調是異步的，可能不會完全同步
4. **檔案清理**：壓縮後的檔案會保存在 `compressed` 資料夾中，建議定期清理
5. **錯誤處理**：務必實作錯誤回調函數來處理可能的錯誤情況

## 故障排除

### 常見問題

**Q: 壓縮失敗，顯示權限錯誤**
A: 確保應用程式有讀取外部儲存的權限，並檢查檔案路徑是否正確。

**Q: 壓縮進度回調不工作**
A: 確保進度回調函數是有效的函數，並且在壓縮過程中保持活躍。

**Q: 壓縮後的檔案仍然很大**
A: 嘗試降低品質設定或調整目標解析度。

**Q: iOS 上壓縮失敗**
A: 檢查 iOS 版本是否支援，並確保有適當的權限。

## 授權

MIT License

## 貢獻

歡迎提交 Issue 和 Pull Request 來改善這個插件。

## 更新日誌

### v1.0.0

- 初始版本
- 支援 Android 和 iOS 平台
- 實作基本壓縮功能
- 支援進度回調
- 支援檔案大小檢查和影片資訊獲取
