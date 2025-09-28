#import "VideoCompression.h"
#import <AVFoundation/AVFoundation.h>
#import <Photos/Photos.h>

@interface VideoCompression ()

@property(nonatomic, strong) AVAssetExportSession *exportSession;
@property(nonatomic, assign) BOOL isCompressing;
@property(nonatomic, assign) int compressionProgress;
@property(nonatomic, strong) NSTimer *progressTimer;
@property(nonatomic, strong) CDVInvokedUrlCommand *currentCommand;

@end

@implementation VideoCompression

- (void)compressVideo:(CDVInvokedUrlCommand *)command {
  if (self.isCompressing) {
    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR
                          messageAsString:@"壓縮正在進行中，請稍後再試"];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
    return;
  }

  NSString *inputPath = [command.arguments objectAtIndex:0];
  NSDictionary *options = [command.arguments objectAtIndex:1];

  [self.commandDelegate runInBackground:^{
    [self performCompression:inputPath options:options command:command];
  }];
}

- (void)getFileSize:(CDVInvokedUrlCommand *)command {
  NSString *filePath = [command.arguments objectAtIndex:0];

  NSFileManager *fileManager = [NSFileManager defaultManager];
  if ([fileManager fileExistsAtPath:filePath]) {
    NSDictionary *attributes = [fileManager attributesOfItemAtPath:filePath
                                                             error:nil];
    NSNumber *fileSize = [attributes objectForKey:NSFileSize];
    long long sizeMB = [fileSize longLongValue] / (1024 * 1024);

    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_OK
                             messageAsInt:sizeMB];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
  } else {
    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR
                          messageAsString:@"檔案不存在"];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
  }
}

- (void)getVideoInfo:(CDVInvokedUrlCommand *)command {
  NSString *filePath = [command.arguments objectAtIndex:0];

  NSFileManager *fileManager = [NSFileManager defaultManager];
  if (![fileManager fileExistsAtPath:filePath]) {
    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR
                          messageAsString:@"檔案不存在"];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
    return;
  }

  AVAsset *asset = [AVAsset assetWithURL:[NSURL fileURLWithPath:filePath]];

  NSArray *videoTracks = [asset tracksWithMediaType:AVMediaTypeVideo];
  if (videoTracks.count == 0) {
    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR
                          messageAsString:@"無法讀取影片資訊"];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
    return;
  }

  AVAssetTrack *videoTrack = [videoTracks objectAtIndex:0];
  CGSize videoSize = videoTrack.naturalSize;
  CMTime duration = asset.duration;
  double durationSeconds = CMTimeGetSeconds(duration);

  NSDictionary *attributes = [fileManager attributesOfItemAtPath:filePath
                                                           error:nil];
  NSNumber *fileSize = [attributes objectForKey:NSFileSize];

  NSDictionary *info = @{
    @"width" : @(videoSize.width),
    @"height" : @(videoSize.height),
    @"duration" : @(durationSeconds * 1000), // 轉換為毫秒
    @"bitrate" : @(0),                       // iOS 不直接提供位元率資訊
    @"fileSize" : fileSize
  };

  CDVPluginResult *result =
      [CDVPluginResult resultWithStatus:CDVCommandStatus_OK
                    messageAsDictionary:info];
  [self.commandDelegate sendPluginResult:result callbackId:command.callbackId];
}

- (void)cancelCompression:(CDVInvokedUrlCommand *)command {
  if (self.isCompressing && self.exportSession) {
    [self.exportSession cancelExport];
    [self.progressTimer invalidate];
    self.progressTimer = nil;
    self.isCompressing = NO;
    self.compressionProgress = 0;

    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_OK
                          messageAsString:@"壓縮已取消"];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
  } else {
    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR
                          messageAsString:@"沒有正在進行的壓縮任務"];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
  }
}

