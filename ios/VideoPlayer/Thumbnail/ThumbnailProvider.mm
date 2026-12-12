//
//  ThumbnailProvider.mm
//  Player
//
//  Dedicated, asynchronous Thumbnail Provider implementation for iOS & tvOS.
//

#import "ThumbnailProvider.h"

@interface ThumbnailProvider ()
@property (nonatomic, strong) NSCache<NSString *, UIImage *> *imageCache;
@property (nonatomic, strong) dispatch_queue_t backgroundQueue;
@end

@implementation ThumbnailProvider

- (instancetype)init {
    self = [super init];
    if (self) {
        _imageCache = [[NSCache alloc] init];
        _imageCache.totalCostLimit = 20 * 1024 * 1024; // 20 MB memory limit
        _backgroundQueue = dispatch_queue_create("com.player.thumbnail.generator", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (void)loadThumbnailForURL:(nullable NSURL *)url
                artworkData:(nullable NSData *)artworkData
                 completion:(void (^)(UIImage * _Nullable image))completion {
    [self loadThumbnailForURL:url artworkData:artworkData headers:nil completion:completion];
}

- (void)loadThumbnailForURL:(nullable NSURL *)url
                artworkData:(nullable NSData *)artworkData
                    headers:(nullable NSDictionary<NSString *, NSString *> *)headers
                 completion:(void (^)(UIImage * _Nullable image))completion {
    if (!url && !artworkData) {
        if (completion) completion(nil);
        return;
    }

    NSString *cacheKey = (artworkData != nil)
        ? [NSString stringWithFormat:@"data_%lu_%lu", (unsigned long)artworkData.length, (unsigned long)artworkData.hash]
        : url.absoluteString;

    // 1. Check in-memory cache
    UIImage *cached = [self.imageCache objectForKey:cacheKey];
    if (cached) {
        if (completion) completion(cached);
        return;
    }

    // 2. Decode embedded artwork data
    if (artworkData && artworkData.length > 0) {
        dispatch_async(self.backgroundQueue, ^{
            UIImage *decoded = [UIImage imageWithData:artworkData];
            if (decoded) {
                [self.imageCache setObject:decoded forKey:cacheKey cost:(NSUInteger)(decoded.size.width * decoded.size.height * 4)];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(decoded);
            });
        });
        return;
    }

    // 3. Fallback: Asynchronously extract video frame at 1.0 second via AVAssetImageGenerator
    if (!url) {
        if (completion) completion(nil);
        return;
    }

    NSDictionary<NSString *, NSString *> *headersCopy = [headers copy];
    dispatch_async(self.backgroundQueue, ^{
        NSDictionary *options = (headersCopy.count > 0)
            ? @{@"AVURLAssetHTTPHeaderFieldsKey": headersCopy}
            : nil;
        AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:options];
        AVAssetImageGenerator *generator = [[AVAssetImageGenerator alloc] initWithAsset:asset];
        generator.appliesPreferredTrackTransform = YES;
        generator.maximumSize = CGSizeMake(1280, 720);

        CMTime thumbTime = CMTimeMakeWithSeconds(1.0, 600);
        NSError *error = nil;
        CMTime actualTime;
        CGImageRef imageRef = [generator copyCGImageAtTime:thumbTime actualTime:&actualTime error:&error];

        UIImage *thumbImage = nil;
        if (imageRef && !error) {
            thumbImage = [UIImage imageWithCGImage:imageRef];
            CGImageRelease(imageRef);
            [self.imageCache setObject:thumbImage forKey:cacheKey cost:(NSUInteger)(thumbImage.size.width * thumbImage.size.height * 4)];
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(thumbImage);
        });
    });
}

- (void)loadImageForURL:(nullable NSString *)urlString
                headers:(nullable NSDictionary<NSString *, NSString *> *)headers
             completion:(void (^)(UIImage * _Nullable image))completion {
    if (!urlString || urlString.length == 0) {
        if (completion) completion(nil);
        return;
    }

    NSString *cacheKey = [NSString stringWithFormat:@"img_%@", urlString];
    UIImage *cached = [self.imageCache objectForKey:cacheKey];
    if (cached) {
        if (completion) completion(cached);
        return;
    }

    if ([urlString hasPrefix:@"file://"] || [urlString hasPrefix:@"/"]) {
        NSString *cleanPath = [urlString stringByReplacingOccurrencesOfString:@"file://" withString:@""];
        dispatch_async(self.backgroundQueue, ^{
            UIImage *img = [UIImage imageWithContentsOfFile:cleanPath];
            if (img) {
                [self.imageCache setObject:img forKey:cacheKey cost:(NSUInteger)(img.size.width * img.size.height * 4)];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(img);
            });
        });
        return;
    }

    if ([urlString hasPrefix:@"http://"] || [urlString hasPrefix:@"https://"]) {
        NSURL *url = [NSURL URLWithString:urlString];
        if (!url) {
            if (completion) completion(nil);
            return;
        }
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
        if (headers.count > 0) {
            [headers enumerateKeysAndObjectsUsingBlock:^(NSString *k, NSString *v, __unused BOOL *stop) {
                [request setValue:v forHTTPHeaderField:k];
            }];
        }
        [[[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData * _Nullable data, __unused NSURLResponse * _Nullable response, NSError * _Nullable error) {
            UIImage *img = (data && !error) ? [UIImage imageWithData:data] : nil;
            if (img) {
                [self.imageCache setObject:img forKey:cacheKey cost:(NSUInteger)(img.size.width * img.size.height * 4)];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(img);
            });
        }] resume];
        return;
    }

    UIImage *assetImg = [UIImage imageNamed:urlString];
    if (assetImg) {
        [self.imageCache setObject:assetImg forKey:cacheKey cost:(NSUInteger)(assetImg.size.width * assetImg.size.height * 4)];
    }
    if (completion) completion(assetImg);
}

- (void)clearCache {
    [self.imageCache removeAllObjects];
}

@end
