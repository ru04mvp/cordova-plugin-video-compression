var exec = require("cordova/exec");

var VideoCompression = {
    /**
     * 壓縮影片檔案
     * @param {string} inputPath - 輸入影片路徑
     * @param {Object} options - 壓縮選項
     * @param {number} options.maxSizeMB - 最大檔案大小 (MB)，預設 10
     * @param {number} options.quality - 壓縮品質 (0.1-1.0)，預設 0.8
     * @param {number} options.width - 輸出寬度，預設自動計算
     * @param {number} options.height - 輸出高度，預設自動計算
     * @param {function} progressCallback - 進度回調函數 (progress: number)
     * @param {function} successCallback - 成功回調函數 (result: Object)
     * @param {function} errorCallback - 錯誤回調函數 (error: string)
     */
    compressVideo: function (
        inputPath,
        options,
        progressCallback,
        successCallback,
        errorCallback
    ) {
        // 設定預設選項
        var defaultOptions = {
            maxSizeMB: 10,
            quality: 0.8,
            width: 0,
            height: 0
        };

        var finalOptions = Object.assign(defaultOptions, options || {});

        exec(
            successCallback,
            errorCallback,
            "VideoCompression",
            "compressVideo",
            [inputPath, finalOptions]
        );

        // 設定進度監聽
        if (progressCallback && typeof progressCallback === 'function') {
            exec(
                progressCallback,
                function (error) {
                    console.warn('VideoCompression progress callback error:', error);
                },
                "VideoCompression",
                "getProgress",
                []
            );
        }
    },

    /**
     * 檢查影片檔案大小
     * @param {string} filePath - 檔案路徑
     * @param {function} successCallback - 成功回調函數 (sizeMB: number)
     * @param {function} errorCallback - 錯誤回調函數 (error: string)
     */
    getFileSize: function (filePath, successCallback, errorCallback) {
        exec(successCallback, errorCallback, "VideoCompression", "getFileSize", [
            filePath,
        ]);
    },

    /**
     * 獲取影片資訊
     * @param {string} filePath - 檔案路徑
     * @param {function} successCallback - 成功回調函數 (info: Object)
     * @param {function} errorCallback - 錯誤回調函數 (error: string)
     */
    getVideoInfo: function (filePath, successCallback, errorCallback) {
        exec(successCallback, errorCallback, "VideoCompression", "getVideoInfo", [
            filePath,
        ]);
    },

    /**
     * 取消正在進行的壓縮
     * @param {function} successCallback - 成功回調函數
     * @param {function} errorCallback - 錯誤回調函數
     */
    cancelCompression: function (successCallback, errorCallback) {
        exec(successCallback, errorCallback, "VideoCompression", "cancelCompression", []);
    },

    /**
     * 清理壓縮產生的臨時檔案
     * @param {string} filePath - 要清理的檔案路徑
     * @param {function} successCallback - 成功回調函數
     * @param {function} errorCallback - 錯誤回調函數
     */
    cleanupTempFiles: function (filePath, successCallback, errorCallback) {
        exec(successCallback, errorCallback, "VideoCompression", "cleanupTempFiles", [
            filePath,
        ]);
    }
};

module.exports = VideoCompression;
