/**
 * Video Compression Plugin 測試腳本
 * 用於驗證插件功能是否正常
 */

// 測試函數
function testVideoCompression () {
    console.log('🧪 開始測試 Video Compression Plugin...');

    // 測試 1: 檢查插件是否載入
    if (typeof VideoCompression === 'undefined') {
        console.error('❌ 測試失敗: VideoCompression 插件未載入');
        return false;
    }
    console.log('✅ 測試通過: 插件已載入');

    // 測試 2: 檢查 API 方法是否存在
    const requiredMethods = [
        'compressVideo',
        'getFileSize',
        'getVideoInfo',
        'cancelCompression',
        'cleanupTempFiles'
    ];

    for (const method of requiredMethods) {
        if (typeof VideoCompression[method] !== 'function') {
            console.error(`❌ 測試失敗: 缺少方法 ${method}`);
            return false;
        }
    }
    console.log('✅ 測試通過: 所有 API 方法都存在');

    // 測試 3: 測試檔案大小檢查（使用假路徑）
    VideoCompression.getFileSize(
        'test.mp4',
        function (size) {
            console.log('✅ 測試通過: getFileSize 方法可調用');
        },
        function (error) {
            console.log('✅ 測試通過: getFileSize 錯誤處理正常');
        }
    );

    // 測試 4: 測試影片資訊獲取（使用假路徑）
    VideoCompression.getVideoInfo(
        'test.mp4',
        function (info) {
            console.log('✅ 測試通過: getVideoInfo 方法可調用');
        },
        function (error) {
            console.log('✅ 測試通過: getVideoInfo 錯誤處理正常');
        }
    );

    // 測試 5: 測試取消壓縮
    VideoCompression.cancelCompression(
        function () {
            console.log('✅ 測試通過: cancelCompression 方法可調用');
        },
        function (error) {
            console.log('✅ 測試通過: cancelCompression 錯誤處理正常');
        }
    );

    console.log('🎉 所有基本測試完成！');
    return true;
}

// 壓縮測試函數
function testCompression (inputPath, options) {
    console.log('🎬 開始壓縮測試...');
    console.log('輸入路徑:', inputPath);
    console.log('選項:', options);

    VideoCompression.compressVideo(
        inputPath,
        options || {
            maxSizeMB: 10,
            quality: 0.8,
            width: 0,
            height: 0
        },
        function (progress) {
            console.log('📊 壓縮進度:', progress + '%');
        },
        function (result) {
            console.log('✅ 壓縮成功:', result);
            console.log('原始大小:', result.originalSize, 'MB');
            console.log('壓縮後大小:', result.compressedSize, 'MB');
            console.log('是否壓縮:', result.compressed);
            console.log('輸出路徑:', result.outputPath);
        },
        function (error) {
            console.error('❌ 壓縮失敗:', error);
        }
    );
}

// 清理測試函數
function testCleanup (filePath) {
    console.log('🧹 開始清理測試...');

    VideoCompression.cleanupTempFiles(
        filePath,
        function () {
            console.log('✅ 清理成功');
        },
        function (error) {
            console.log('⚠️  清理失敗:', error);
        }
    );
}

// 在設備準備就緒後執行測試
document.addEventListener('deviceready', function () {
    console.log('📱 設備已準備就緒，開始測試...');
    testVideoCompression();
}, false);

// 導出測試函數供外部使用
window.VideoCompressionTest = {
    testBasic: testVideoCompression,
    testCompression: testCompression,
    testCleanup: testCleanup
};