- (void)cleanupTempFiles:(CDVInvokedUrlCommand *)command {
  NSString *filePath = [command.arguments objectAtIndex:0];

  NSFileManager *fileManager = [NSFileManager defaultManager];
  if ([fileManager fileExistsAtPath:filePath]) {
    NSError *error;
    BOOL success = [fileManager removeItemAtPath:filePath error:&error];

    if (success) {
      CDVPluginResult *result =
          [CDVPluginResult resultWithStatus:CDVCommandStatus_OK
                            messageAsString:@"臨時檔案已清理"];
      [self.commandDelegate sendPluginResult:result
                                  callbackId:command.callbackId];
    } else {
      CDVPluginResult *result = [CDVPluginResult
          resultWithStatus:CDVCommandStatus_ERROR
           messageAsString:[NSString
                               stringWithFormat:@"無法刪除檔案: %@",
                                                error.localizedDescription]];
      [self.commandDelegate sendPluginResult:result
                                  callbackId:command.callbackId];
    }
  } else {
    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR
                          messageAsString:@"檔案不存在"];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
  }
}

- (void)getProgress:(CDVInvokedUrlCommand *)command {
  if (self.isCompressing) {
    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_OK
                             messageAsInt:self.compressionProgress];
    [result setKeepCallbackAsBool:YES];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
  } else {
    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR
                          messageAsString:@"沒有正在進行的壓縮任務"];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
  }
}

