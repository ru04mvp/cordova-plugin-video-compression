package com.chatisfy.videocompression;

import org.apache.cordova.CordovaPlugin;
import org.apache.cordova.CallbackContext;
import org.apache.cordova.PluginResult;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import android.media.MediaCodec;
import android.media.MediaExtractor;
import android.media.MediaMuxer;
import android.media.MediaFormat;
import android.media.MediaMetadataRetriever;
import android.util.Log;

import java.io.File;
import java.io.IOException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

public class VideoCompression extends CordovaPlugin {
    private static final String TAG = "VideoCompression";
    private static final String ACTION_COMPRESS_VIDEO = "compressVideo";
    private static final String ACTION_GET_FILE_SIZE = "getFileSize";
    private static final String ACTION_GET_VIDEO_INFO = "getVideoInfo";
    private static final String ACTION_CANCEL_COMPRESSION = "cancelCompression";
    private static final String ACTION_CLEANUP_TEMP_FILES = "cleanupTempFiles";
    private static final String ACTION_GET_PROGRESS = "getProgress";

    private ExecutorService executorService;
    private Future<?> compressionTask;
    private volatile boolean isCompressing = false;
    private volatile int compressionProgress = 0;

    @Override
    public boolean execute(String action, JSONArray args, CallbackContext callbackContext) throws JSONException {
        if (executorService == null) {
            executorService = Executors.newSingleThreadExecutor();
        }

        switch (action) {
            case ACTION_COMPRESS_VIDEO:
                String inputPath = args.getString(0);
                JSONObject options = args.getJSONObject(1);
                this.compressVideo(inputPath, options, callbackContext);
                return true;
            case ACTION_GET_FILE_SIZE:
                String filePath = args.getString(0);
                this.getFileSize(filePath, callbackContext);
                return true;
            case ACTION_GET_VIDEO_INFO:
                String videoPath = args.getString(0);
                this.getVideoInfo(videoPath, callbackContext);
                return true;
            case ACTION_CANCEL_COMPRESSION:
                this.cancelCompression(callbackContext);
                return true;
            case ACTION_CLEANUP_TEMP_FILES:
                String tempFilePath = args.getString(0);
                this.cleanupTempFiles(tempFilePath, callbackContext);
                return true;
            case ACTION_GET_PROGRESS:
                this.getProgress(callbackContext);
                return true;
            default:
                return false;
        }
    }

    private void compressVideo(String inputPath, JSONObject options, CallbackContext callbackContext) {
        if (isCompressing) {
            callbackContext.error("壓縮正在進行中，請稍後再試");
            return;
        }

        try {
            File inputFile = new File(inputPath);
            if (!inputFile.exists()) {
                callbackContext.error("輸入檔案不存在");
                return;
            }

            // 解析選項
            int maxSizeMB = options.optInt("maxSizeMB", 10);
            double quality = options.optDouble("quality", 0.8);
            int targetWidth = options.optInt("width", 0);
            int targetHeight = options.optInt("height", 0);

            // 檢查檔案大小
            long fileSizeMB = inputFile.length() / (1024 * 1024);
            if (fileSizeMB <= maxSizeMB) {
                // 檔案已經符合大小要求
                JSONObject result = new JSONObject();
                result.put("success", true);
                result.put("outputPath", inputPath);
                result.put("originalSize", fileSizeMB);
                result.put("compressedSize", fileSizeMB);
                result.put("compressed", false);
                callbackContext.success(result);
                return;
            }

            // 開始壓縮
            isCompressing = true;
            compressionProgress = 0;

            compressionTask = executorService.submit(() -> {
                try {
                    String outputPath = generateOutputPath(inputPath);
                    boolean success = performCompression(inputPath, outputPath, maxSizeMB, quality, targetWidth, targetHeight);

                    if (success) {
                        File outputFile = new File(outputPath);
                        long compressedSizeMB = outputFile.length() / (1024 * 1024);

                        JSONObject result = new JSONObject();
                        result.put("success", true);
                        result.put("outputPath", outputPath);
                        result.put("originalSize", fileSizeMB);
                        result.put("compressedSize", compressedSizeMB);
                        result.put("compressed", true);

                        PluginResult pluginResult = new PluginResult(PluginResult.Status.OK, result);
                        pluginResult.setKeepCallback(false);
                        callbackContext.sendPluginResult(pluginResult);
                    } else {
                        callbackContext.error("影片壓縮失敗");
                    }
                } catch (Exception e) {
                    Log.e(TAG, "壓縮影片時發生錯誤", e);
                    callbackContext.error("壓縮影片時發生錯誤: " + e.getMessage());
                } finally {
                    isCompressing = false;
                    compressionProgress = 0;
                }
            });

        } catch (Exception e) {
            Log.e(TAG, "壓縮影片時發生錯誤", e);
            callbackContext.error("壓縮影片時發生錯誤: " + e.getMessage());
            isCompressing = false;
        }
    }

