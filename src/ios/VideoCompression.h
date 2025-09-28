#import <Cordova/CDV.h>

@interface VideoCompression : CDVPlugin

- (void)compressVideo:(CDVInvokedUrlCommand *)command;
- (void)getFileSize:(CDVInvokedUrlCommand *)command;
- (void)getVideoInfo:(CDVInvokedUrlCommand *)command;
- (void)cancelCompression:(CDVInvokedUrlCommand *)command;
- (void)cleanupTempFiles:(CDVInvokedUrlCommand *)command;
- (void)getProgress:(CDVInvokedUrlCommand *)command;

@end