- (void)performCompression:(NSString *)inputPath
                   options:(NSDictionary *)options
                   command:(CDVInvokedUrlCommand *)command {
  NSFileManager *fileManager = [NSFileManager defaultManager];
  if (![fileManager fileExistsAtPath:inputPath]) {
    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR
                          messageAsString:@"輸入檔案不存在"];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
    return;
  }

  // 檢查原始檔案大小
  NSDictionary *attributes = [fileManager attributesOfItemAtPath:inputPath
                                                           error:nil];
  NSNumber *fileSize = [attributes objectForKey:NSFileSize];
  long long originalSizeMB = [fileSize longLongValue] / (1024 * 1024);

  int maxSizeMB = [[options objectForKey:@"maxSizeMB"] intValue];
  if (maxSizeMB == 0)
    maxSizeMB = 10;

  if (originalSizeMB <= maxSizeMB) {
    // 檔案已經符合大小要求
    NSDictionary *resultDict = @{
      @"success" : @YES,
      @"outputPath" : inputPath,
      @"originalSize" : @(originalSizeMB),
      @"compressedSize" : @(originalSizeMB),
      @"compressed" : @NO
    };

    CDVPluginResult *result =
        [CDVPluginResult resultWithStatus:CDVCommandStatus_OK
                      messageAsDictionary:resultDict];
    [self.commandDelegate sendPluginResult:result
                                callbackId:command.callbackId];
    return;
  }

  // 需要壓縮
  NSString *outputPath = [self generateOutputPath:inputPath];
  self.currentCommand = command;
  self.isCompressing = YES;
  self.compressionProgress = 0;

  AVAsset *asset = [AVAsset assetWithURL:[NSURL fileURLWithPath:inputPath]];

  // 選擇適當的預設品質
  NSString *presetName = AVAssetExportPresetMediumQuality;
  double quality = [[options objectForKey:@"quality"] doubleValue];
  if (quality == 0)
    quality = 0.8;

  if (quality >= 0.9) {
    presetName = AVAssetExportPresetHighestQuality;
  } else if (quality >= 0.7) {
    presetName = AVAssetExportPresetHighQuality;
  } else if (quality >= 0.5) {
    presetName = AVAssetExportPresetMediumQuality;
  } else {
    presetName = AVAssetExportPresetLowQuality;
  }

  AVAssetExportSession *exportSession =
      [[AVAssetExportSession alloc] initWithAsset:asset presetName:presetName];

  exportSession.outputURL = [NSURL fileURLWithPath:outputPath];
  exportSession.outputFileType = AVFileTypeMPEG4;
  exportSession.shouldOptimizeForNetworkUse = YES;

  // 設定影片壓縮參數
  NSMutableDictionary *videoSettings = [NSMutableDictionary dictionary];
  [videoSettings setObject:AVVideoCodecH264 forKey:AVVideoCodecKey];

  // 計算目標解析度
  NSArray *videoTracks = [asset tracksWithMediaType:AVMediaTypeVideo];
  if (videoTracks.count > 0) {
    AVAssetTrack *videoTrack = [videoTracks objectAtIndex:0];
    CGSize naturalSize = videoTrack.naturalSize;

    int targetWidth = [[options objectForKey:@"width"] intValue];
    int targetHeight = [[options objectForKey:@"height"] intValue];

    if (targetWidth > 0 && targetHeight > 0) {
      [videoSettings setObject:@(targetWidth) forKey:AVVideoWidthKey];
      [videoSettings setObject:@(targetHeight) forKey:AVVideoHeightKey];
    } else {
      // 自動計算解析度
      CGSize targetSize = [self calculateTargetSize:naturalSize
                                          maxSizeMB:maxSizeMB
                                     originalSizeMB:originalSizeMB];
      [videoSettings setObject:@(targetSize.width) forKey:AVVideoWidthKey];
      [videoSettings setObject:@(targetSize.height) forKey:AVVideoHeightKey];
    }
  }

  // 設定位元率
  NSMutableDictionary *compressionProperties = [NSMutableDictionary dictionary];
  int targetBitrate = [self calculateTargetBitrate:maxSizeMB asset:asset];
  [compressionProperties setObject:@(targetBitrate)
                            forKey:AVVideoAverageBitRateKey];
  [compressionProperties setObject:@(30) forKey:AVVideoMaxKeyFrameIntervalKey];
  [compressionProperties setObject:AVVideoProfileLevelH264HighAutoLevel
                            forKey:AVVideoProfileLevelKey];

  [videoSettings setObject:compressionProperties
                    forKey:AVVideoCompressionPropertiesKey];

  NSDictionary *exportSettings = @{AVVideoCodecKey : AVVideoCodecH264};
  exportSession.videoComposition = [self createVideoComposition:asset
                                                  videoSettings:videoSettings];

  // 開始進度監聽
  self.progressTimer =
      [NSTimer scheduledTimerWithTimeInterval:0.1
                                       target:self
                                     selector:@selector(updateProgress)
                                     userInfo:nil
                                      repeats:YES];

  [exportSession exportAsynchronouslyWithCompletionHandler:^{
    [self.progressTimer invalidate];
    self.progressTimer = nil;
    self.isCompressing = NO;

    if (exportSession.status == AVAssetExportSessionStatusCompleted) {
      // 檢查壓縮後的檔案大小
      NSDictionary *outputAttributes =
          [fileManager attributesOfItemAtPath:outputPath error:nil];
      NSNumber *outputFileSize = [outputAttributes objectForKey:NSFileSize];
      long long compressedSizeMB =
          [outputFileSize longLongValue] / (1024 * 1024);

      NSDictionary *resultDict = @{
        @"success" : @YES,
        @"outputPath" : outputPath,
        @"originalSize" : @(originalSizeMB),
        @"compressedSize" : @(compressedSizeMB),
        @"compressed" : @YES
      };

      CDVPluginResult *result =
          [CDVPluginResult resultWithStatus:CDVCommandStatus_OK
                        messageAsDictionary:resultDict];
      [self.commandDelegate sendPluginResult:result
                                  callbackId:command.callbackId];
    } else {
      NSString *errorMessage =
          [NSString stringWithFormat:@"影片壓縮失敗: %@",
                                     exportSession.error.localizedDescription];
      CDVPluginResult *result =
          [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR
                            messageAsString:errorMessage];
      [self.commandDelegate sendPluginResult:result
                                  callbackId:command.callbackId];
    }
  }];

  self.exportSession = exportSession;
}

- (void)updateProgress {
  if (self.exportSession) {
    self.compressionProgress = (int)(self.exportSession.progress * 100);
  }
}