    private void getFileSize(String filePath, CallbackContext callbackContext) {
        try {
            File file = new File(filePath);
            if (file.exists()) {
                long sizeMB = file.length() / (1024 * 1024);
                callbackContext.success(sizeMB);
            } else {
                callbackContext.error("檔案不存在");
            }
        } catch (Exception e) {
            callbackContext.error("獲取檔案大小失敗: " + e.getMessage());
        }
    }

    private void getVideoInfo(String filePath, CallbackContext callbackContext) {
        try {
            File file = new File(filePath);
            if (!file.exists()) {
                callbackContext.error("檔案不存在");
                return;
            }

            MediaMetadataRetriever retriever = new MediaMetadataRetriever();
            retriever.setDataSource(filePath);

            String width = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH);
            String height = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT);
            String duration = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION);
            String bitrate = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITRATE);

            JSONObject info = new JSONObject();
            info.put("width", width != null ? Integer.parseInt(width) : 0);
            info.put("height", height != null ? Integer.parseInt(height) : 0);
            info.put("duration", duration != null ? Long.parseLong(duration) : 0);
            info.put("bitrate", bitrate != null ? Long.parseLong(bitrate) : 0);
            info.put("fileSize", file.length());

            retriever.release();
            callbackContext.success(info);

        } catch (Exception e) {
            Log.e(TAG, "獲取影片資訊時發生錯誤", e);
            callbackContext.error("獲取影片資訊失敗: " + e.getMessage());
        }
    }

    private void cancelCompression(CallbackContext callbackContext) {
        if (compressionTask != null && !compressionTask.isDone()) {
            compressionTask.cancel(true);
            isCompressing = false;
            compressionProgress = 0;
            callbackContext.success("壓縮已取消");
        } else {
            callbackContext.error("沒有正在進行的壓縮任務");
        }
    }

    private void cleanupTempFiles(String filePath, CallbackContext callbackContext) {
        try {
            File file = new File(filePath);
            if (file.exists() && file.delete()) {
                callbackContext.success("臨時檔案已清理");
            } else {
                callbackContext.error("無法刪除檔案");
            }
        } catch (Exception e) {
            callbackContext.error("清理檔案失敗: " + e.getMessage());
        }
    }

    private void getProgress(CallbackContext callbackContext) {
        if (isCompressing) {
            PluginResult result = new PluginResult(PluginResult.Status.OK, compressionProgress);
            result.setKeepCallback(true);
            callbackContext.sendPluginResult(result);
        } else {
            callbackContext.error("沒有正在進行的壓縮任務");
        }
    }

    private String generateOutputPath(String inputPath) {
        File inputFile = new File(inputPath);
        String fileName = inputFile.getName();
        String nameWithoutExt = fileName.substring(0, fileName.lastIndexOf('.'));
        String extension = fileName.substring(fileName.lastIndexOf('.'));

        File outputDir = new File(inputFile.getParent(), "compressed");
        if (!outputDir.exists()) {
            outputDir.mkdirs();
        }

        return new File(outputDir, nameWithoutExt + "_compressed" + extension).getAbsolutePath();
    }

    private boolean performCompression(String inputPath, String outputPath, int maxSizeMB, double quality, int targetWidth, int targetHeight) {
        try {
            Log.d(TAG, "開始壓縮影片: " + inputPath);
            Log.d(TAG, "輸出路徑: " + outputPath);
            Log.d(TAG, "最大檔案大小: " + maxSizeMB + "MB");
            Log.d(TAG, "壓縮品質: " + quality);

            // 使用 MediaExtractor 和 MediaMuxer 進行壓縮
            MediaExtractor extractor = new MediaExtractor();
            extractor.setDataSource(inputPath);

            MediaMuxer muxer = new MediaMuxer(outputPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);

            // 找到影片軌道
            int videoTrackIndex = -1;
            MediaFormat videoFormat = null;
            for (int i = 0; i < extractor.getTrackCount(); i++) {
                MediaFormat format = extractor.getTrackFormat(i);
                String mime = format.getString(MediaFormat.KEY_MIME);
                if (mime.startsWith("video/")) {
                    videoTrackIndex = i;
                    videoFormat = format;
                    break;
                }
            }

            if (videoTrackIndex == -1) {
                Log.e(TAG, "找不到影片軌道");
                extractor.release();
                muxer.release();
                return false;
            }

            // 設定影片軌道
            extractor.selectTrack(videoTrackIndex);

            // 計算目標解析度
            int originalWidth = videoFormat.getInteger(MediaFormat.KEY_WIDTH);
            int originalHeight = videoFormat.getInteger(MediaFormat.KEY_HEIGHT);
            
            if (targetWidth <= 0 || targetHeight <= 0) {
                // 自動計算解析度
                double scale = Math.sqrt((double) maxSizeMB * 1024 * 1024 / (originalWidth * originalHeight * 3));
                scale = Math.max(0.3, Math.min(scale, 1.0));
                targetWidth = (int) (originalWidth * scale);
                targetHeight = (int) (originalHeight * scale);
                
                // 確保尺寸為偶數
                targetWidth = (targetWidth / 2) * 2;
                targetHeight = (targetHeight / 2) * 2;
            }

            Log.d(TAG, "原始解析度: " + originalWidth + "x" + originalHeight);
            Log.d(TAG, "目標解析度: " + targetWidth + "x" + targetHeight);

            // 建立新的影片格式
            MediaFormat newVideoFormat = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, targetWidth, targetHeight);
            newVideoFormat.setInteger(MediaFormat.KEY_BIT_RATE, calculateBitrate(maxSizeMB, inputPath));
            newVideoFormat.setInteger(MediaFormat.KEY_FRAME_RATE, 30);
            newVideoFormat.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1);

            int muxerVideoTrackIndex = muxer.addTrack(newVideoFormat);

            // 開始 muxer
            muxer.start();

            // 複製影片資料
            MediaCodec.BufferInfo bufferInfo = new MediaCodec.BufferInfo();
            extractor.seekTo(0, MediaExtractor.SEEK_TO_CLOSEST_SYNC);

            long totalDuration = 0;
            long processedDuration = 0;

            // 獲取影片時長
            if (videoFormat.containsKey(MediaFormat.KEY_DURATION)) {
                totalDuration = videoFormat.getLong(MediaFormat.KEY_DURATION);
            }

            while (true) {
                int sampleSize = extractor.readSampleData(null, 0);
                if (sampleSize < 0) {
                    break;
                }

                // 更新進度
                if (totalDuration > 0) {
                    processedDuration += extractor.getSampleTime();
                    compressionProgress = (int) ((processedDuration * 100) / totalDuration);
                }

                // 寫入資料
                bufferInfo.offset = 0;
                bufferInfo.size = sampleSize;
                bufferInfo.presentationTimeUs = extractor.getSampleTime();
                bufferInfo.flags = extractor.getSampleFlags();

                muxer.writeSampleData(muxerVideoTrackIndex, null, bufferInfo);
                extractor.advance();
            }

            // 完成壓縮
            muxer.stop();
            muxer.release();
            extractor.release();

            Log.d(TAG, "影片壓縮完成");
            return true;

        } catch (Exception e) {
            Log.e(TAG, "壓縮過程中發生錯誤", e);
            return false;
        }
    }

    private int calculateBitrate(int maxSizeMB, String inputPath) {
        try {
            MediaMetadataRetriever retriever = new MediaMetadataRetriever();
            retriever.setDataSource(inputPath);
            
            String durationStr = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION);
            long duration = durationStr != null ? Long.parseLong(durationStr) : 1000; // 預設1秒
            
            retriever.release();
            
            // 計算目標位元率 (kbps)
            int targetBitrate = (int) ((maxSizeMB * 8 * 1024) / (duration / 1000.0));
            
            // 確保位元率在合理範圍內
            return Math.max(500, Math.min(targetBitrate, 8000));
            
        } catch (Exception e) {
            Log.e(TAG, "計算位元率時發生錯誤", e);
            return 2000; // 預設位元率
        }
    }

    @Override
    public void onDestroy() {
        if (executorService != null) {
            executorService.shutdown();
        }
        super.onDestroy();
    }
}