- (NSString *)generateOutputPath:(NSString *)inputPath {
  NSString *fileName = [inputPath lastPathComponent];
  NSString *nameWithoutExt = [fileName stringByDeletingPathExtension];
  NSString *extension = [fileName pathExtension];
  NSString *directory = [inputPath stringByDeletingLastPathComponent];

  NSString *compressedDir =
      [directory stringByAppendingPathComponent:@"compressed"];
  [[NSFileManager defaultManager] createDirectoryAtPath:compressedDir
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];

  return [compressedDir
      stringByAppendingPathComponent:[NSString
                                         stringWithFormat:@"%@_compressed.%@",
                                                          nameWithoutExt,
                                                          extension]];
}

- (CGSize)calculateTargetSize:(CGSize)naturalSize
                    maxSizeMB:(int)maxSizeMB
               originalSizeMB:(long long)originalSizeMB {
  // 計算壓縮比例
  double compressionRatio = (double)maxSizeMB / originalSizeMB;
  double scaleFactor = sqrt(compressionRatio);

  // 確保比例在合理範圍內
  scaleFactor = MAX(0.3, MIN(scaleFactor, 1.0));

  CGFloat newWidth = naturalSize.width * scaleFactor;
  CGFloat newHeight = naturalSize.height * scaleFactor;

  // 確保尺寸為偶數（H.264 要求）
  newWidth = ((int)newWidth / 2) * 2;
  newHeight = ((int)newHeight / 2) * 2;

  // 確保最小尺寸
  newWidth = MAX(newWidth, 320);
  newHeight = MAX(newHeight, 240);

  return CGSizeMake(newWidth, newHeight);
}

- (int)calculateTargetBitrate:(int)maxSizeMB asset:(AVAsset *)asset {
  CMTime duration = asset.duration;
  double durationSeconds = CMTimeGetSeconds(duration);

  if (durationSeconds <= 0)
    durationSeconds = 1.0;

  // 計算目標位元率 (kbps)
  int targetBitrate = (int)((maxSizeMB * 8 * 1024) / durationSeconds);

  // 確保位元率在合理範圍內
  return MAX(500, MIN(targetBitrate, 8000));
}

- (AVVideoComposition *)createVideoComposition:(AVAsset *)asset
                                 videoSettings:(NSDictionary *)videoSettings {
  NSArray *videoTracks = [asset tracksWithMediaType:AVMediaTypeVideo];
  if (videoTracks.count == 0)
    return nil;

  AVAssetTrack *videoTrack = [videoTracks objectAtIndex:0];
  AVMutableVideoComposition *composition =
      [AVMutableVideoComposition videoComposition];
  composition.frameDuration = CMTimeMake(1, 30); // 30 FPS

  NSNumber *width = [videoSettings objectForKey:AVVideoWidthKey];
  NSNumber *height = [videoSettings objectForKey:AVVideoHeightKey];
  composition.renderSize = CGSizeMake([width floatValue], [height floatValue]);

  AVMutableVideoCompositionInstruction *instruction =
      [AVMutableVideoCompositionInstruction videoCompositionInstruction];
  instruction.timeRange = CMTimeRangeMake(kCMTimeZero, asset.duration);

  AVMutableVideoCompositionLayerInstruction *layerInstruction =
      [AVMutableVideoCompositionLayerInstruction
          videoCompositionLayerInstructionWithAssetTrack:videoTrack];

  // 計算變換矩陣以適應新的尺寸
  CGSize naturalSize = videoTrack.naturalSize;
  CGFloat scaleX = [width floatValue] / naturalSize.width;
  CGFloat scaleY = [height floatValue] / naturalSize.height;
  CGAffineTransform transform = CGAffineTransformMakeScale(scaleX, scaleY);
  [layerInstruction setTransform:transform atTime:kCMTimeZero];

  instruction.layerInstructions = @[ layerInstruction ];
  composition.instructions = @[ instruction ];

  return composition;
}

@end
