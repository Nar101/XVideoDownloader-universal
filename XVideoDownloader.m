#import <Cocoa/Cocoa.h>

NSString *AppRootPath(void) {
    NSString *bundlePath = NSBundle.mainBundle.bundlePath;
    return [bundlePath stringByDeletingLastPathComponent];
}

NSString *DownloadsPath(void) {
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Downloads"];
}

void NativeLog(NSString *message) {
    (void)message;
}

void NativeExceptionHandler(NSException *exception) {
    NativeLog([NSString stringWithFormat:@"Uncaught exception: %@ %@ %@", exception.name, exception.reason, exception.callStackSymbols]);
}

NSColor *RGB(NSUInteger value) {
    CGFloat red = ((value >> 16) & 0xff) / 255.0;
    CGFloat green = ((value >> 8) & 0xff) / 255.0;
    CGFloat blue = (value & 0xff) / 255.0;
    return [NSColor colorWithCalibratedRed:red green:green blue:blue alpha:1];
}

NSColor *RGBA(NSUInteger value, CGFloat alpha) {
    CGFloat red = ((value >> 16) & 0xff) / 255.0;
    CGFloat green = ((value >> 8) & 0xff) / 255.0;
    CGFloat blue = (value & 0xff) / 255.0;
    return [NSColor colorWithCalibratedRed:red green:green blue:blue alpha:alpha];
}

NSTextField *Label(NSString *text, NSFont *font, NSColor *color) {
    NSTextField *label = [NSTextField labelWithString:text];
    label.font = font;
    label.textColor = color;
    label.backgroundColor = NSColor.clearColor;
    label.drawsBackground = NO;
    label.bezeled = NO;
    label.editable = NO;
    label.selectable = NO;
    return label;
}

NSView *Card(NSColor *background, CGFloat radius) {
    NSView *view = [[NSView alloc] init];
    view.wantsLayer = YES;
    view.layer.backgroundColor = background.CGColor;
    view.layer.cornerRadius = radius;
    view.layer.borderWidth = 1;
    view.layer.borderColor = RGBA(0x94a3b8, 0.22).CGColor;
    return view;
}

NSView *Hairline(NSColor *color) {
    NSView *view = [[NSView alloc] init];
    view.wantsLayer = YES;
    view.layer.backgroundColor = color.CGColor;
    view.translatesAutoresizingMaskIntoConstraints = NO;
    return view;
}

void InstallMainMenu(void) {
    NSMenu *mainMenu = [[NSMenu alloc] initWithTitle:@""];

    NSMenuItem *appMenuItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:@"通用视频下载器"];
    [appMenu addItemWithTitle:@"退出通用视频下载器" action:@selector(terminate:) keyEquivalent:@"q"];
    appMenuItem.submenu = appMenu;
    [mainMenu addItem:appMenuItem];

    NSMenuItem *editMenuItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    NSMenu *editMenu = [[NSMenu alloc] initWithTitle:@"编辑"];
    [editMenu addItemWithTitle:@"剪切" action:@selector(cut:) keyEquivalent:@"x"];
    [editMenu addItemWithTitle:@"复制" action:@selector(copy:) keyEquivalent:@"c"];
    [editMenu addItemWithTitle:@"粘贴" action:@selector(paste:) keyEquivalent:@"v"];
    [editMenu addItemWithTitle:@"全选" action:@selector(selectAll:) keyEquivalent:@"a"];
    editMenuItem.submenu = editMenu;
    [mainMenu addItem:editMenuItem];

    NSApp.mainMenu = mainMenu;
}

NSString *BundledBinPath(void) {
    NSString *resourcePath = NSBundle.mainBundle.resourcePath;
    if (resourcePath.length == 0) {
        return nil;
    }
    return [resourcePath stringByAppendingPathComponent:@"bin"];
}

NSString *BundledLibPath(void) {
    NSString *resourcePath = NSBundle.mainBundle.resourcePath;
    if (resourcePath.length == 0) {
        return nil;
    }
    return [resourcePath stringByAppendingPathComponent:@"lib"];
}

NSArray<NSString *> *ToolPaths(void) {
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    NSString *bundledBinPath = BundledBinPath();
    if (bundledBinPath.length > 0) {
        [paths addObject:bundledBinPath];
    }
    [paths addObjectsFromArray:@[@"/opt/homebrew/bin", @"/usr/local/bin", @"/usr/bin", @"/bin", @"/usr/sbin", @"/sbin"]];
    return paths;
}

NSString *ToolPathString(void) {
    return [ToolPaths() componentsJoinedByString:@":"];
}

void EnsureDownloadsFolder(void) {
    [[NSFileManager defaultManager] createDirectoryAtPath:DownloadsPath()
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:nil];
}

NSString *FindExecutable(NSString *name) {
    for (NSString *directory in ToolPaths()) {
        NSString *path = [directory stringByAppendingPathComponent:name];
        if ([[NSFileManager defaultManager] isExecutableFileAtPath:path]) {
            return path;
        }
    }
    return nil;
}

BOOL HasBundledExecutable(NSString *name) {
    NSString *bundledBinPath = BundledBinPath();
    if (bundledBinPath.length == 0) {
        return NO;
    }
    NSString *path = [bundledBinPath stringByAppendingPathComponent:name];
    return [[NSFileManager defaultManager] isExecutableFileAtPath:path];
}

NSString *TrimmedString(NSString *value) {
    return [value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

NSString *LimitedString(NSString *value, NSUInteger limit) {
    if (value.length <= limit) {
        return value;
    }
    return [[value substringToIndex:limit] stringByAppendingString:@"..."];
}

void PrependEnvironmentPath(NSMutableDictionary<NSString *, NSString *> *environment, NSString *key, NSString *path) {
    if (path.length == 0 || ![[NSFileManager defaultManager] fileExistsAtPath:path]) {
        return;
    }
    NSString *existing = environment[key];
    environment[key] = existing.length > 0
        ? [NSString stringWithFormat:@"%@:%@", path, existing]
        : path;
}

NSArray<NSString *> *ProxyEnvironmentKeys(void) {
    return @[@"HTTPS_PROXY", @"HTTP_PROXY", @"ALL_PROXY", @"https_proxy", @"http_proxy", @"all_proxy"];
}

NSString *FirstProxyInEnvironment(NSDictionary<NSString *, NSString *> *environment) {
    for (NSString *key in ProxyEnvironmentKeys()) {
        NSString *value = environment[key];
        if ([value isKindOfClass:NSString.class] && TrimmedString(value).length > 0) {
            return TrimmedString(value);
        }
    }
    return nil;
}

NSString *SavedProxy(void) {
    NSString *value = [[NSUserDefaults standardUserDefaults] stringForKey:@"proxyURL"];
    if (value.length == 0) {
        return nil;
    }
    return TrimmedString(value);
}

NSString *InitialProxy(void) {
    NSString *saved = SavedProxy();
    if (saved.length > 0) {
        return saved;
    }
    return FirstProxyInEnvironment([NSProcessInfo processInfo].environment);
}

void SaveProxy(NSString *proxy) {
    NSString *trimmed = TrimmedString(proxy);
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if (trimmed.length > 0) {
        [defaults setObject:trimmed forKey:@"proxyURL"];
    } else {
        [defaults removeObjectForKey:@"proxyURL"];
    }
}

NSString *RedactedProxy(NSString *proxy) {
    NSString *trimmed = TrimmedString(proxy);
    NSURLComponents *components = [NSURLComponents componentsWithString:trimmed];
    if (components.user.length > 0 || components.password.length > 0) {
        components.user = components.user.length > 0 ? @"***" : nil;
        components.password = components.password.length > 0 ? @"***" : nil;
        return components.string ?: trimmed;
    }
    return trimmed;
}

NSMutableDictionary<NSString *, NSString *> *YtDlpEnvironment(void) {
    NSMutableDictionary<NSString *, NSString *> *environment = [[NSProcessInfo processInfo].environment mutableCopy];
    if (!environment) {
        environment = [NSMutableDictionary dictionary];
    }

    NSString *existingPath = environment[@"PATH"];
    environment[@"PATH"] = existingPath.length > 0
        ? [NSString stringWithFormat:@"%@:%@", ToolPathString(), existingPath]
        : ToolPathString();
    environment[@"HOME"] = environment[@"HOME"] ?: NSHomeDirectory();
    environment[@"USER"] = environment[@"USER"] ?: NSUserName();
    environment[@"TMPDIR"] = environment[@"TMPDIR"] ?: NSTemporaryDirectory();
    environment[@"LANG"] = environment[@"LANG"] ?: @"en_US.UTF-8";
    PrependEnvironmentPath(environment, @"DYLD_LIBRARY_PATH", BundledLibPath());
    PrependEnvironmentPath(environment, @"DYLD_FALLBACK_LIBRARY_PATH", BundledLibPath());
    return environment;
}

void ApplyProxyToEnvironment(NSMutableDictionary<NSString *, NSString *> *environment, NSString *proxy) {
    NSString *trimmed = TrimmedString(proxy);
    for (NSString *key in ProxyEnvironmentKeys()) {
        if (trimmed.length > 0) {
            environment[key] = trimmed;
        } else {
            [environment removeObjectForKey:key];
        }
    }
}

NSString *FailureSummaryFromLog(NSString *log) {
    NSArray<NSString *> *lines = [log componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
    NSArray<NSString *> *needles = @[@"ERROR:", @"Unable to", @"No video", @"HTTP Error", @"ProxyError", @"TransportError", @"Fresh cookies"];

    for (NSInteger i = (NSInteger)lines.count - 1; i >= 0; i--) {
        NSString *line = TrimmedString(lines[(NSUInteger)i]);
        if (line.length == 0) {
            continue;
        }
        for (NSString *needle in needles) {
            if ([line rangeOfString:needle options:NSCaseInsensitiveSearch].location != NSNotFound) {
                return LimitedString(line, 700);
            }
        }
    }

    for (NSInteger i = (NSInteger)lines.count - 1; i >= 0; i--) {
        NSString *line = TrimmedString(lines[(NSUInteger)i]);
        if (line.length > 0 && ![line hasPrefix:@"[download]"]) {
            return LimitedString(line, 700);
        }
    }
    return nil;
}

BOOL LogSaysNoVideo(NSString *log) {
    return [log rangeOfString:@"No video could be found in this tweet" options:NSCaseInsensitiveSearch].location != NSNotFound;
}

BOOL LogSaysDouyinNeedsCookies(NSString *log) {
    return [log rangeOfString:@"Fresh cookies" options:NSCaseInsensitiveSearch].location != NSNotFound ||
           [log rangeOfString:@"s_v_web_id" options:NSCaseInsensitiveSearch].location != NSNotFound;
}

NSString *FirstRegexGroup(NSString *text, NSArray<NSString *> *patterns) {
    for (NSString *pattern in patterns) {
        NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern
                                                                               options:NSRegularExpressionCaseInsensitive
                                                                                 error:nil];
        NSTextCheckingResult *match = [regex firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
        if (match && match.numberOfRanges >= 2) {
            return [text substringWithRange:[match rangeAtIndex:1]];
        }
    }
    return nil;
}

NSString *TweetIDFromURL(NSString *url) {
    NSString *pattern = @"/(?:status|statuses)/(\\d+)";
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern
                                                                           options:NSRegularExpressionCaseInsensitive
                                                                             error:nil];
    NSTextCheckingResult *match = [regex firstMatchInString:url options:0 range:NSMakeRange(0, url.length)];
    if (!match || match.numberOfRanges < 2) {
        return nil;
    }
    return [url substringWithRange:[match rangeAtIndex:1]];
}

NSString *DouyinVideoIDFromText(NSString *text) {
    return FirstRegexGroup(text, @[
        @"/(?:video|share/video)/(\\d{10,})",
        @"(?:video%2F|share%2Fvideo%2F)(\\d{10,})",
        @"(?:aweme_id|awemeId|modal_id|item_id)[\"'=:\\s]+(\\d{10,})",
    ]);
}

NSString *DouyinVideoURLFromID(NSString *videoID) {
    if (videoID.length == 0) {
        return nil;
    }
    return [NSString stringWithFormat:@"https://www.douyin.com/video/%@", videoID];
}

NSString *NormalizedDouyinVideoURLFromText(NSString *text) {
    return DouyinVideoURLFromID(DouyinVideoIDFromText(text));
}

NSString *ExtractTweetURL(NSString *text) {
    NSString *pattern = @"https?://(?:www\\.|mobile\\.)?(?:x\\.com|twitter\\.com)/[^\\s\"']+/status/\\d+[^\\s\"']*";
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern
                                                                           options:NSRegularExpressionCaseInsensitive
                                                                             error:nil];
    NSTextCheckingResult *match = [regex firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
    if (!match) {
        return nil;
    }
    return [text substringWithRange:match.range];
}

NSString *StripTrailingURLPunctuation(NSString *url) {
    NSCharacterSet *trailing = [NSCharacterSet characterSetWithCharactersInString:@".,;:!?)]}）】》\"'"];
    NSString *result = url;
    while (result.length > 0) {
        unichar last = [result characterAtIndex:result.length - 1];
        if (![trailing characterIsMember:last]) {
            break;
        }
        result = [result substringToIndex:result.length - 1];
    }
    return result;
}

NSString *ExtractURL(NSString *text) {
    NSString *tweetURL = ExtractTweetURL(text);
    if (tweetURL.length > 0) {
        return StripTrailingURLPunctuation(tweetURL);
    }

    NSString *pattern = @"https?://[^\\s<>\"']+";
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern
                                                                           options:NSRegularExpressionCaseInsensitive
                                                                             error:nil];
    NSTextCheckingResult *match = [regex firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
    if (!match) {
        return nil;
    }
    return StripTrailingURLPunctuation([text substringWithRange:match.range]);
}

BOOL IsXTwitterURL(NSString *url) {
    NSURLComponents *components = [NSURLComponents componentsWithString:url];
    NSString *host = components.host.lowercaseString;
    if (host.length == 0) {
        return NO;
    }
    return [host isEqualToString:@"x.com"] ||
           [host hasSuffix:@".x.com"] ||
           [host isEqualToString:@"twitter.com"] ||
           [host hasSuffix:@".twitter.com"];
}

BOOL IsDouyinURL(NSString *url) {
    NSURLComponents *components = [NSURLComponents componentsWithString:url];
    NSString *host = components.host.lowercaseString;
    if (host.length == 0) {
        return NO;
    }
    return [host isEqualToString:@"douyin.com"] ||
           [host hasSuffix:@".douyin.com"] ||
           [host isEqualToString:@"iesdouyin.com"] ||
           [host hasSuffix:@".iesdouyin.com"] ||
           [host isEqualToString:@"amemv.com"] ||
           [host hasSuffix:@".amemv.com"];
}

BOOL DouyinURLNeedsResolution(NSString *url) {
    return IsDouyinURL(url) && NormalizedDouyinVideoURLFromText(url).length == 0;
}

void CollectVideoURLs(id object, NSMutableArray<NSString *> *urls) {
    if ([object isKindOfClass:NSString.class]) {
        NSString *value = (NSString *)object;
        if ([value rangeOfString:@"https://video.twimg.com/" options:NSCaseInsensitiveSearch].location != NSNotFound &&
            ([value rangeOfString:@".mp4" options:NSCaseInsensitiveSearch].location != NSNotFound ||
             [value rangeOfString:@".m3u8" options:NSCaseInsensitiveSearch].location != NSNotFound) &&
            ![urls containsObject:value]) {
            [urls addObject:value];
        }
        return;
    }

    if ([object isKindOfClass:NSArray.class]) {
        for (id item in (NSArray *)object) {
            CollectVideoURLs(item, urls);
        }
        return;
    }

    if ([object isKindOfClass:NSDictionary.class]) {
        for (id value in [(NSDictionary *)object allValues]) {
            CollectVideoURLs(value, urls);
        }
    }
}

NSInteger VideoURLScore(NSString *url) {
    NSInteger score = 0;
    if ([url rangeOfString:@".mp4" options:NSCaseInsensitiveSearch].location != NSNotFound) {
        score += 1000000000;
    } else if ([url rangeOfString:@".m3u8" options:NSCaseInsensitiveSearch].location != NSNotFound) {
        score += 500000000;
    }

    NSString *pattern = @"/(\\d{2,5})x(\\d{2,5})/";
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern options:0 error:nil];
    NSTextCheckingResult *match = [regex firstMatchInString:url options:0 range:NSMakeRange(0, url.length)];
    if (match && match.numberOfRanges >= 3) {
        NSInteger width = [[url substringWithRange:[match rangeAtIndex:1]] integerValue];
        NSInteger height = [[url substringWithRange:[match rangeAtIndex:2]] integerValue];
        score += width * height;
    }

    return score;
}

NSString *BestVideoURLFromResolverData(NSData *data) {
    if (data.length == 0) {
        return nil;
    }

    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (!json) {
        return nil;
    }

    NSMutableArray<NSString *> *urls = [NSMutableArray array];
    CollectVideoURLs(json, urls);

    NSString *bestURL = nil;
    NSInteger bestScore = NSIntegerMin;
    for (NSString *url in urls) {
        NSInteger score = VideoURLScore(url);
        if (!bestURL || score > bestScore) {
            bestURL = url;
            bestScore = score;
        }
    }

    return bestURL;
}

NSNumber *ProgressPercent(NSString *line) {
    NSString *pattern = @"\\[download\\]\\s+([0-9]+(?:\\.[0-9]+)?)%";
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern options:0 error:nil];
    NSTextCheckingResult *match = [regex firstMatchInString:line options:0 range:NSMakeRange(0, line.length)];
    if (!match || match.numberOfRanges < 2) {
        return nil;
    }
    NSString *percent = [line substringWithRange:[match rangeAtIndex:1]];
    return @([percent doubleValue]);
}

NSDictionary<NSString *, NSDate *> *DownloadSnapshot(void) {
    EnsureDownloadsFolder();
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *downloadsPath = DownloadsPath();
    NSArray<NSString *> *names = [fm contentsOfDirectoryAtPath:downloadsPath error:nil] ?: @[];
    NSMutableDictionary<NSString *, NSDate *> *snapshot = [NSMutableDictionary dictionary];
    for (NSString *name in names) {
        if ([name hasSuffix:@".part"] || [name hasSuffix:@".ytdl"]) {
            continue;
        }
        NSString *path = [downloadsPath stringByAppendingPathComponent:name];
        NSDictionary<NSFileAttributeKey, id> *attrs = [fm attributesOfItemAtPath:path error:nil];
        if ([attrs[NSFileType] isEqualToString:NSFileTypeRegular]) {
            NSDate *modified = attrs[NSFileModificationDate];
            if (modified) {
                snapshot[path] = modified;
            }
        }
    }
    return snapshot;
}

NSString *DetectDownloadedFile(NSDictionary<NSString *, NSDate *> *before) {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *downloadsPath = DownloadsPath();
    NSArray<NSString *> *names = [fm contentsOfDirectoryAtPath:downloadsPath error:nil] ?: @[];
    NSString *bestPath = nil;
    NSDate *bestDate = nil;

    for (NSString *name in names) {
        if ([name hasSuffix:@".part"] || [name hasSuffix:@".ytdl"]) {
            continue;
        }
        NSString *path = [downloadsPath stringByAppendingPathComponent:name];
        NSDictionary<NSFileAttributeKey, id> *attrs = [fm attributesOfItemAtPath:path error:nil];
        if (![attrs[NSFileType] isEqualToString:NSFileTypeRegular]) {
            continue;
        }
        NSDate *modified = attrs[NSFileModificationDate];
        NSDate *previous = before[path];
        if (modified && (!previous || [modified compare:previous] == NSOrderedDescending)) {
            if (!bestDate || [modified compare:bestDate] == NSOrderedDescending) {
                bestDate = modified;
                bestPath = path;
            }
        }
    }
    return bestPath;
}

NSString *ExistingDownloadPath(NSString *candidate) {
    NSString *trimmed = TrimmedString(candidate);
    if (trimmed.length == 0) {
        return nil;
    }

    NSString *path = trimmed;
    if (![path isAbsolutePath]) {
        path = [DownloadsPath() stringByAppendingPathComponent:path];
    }

    BOOL isDirectory = NO;
    if ([[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:&isDirectory] && !isDirectory) {
        return path;
    }
    return nil;
}

NSString *QuotedValueAfterPrefix(NSString *line, NSString *prefix) {
    NSRange prefixRange = [line rangeOfString:prefix];
    if (prefixRange.location == NSNotFound) {
        return nil;
    }

    NSUInteger start = NSMaxRange(prefixRange);
    NSRange close = [line rangeOfString:@"\"" options:0 range:NSMakeRange(start, line.length - start)];
    if (close.location == NSNotFound || close.location <= start) {
        return nil;
    }
    return [line substringWithRange:NSMakeRange(start, close.location - start)];
}

NSString *DownloadedPathFromYtDlpLog(NSString *log) {
    NSArray<NSString *> *lines = [log componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
    for (NSInteger i = (NSInteger)lines.count - 1; i >= 0; i--) {
        NSString *line = TrimmedString(lines[(NSUInteger)i]);
        if (line.length == 0) {
            continue;
        }

        NSString *merged = QuotedValueAfterPrefix(line, @"Merging formats into \"");
        NSString *existing = ExistingDownloadPath(merged);
        if (existing) {
            return existing;
        }

        NSString *destinationPrefix = @"[download] Destination: ";
        if ([line hasPrefix:destinationPrefix]) {
            NSString *candidate = [line substringFromIndex:destinationPrefix.length];
            existing = ExistingDownloadPath(candidate);
            if (existing) {
                return existing;
            }
        }

        NSString *alreadyPrefix = @"[download] ";
        NSString *alreadySuffix = @" has already been downloaded";
        if ([line hasPrefix:alreadyPrefix] && [line hasSuffix:alreadySuffix]) {
            NSUInteger start = alreadyPrefix.length;
            NSUInteger length = line.length - alreadyPrefix.length - alreadySuffix.length;
            if (length > 0) {
                existing = ExistingDownloadPath([line substringWithRange:NSMakeRange(start, length)]);
                if (existing) {
                    return existing;
                }
            }
        }
    }
    return nil;
}

typedef NS_ENUM(NSInteger, DownloadJobState) {
    DownloadJobStateQueued,
    DownloadJobStateRunning,
    DownloadJobStateResolving,
    DownloadJobStateRetrying,
    DownloadJobStateCompleted,
    DownloadJobStateFailed,
    DownloadJobStateCanceled,
};

NSString *DownloadJobStateName(DownloadJobState state) {
    switch (state) {
        case DownloadJobStateQueued:
            return @"等待中";
        case DownloadJobStateRunning:
            return @"下载中";
        case DownloadJobStateResolving:
            return @"解析中";
        case DownloadJobStateRetrying:
            return @"重试中";
        case DownloadJobStateCompleted:
            return @"已完成";
        case DownloadJobStateFailed:
            return @"失败";
        case DownloadJobStateCanceled:
            return @"已取消";
    }
}

BOOL DownloadJobCanCancel(DownloadJobState state) {
    return state == DownloadJobStateQueued ||
           state == DownloadJobStateRunning ||
           state == DownloadJobStateResolving ||
           state == DownloadJobStateRetrying;
}

static const NSUInteger MaxConcurrentDownloads = 3;

@interface DownloadJob : NSObject
@property NSString *identifier;
@property NSString *url;
@property NSString *ytDlp;
@property NSMutableDictionary<NSString *, NSString *> *environment;
@property NSDictionary<NSString *, NSDate *> *beforeSnapshot;
@property NSString *proxy;
@property BOOL useChrome;
@property BOOL isXTwitter;
@property BOOL isDouyin;
@property DownloadJobState state;
@property double progress;
@property NSMutableString *log;
@property NSTask *task;
@property BOOL cancelRequested;
@property NSString *downloadedPath;
@property NSString *errorSummary;
@property NSView *rowView;
@property NSTextField *titleLabel;
@property NSTextField *stateLabel;
@property NSTextField *siteLabel;
@property NSProgressIndicator *progressView;
@property NSButton *logButton;
@property NSButton *cancelButton;
@end

@implementation DownloadJob

- (instancetype)initWithIdentifier:(NSString *)identifier
                                url:(NSString *)url
                              ytDlp:(NSString *)ytDlp
                        environment:(NSMutableDictionary<NSString *, NSString *> *)environment
                              proxy:(NSString *)proxy
                          useChrome:(BOOL)useChrome {
    self = [super init];
    if (self) {
        _identifier = [identifier copy];
        _url = [url copy];
        _ytDlp = [ytDlp copy];
        _environment = [environment mutableCopy];
        _proxy = [proxy copy];
        _useChrome = useChrome;
        _isXTwitter = IsXTwitterURL(url);
        _isDouyin = IsDouyinURL(url);
        _state = DownloadJobStateQueued;
        _progress = 0;
        _log = [NSMutableString string];
    }
    return self;
}

@end

NSString *DownloadJobSiteName(DownloadJob *job) {
    if (job.isXTwitter) {
        return @"X/Twitter";
    }
    if (job.isDouyin) {
        return @"抖音";
    }
    return @"通用";
}

NSColor *DownloadJobStateColor(DownloadJobState state) {
    switch (state) {
        case DownloadJobStateQueued:
            return RGB(0x64748b);
        case DownloadJobStateRunning:
            return RGB(0x0f766e);
        case DownloadJobStateResolving:
            return RGB(0x2563eb);
        case DownloadJobStateRetrying:
            return RGB(0xb45309);
        case DownloadJobStateCompleted:
            return RGB(0x15803d);
        case DownloadJobStateFailed:
            return RGB(0xb91c1c);
        case DownloadJobStateCanceled:
            return RGB(0x6b7280);
    }
}

@interface AppDelegate : NSObject <NSApplicationDelegate>
@property NSWindow *window;
@property NSTextField *urlField;
@property NSTextField *summaryLabel;
@property NSButton *chromeCheck;
@property NSTextField *proxyField;
@property NSButton *downloadButton;
@property NSStackView *jobsStack;
@property NSTextView *logView;
@property NSTextField *detailsHintLabel;
@property NSTextField *footerStatusLabel;
@property NSTextField *emptyJobsLabel;
@property NSMutableArray<DownloadJob *> *jobs;
@property NSMutableArray<DownloadJob *> *queuedJobs;
@property NSMutableArray<DownloadJob *> *runningJobs;
@property DownloadJob *selectedJob;
@property NSUInteger nextJobNumber;
- (void)resolveDouyinURLForJob:(DownloadJob *)job;
- (void)resolveTweetVideoURLForJob:(DownloadJob *)job resolverIndex:(NSUInteger)resolverIndex;
- (void)launchYtDlpForJob:(DownloadJob *)job
                      url:(NSString *)url
         originalTweetURL:(NSString *)originalTweetURL
           useSyndication:(BOOL)useSyndication
 allowSyndicationFallback:(BOOL)allowSyndicationFallback
    allowResolverFallback:(BOOL)allowResolverFallback;
@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    NativeLog(@"applicationDidFinishLaunching");
    self.jobs = [NSMutableArray array];
    self.queuedJobs = [NSMutableArray array];
    self.runningJobs = [NSMutableArray array];
    self.nextJobNumber = 1;
    [self buildWindow];
    NativeLog(@"window built");
    [self prefillFromClipboard];
    NativeLog(@"clipboard checked");
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
    NativeLog(@"window ordered front");
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    return YES;
}

- (void)buildWindow {
    NativeLog(@"buildWindow start");
    self.window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 740, 540)
                                             styleMask:(NSWindowStyleMaskTitled |
                                                        NSWindowStyleMaskClosable |
                                                        NSWindowStyleMaskMiniaturizable |
                                                        NSWindowStyleMaskResizable)
                                               backing:NSBackingStoreBuffered
                                                 defer:NO];
    self.window.title = @"通用视频下载器";
    self.window.minSize = NSMakeSize(680, 500);
    self.window.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
    self.window.titleVisibility = NSWindowTitleHidden;
    self.window.titlebarAppearsTransparent = YES;
    NativeLog(@"window object created");

    NSView *root = [[NSView alloc] initWithFrame:NSZeroRect];
    root.wantsLayer = YES;
    root.layer.backgroundColor = RGB(0xf7f4ef).CGColor;
    self.window.contentView = root;
    NativeLog(@"root view created");

    NSStackView *mainStack = [[NSStackView alloc] init];
    mainStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    mainStack.alignment = NSLayoutAttributeWidth;
    mainStack.spacing = 12;
    mainStack.translatesAutoresizingMaskIntoConstraints = NO;
    [root addSubview:mainStack];

    NSStackView *header = [[NSStackView alloc] init];
    header.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    header.alignment = NSLayoutAttributeCenterY;
    header.spacing = 10;
    header.translatesAutoresizingMaskIntoConstraints = NO;

    NSStackView *titleStack = [[NSStackView alloc] init];
    titleStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    titleStack.spacing = 2;

    NSTextField *title = Label(@"通用视频下载器", [NSFont systemFontOfSize:20 weight:NSFontWeightSemibold], RGB(0x1f2933));
    NSTextField *subtitle = Label(@"粘贴视频链接，自动处理队列、代理和站点备用方案。", [NSFont systemFontOfSize:12], RGB(0x6b7280));
    [titleStack addArrangedSubview:title];
    [titleStack addArrangedSubview:subtitle];

    NSView *headerSpacer = [[NSView alloc] init];
    [headerSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];

    NSTextField *saveLabel = Label([NSString stringWithFormat:@"下载目录  %@", DownloadsPath().stringByAbbreviatingWithTildeInPath],
                                   [NSFont systemFontOfSize:12 weight:NSFontWeightMedium],
                                   RGB(0x0f766e));
    saveLabel.toolTip = DownloadsPath();

    NSButton *openFolderButton = [NSButton buttonWithTitle:@"打开下载文件夹" target:self action:@selector(openDownloadsClicked:)];
    openFolderButton.bezelStyle = NSBezelStyleRounded;
    openFolderButton.controlSize = NSControlSizeSmall;

    [header addArrangedSubview:titleStack];
    [header addArrangedSubview:headerSpacer];
    [header addArrangedSubview:saveLabel];
    [header addArrangedSubview:openFolderButton];
    [mainStack addArrangedSubview:header];
    NativeLog(@"header added");

    NSView *controlCard = Card(RGBA(0xffffff, 0.82), 8);
    controlCard.translatesAutoresizingMaskIntoConstraints = NO;
    [controlCard setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [controlCard setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [mainStack addArrangedSubview:controlCard];

    NSStackView *controlStack = [[NSStackView alloc] init];
    controlStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    controlStack.alignment = NSLayoutAttributeWidth;
    controlStack.spacing = 10;
    controlStack.edgeInsets = NSEdgeInsetsMake(14, 14, 12, 14);
    controlStack.translatesAutoresizingMaskIntoConstraints = NO;
    [controlCard addSubview:controlStack];

    [NSLayoutConstraint activateConstraints:@[
        [controlStack.leadingAnchor constraintEqualToAnchor:controlCard.leadingAnchor],
        [controlStack.trailingAnchor constraintEqualToAnchor:controlCard.trailingAnchor],
        [controlStack.topAnchor constraintEqualToAnchor:controlCard.topAnchor],
        [controlStack.bottomAnchor constraintEqualToAnchor:controlCard.bottomAnchor],
    ]];

    NSStackView *inputRow = [[NSStackView alloc] init];
    inputRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    inputRow.alignment = NSLayoutAttributeCenterY;
    inputRow.spacing = 8;

    self.urlField = [[NSTextField alloc] init];
    self.urlField.placeholderString = @"粘贴视频链接";
    self.urlField.font = [NSFont systemFontOfSize:15];
    self.urlField.textColor = RGB(0x111827);
    self.urlField.backgroundColor = NSColor.whiteColor;
    self.urlField.bezelStyle = NSTextFieldRoundedBezel;
    self.urlField.focusRingType = NSFocusRingTypeExterior;
    [self.urlField setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [self.urlField setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];

    NSButton *pasteButton = [NSButton buttonWithTitle:@"粘贴" target:self action:@selector(pasteClicked:)];
    pasteButton.bezelStyle = NSBezelStyleRounded;
    self.downloadButton = [NSButton buttonWithTitle:@"下载" target:self action:@selector(downloadClicked:)];
    self.downloadButton.keyEquivalent = @"\r";
    self.downloadButton.bezelStyle = NSBezelStyleRounded;
    if (@available(macOS 11.0, *)) {
        self.downloadButton.controlSize = NSControlSizeLarge;
    } else {
        self.downloadButton.controlSize = NSControlSizeRegular;
    }
    self.downloadButton.bezelColor = RGB(0x0f766e);

    [inputRow addArrangedSubview:self.urlField];
    [inputRow addArrangedSubview:pasteButton];
    [inputRow addArrangedSubview:self.downloadButton];
    [controlStack addArrangedSubview:inputRow];
    NativeLog(@"input row added");

    NSStackView *optionsRow = [[NSStackView alloc] init];
    optionsRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    optionsRow.alignment = NSLayoutAttributeCenterY;
    optionsRow.spacing = 8;

    NSTextField *advancedLabel = Label(@"高级选项", [NSFont systemFontOfSize:12 weight:NSFontWeightMedium], RGB(0x64748b));
    self.chromeCheck = [NSButton checkboxWithTitle:@"使用 Chrome 登录状态" target:nil action:nil];
    self.chromeCheck.attributedTitle = [[NSAttributedString alloc] initWithString:@"使用 Chrome 登录状态"
                                                                       attributes:@{NSForegroundColorAttributeName: RGB(0x344054),
                                                                                    NSFontAttributeName: [NSFont systemFontOfSize:13]}];
    NSTextField *proxyLabel = Label(@"代理", [NSFont systemFontOfSize:12 weight:NSFontWeightMedium], RGB(0x667085));
    self.proxyField = [[NSTextField alloc] init];
    self.proxyField.placeholderString = @"http://127.0.0.1:1082";
    self.proxyField.stringValue = InitialProxy() ?: @"";
    self.proxyField.font = [NSFont systemFontOfSize:13];
    self.proxyField.textColor = RGB(0x111827);
    self.proxyField.backgroundColor = NSColor.whiteColor;
    self.proxyField.bezelStyle = NSTextFieldRoundedBezel;
    NSView *optionsSpacer = [[NSView alloc] init];
    [optionsSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];

    [optionsRow addArrangedSubview:advancedLabel];
    [optionsRow addArrangedSubview:self.chromeCheck];
    [optionsRow addArrangedSubview:proxyLabel];
    [optionsRow addArrangedSubview:self.proxyField];
    [optionsRow addArrangedSubview:optionsSpacer];
    [controlStack addArrangedSubview:optionsRow];
    NativeLog(@"options row added");

    self.summaryLabel = Label(@"准备就绪 · 粘贴链接后开始下载", [NSFont systemFontOfSize:12], RGB(0x667085));
    self.summaryLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
    [controlStack addArrangedSubview:self.summaryLabel];
    NativeLog(@"summary label added");

    NSView *taskCard = Card(RGBA(0xffffff, 0.74), 8);
    taskCard.translatesAutoresizingMaskIntoConstraints = NO;
    [taskCard setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationVertical];
    [mainStack addArrangedSubview:taskCard];

    NSStackView *taskStack = [[NSStackView alloc] init];
    taskStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    taskStack.alignment = NSLayoutAttributeWidth;
    taskStack.spacing = 8;
    taskStack.edgeInsets = NSEdgeInsetsMake(12, 12, 12, 12);
    taskStack.translatesAutoresizingMaskIntoConstraints = NO;
    [taskCard addSubview:taskStack];

    [NSLayoutConstraint activateConstraints:@[
        [taskStack.leadingAnchor constraintEqualToAnchor:taskCard.leadingAnchor],
        [taskStack.trailingAnchor constraintEqualToAnchor:taskCard.trailingAnchor],
        [taskStack.topAnchor constraintEqualToAnchor:taskCard.topAnchor],
        [taskStack.bottomAnchor constraintEqualToAnchor:taskCard.bottomAnchor],
    ]];

    NSStackView *taskHeader = [[NSStackView alloc] init];
    taskHeader.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    taskHeader.alignment = NSLayoutAttributeCenterY;

    NSTextField *taskTitle = Label(@"下载任务", [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold], RGB(0x132033));
    NSTextField *taskHint = Label(@"最多 3 个同时下载", [NSFont systemFontOfSize:12], RGB(0x98a2b3));
    NSView *taskSpacer = [[NSView alloc] init];
    [taskSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [taskHeader addArrangedSubview:taskTitle];
    [taskHeader addArrangedSubview:taskSpacer];
    [taskHeader addArrangedSubview:taskHint];
    [taskStack addArrangedSubview:taskHeader];

    NSScrollView *taskScroll = [[NSScrollView alloc] init];
    taskScroll.borderType = NSNoBorder;
    taskScroll.hasVerticalScroller = YES;
    taskScroll.translatesAutoresizingMaskIntoConstraints = NO;
    taskScroll.wantsLayer = YES;
    taskScroll.layer.cornerRadius = 8;
    taskScroll.layer.borderWidth = 1;
    taskScroll.layer.borderColor = RGBA(0x94a3b8, 0.18).CGColor;
    taskScroll.layer.backgroundColor = RGB(0xfbfbf8).CGColor;

    self.jobsStack = [[NSStackView alloc] init];
    self.jobsStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.jobsStack.alignment = NSLayoutAttributeWidth;
    self.jobsStack.spacing = 6;
    self.jobsStack.edgeInsets = NSEdgeInsetsMake(8, 8, 8, 8);
    self.jobsStack.detachesHiddenViews = YES;
    self.jobsStack.translatesAutoresizingMaskIntoConstraints = NO;
    taskScroll.documentView = self.jobsStack;

    self.emptyJobsLabel = Label(@"暂无下载任务。粘贴链接后点击“下载”。", [NSFont systemFontOfSize:13], RGB(0x94a3b8));
    self.emptyJobsLabel.alignment = NSTextAlignmentCenter;
    self.emptyJobsLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.jobsStack addArrangedSubview:self.emptyJobsLabel];

    [taskStack addArrangedSubview:taskScroll];

    NSView *logCard = Card(RGBA(0xffffff, 0.74), 8);
    logCard.translatesAutoresizingMaskIntoConstraints = NO;
    [mainStack addArrangedSubview:logCard];

    NSStackView *logStack = [[NSStackView alloc] init];
    logStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    logStack.alignment = NSLayoutAttributeWidth;
    logStack.spacing = 8;
    logStack.edgeInsets = NSEdgeInsetsMake(10, 12, 10, 12);
    logStack.translatesAutoresizingMaskIntoConstraints = NO;
    [logCard addSubview:logStack];

    [NSLayoutConstraint activateConstraints:@[
        [logStack.leadingAnchor constraintEqualToAnchor:logCard.leadingAnchor],
        [logStack.trailingAnchor constraintEqualToAnchor:logCard.trailingAnchor],
        [logStack.topAnchor constraintEqualToAnchor:logCard.topAnchor],
        [logStack.bottomAnchor constraintEqualToAnchor:logCard.bottomAnchor],
    ]];

    NSStackView *logHeader = [[NSStackView alloc] init];
    logHeader.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    logHeader.alignment = NSLayoutAttributeCenterY;

    NSTextField *activityTitle = Label(@"详情日志", [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold], RGB(0x132033));
    self.detailsHintLabel = Label(@"选择任务查看输出", [NSFont systemFontOfSize:12], RGB(0x98a2b3));
    NSView *logSpacer = [[NSView alloc] init];
    [logSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [logHeader addArrangedSubview:activityTitle];
    [logHeader addArrangedSubview:logSpacer];
    [logHeader addArrangedSubview:self.detailsHintLabel];
    [logStack addArrangedSubview:logHeader];

    NSScrollView *scroll = [[NSScrollView alloc] init];
    scroll.borderType = NSNoBorder;
    scroll.hasVerticalScroller = YES;
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.wantsLayer = YES;
    scroll.layer.cornerRadius = 8;
    scroll.layer.borderWidth = 1;
    scroll.layer.borderColor = RGBA(0x94a3b8, 0.18).CGColor;
    scroll.layer.backgroundColor = RGB(0xfbfbf8).CGColor;

    self.logView = [[NSTextView alloc] init];
    self.logView.editable = NO;
    self.logView.font = [NSFont monospacedSystemFontOfSize:12 weight:NSFontWeightRegular];
    self.logView.textColor = RGB(0x334155);
    self.logView.backgroundColor = RGB(0xfbfbf8);
    self.logView.string = @"等待下载任务...\n";
    scroll.documentView = self.logView;
    [logStack addArrangedSubview:scroll];
    NativeLog(@"scroll added");

    self.footerStatusLabel = Label(@"yt-dlp 状态检查中...", [NSFont systemFontOfSize:12], RGB(0x64748b));
    self.footerStatusLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
    [mainStack addArrangedSubview:self.footerStatusLabel];

    [NSLayoutConstraint activateConstraints:@[
        [mainStack.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:22],
        [mainStack.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-22],
        [mainStack.topAnchor constraintEqualToAnchor:root.topAnchor constant:20],
        [mainStack.bottomAnchor constraintEqualToAnchor:root.bottomAnchor constant:-16],

        [header.heightAnchor constraintEqualToConstant:46],
        [controlCard.heightAnchor constraintEqualToConstant:122],
        [logCard.heightAnchor constraintEqualToConstant:124],
        [header.widthAnchor constraintEqualToAnchor:mainStack.widthAnchor],
        [controlCard.widthAnchor constraintEqualToAnchor:mainStack.widthAnchor],
        [taskCard.widthAnchor constraintEqualToAnchor:mainStack.widthAnchor],
        [logCard.widthAnchor constraintEqualToAnchor:mainStack.widthAnchor],
        [self.footerStatusLabel.widthAnchor constraintEqualToAnchor:mainStack.widthAnchor],

        [inputRow.heightAnchor constraintEqualToConstant:38],
        [self.proxyField.widthAnchor constraintEqualToConstant:210],
        [self.urlField.widthAnchor constraintGreaterThanOrEqualToConstant:300],
        [self.jobsStack.widthAnchor constraintEqualToAnchor:taskScroll.contentView.widthAnchor],
        [self.emptyJobsLabel.widthAnchor constraintEqualToAnchor:self.jobsStack.widthAnchor],
        [self.emptyJobsLabel.heightAnchor constraintEqualToConstant:58],
        [taskScroll.heightAnchor constraintGreaterThanOrEqualToConstant:150],
        [scroll.heightAnchor constraintGreaterThanOrEqualToConstant:72],
    ]];
    [self refreshSummary];
    NativeLog(@"buildWindow end");
}

- (void)prefillFromClipboard {
    NSString *text = [[NSPasteboard generalPasteboard] stringForType:NSPasteboardTypeString];
    NSString *url = text ? ExtractURL(text) : nil;
    if (url) {
        self.urlField.stringValue = url;
        self.summaryLabel.stringValue = @"已检测到剪贴板链接，确认后可下载。";
    }
}

- (void)pasteClicked:(id)sender {
    NSString *text = [[NSPasteboard generalPasteboard] stringForType:NSPasteboardTypeString];
    if (text) {
        NSString *url = ExtractURL(text);
        self.urlField.stringValue = url ?: TrimmedString(text);
    }
    [self.window makeFirstResponder:self.urlField];
}

- (void)openDownloadsClicked:(id)sender {
    EnsureDownloadsFolder();
    [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:DownloadsPath() isDirectory:YES]];
}

- (DownloadJob *)jobForIdentifier:(NSString *)identifier {
    for (DownloadJob *job in self.jobs) {
        if ([job.identifier isEqualToString:identifier]) {
            return job;
        }
    }
    return nil;
}

- (NSView *)rowViewForJob:(DownloadJob *)job {
    NSView *row = Card(RGB(0xffffff), 8);
    row.identifier = job.identifier;
    row.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *title = Label(@"", [NSFont systemFontOfSize:12 weight:NSFontWeightMedium], RGB(0x111827));
    title.lineBreakMode = NSLineBreakByTruncatingMiddle;
    title.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *site = Label(@"", [NSFont systemFontOfSize:11 weight:NSFontWeightMedium], RGB(0x64748b));
    site.lineBreakMode = NSLineBreakByTruncatingTail;
    site.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *state = Label(@"", [NSFont systemFontOfSize:11 weight:NSFontWeightMedium], RGB(0x667085));
    state.lineBreakMode = NSLineBreakByTruncatingTail;
    state.translatesAutoresizingMaskIntoConstraints = NO;

    NSProgressIndicator *progress = [[NSProgressIndicator alloc] init];
    progress.indeterminate = NO;
    progress.minValue = 0;
    progress.maxValue = 100;
    progress.doubleValue = 0;
    progress.translatesAutoresizingMaskIntoConstraints = NO;

    NSButton *logButton = [NSButton buttonWithTitle:@"详情" target:self action:@selector(selectJobClicked:)];
    logButton.identifier = job.identifier;
    logButton.bezelStyle = NSBezelStyleRounded;
    logButton.controlSize = NSControlSizeSmall;
    logButton.translatesAutoresizingMaskIntoConstraints = NO;

    NSButton *cancelButton = [NSButton buttonWithTitle:@"取消" target:self action:@selector(cancelJobClicked:)];
    cancelButton.identifier = job.identifier;
    cancelButton.bezelStyle = NSBezelStyleRounded;
    cancelButton.controlSize = NSControlSizeSmall;
    cancelButton.translatesAutoresizingMaskIntoConstraints = NO;

    [row addSubview:title];
    [row addSubview:site];
    [row addSubview:state];
    [row addSubview:progress];
    [row addSubview:logButton];
    [row addSubview:cancelButton];

    job.rowView = row;
    job.titleLabel = title;
    job.siteLabel = site;
    job.stateLabel = state;
    job.progressView = progress;
    job.logButton = logButton;
    job.cancelButton = cancelButton;

    [NSLayoutConstraint activateConstraints:@[
        [row.heightAnchor constraintEqualToConstant:74],

        [logButton.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-10],
        [logButton.topAnchor constraintEqualToAnchor:row.topAnchor constant:11],
        [logButton.widthAnchor constraintEqualToConstant:58],
        [logButton.heightAnchor constraintEqualToConstant:24],

        [cancelButton.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-10],
        [cancelButton.topAnchor constraintEqualToAnchor:logButton.bottomAnchor constant:4],
        [cancelButton.widthAnchor constraintEqualToConstant:58],
        [cancelButton.heightAnchor constraintEqualToConstant:24],

        [title.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:12],
        [title.trailingAnchor constraintEqualToAnchor:logButton.leadingAnchor constant:-10],
        [title.topAnchor constraintEqualToAnchor:row.topAnchor constant:10],

        [site.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [site.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:4],
        [site.widthAnchor constraintLessThanOrEqualToConstant:76],

        [state.leadingAnchor constraintEqualToAnchor:site.trailingAnchor constant:8],
        [state.trailingAnchor constraintEqualToAnchor:title.trailingAnchor],
        [state.centerYAnchor constraintEqualToAnchor:site.centerYAnchor],

        [progress.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [progress.trailingAnchor constraintEqualToAnchor:cancelButton.leadingAnchor constant:-10],
        [progress.bottomAnchor constraintEqualToAnchor:row.bottomAnchor constant:-10],
        [progress.heightAnchor constraintEqualToConstant:6],
    ]];

    [self refreshJobRow:job];
    return row;
}

- (NSString *)statusTextForJob:(DownloadJob *)job {
    switch (job.state) {
        case DownloadJobStateQueued:
            return @"等待中";
        case DownloadJobStateRunning:
            return [NSString stringWithFormat:@"下载中 %.1f%%", job.progress];
        case DownloadJobStateResolving:
            return job.isDouyin ? @"解析抖音分享链接" : @"解析公开备用方案";
        case DownloadJobStateRetrying:
            return @"正在使用备用方案重试";
        case DownloadJobStateCompleted:
            if (job.downloadedPath.length > 0) {
                return [NSString stringWithFormat:@"已完成：%@", job.downloadedPath.lastPathComponent];
            }
            return @"已完成";
        case DownloadJobStateFailed:
            return job.errorSummary.length > 0 ? [NSString stringWithFormat:@"失败：%@", job.errorSummary] : @"失败";
        case DownloadJobStateCanceled:
            return @"已取消";
    }
}

- (void)refreshJobRow:(DownloadJob *)job {
    NSString *title = job.downloadedPath.length > 0 ? job.downloadedPath.lastPathComponent : job.url;
    job.titleLabel.stringValue = [NSString stringWithFormat:@"#%@  %@", job.identifier, title];
    job.siteLabel.stringValue = DownloadJobSiteName(job);
    job.stateLabel.stringValue = LimitedString([self statusTextForJob:job], 140);
    job.stateLabel.textColor = DownloadJobStateColor(job.state);
    job.progressView.doubleValue = job.progress;
    job.cancelButton.enabled = DownloadJobCanCancel(job.state);
    job.logButton.title = job == self.selectedJob ? @"正在查看" : @"详情";
    job.cancelButton.title = @"取消";

    if (job.rowView.layer) {
        BOOL selected = job == self.selectedJob;
        job.rowView.layer.backgroundColor = (selected ? RGB(0xecfdf5) : RGB(0xffffff)).CGColor;
        job.rowView.layer.borderColor = (selected ? RGB(0x0f766e) : RGBA(0x94a3b8, 0.20)).CGColor;
    }
}

- (void)refreshSummary {
    NSString *ytDlpStatus = FindExecutable(@"yt-dlp") ? @"yt-dlp 已就绪" : @"未找到 yt-dlp";
    if (self.jobs.count == 0) {
        self.summaryLabel.stringValue = @"准备就绪 · 粘贴链接后开始下载";
        self.footerStatusLabel.stringValue = [NSString stringWithFormat:@"%@ · 下载目录 %@", ytDlpStatus, DownloadsPath().stringByAbbreviatingWithTildeInPath];
        return;
    }

    NSUInteger completed = 0;
    NSUInteger failed = 0;
    NSUInteger canceled = 0;
    for (DownloadJob *job in self.jobs) {
        if (job.state == DownloadJobStateCompleted) {
            completed++;
        } else if (job.state == DownloadJobStateFailed) {
            failed++;
        } else if (job.state == DownloadJobStateCanceled) {
            canceled++;
        }
    }

    NSString *summary = [NSString stringWithFormat:@"%lu 个下载中 · %lu 个等待中 · %lu 个已完成 · %lu 个失败 · %lu 个已取消",
                         (unsigned long)self.runningJobs.count,
                         (unsigned long)self.queuedJobs.count,
                         (unsigned long)completed,
                         (unsigned long)failed,
                         (unsigned long)canceled];
    self.summaryLabel.stringValue = summary;
    self.footerStatusLabel.stringValue = [NSString stringWithFormat:@"%@ · %@", summary, ytDlpStatus];
}

- (void)refreshDisplayedLog {
    if (!self.selectedJob) {
        self.detailsHintLabel.stringValue = @"选择任务查看输出";
        self.logView.string = @"等待下载任务...\n";
        return;
    }

    self.detailsHintLabel.stringValue = [NSString stringWithFormat:@"正在查看 #%@", self.selectedJob.identifier];
    self.logView.string = self.selectedJob.log.length > 0 ? self.selectedJob.log : @"暂无输出。\n";
    [self.logView scrollToEndOfDocument:nil];
}

- (void)selectJob:(DownloadJob *)job {
    self.selectedJob = job;
    for (DownloadJob *candidate in self.jobs) {
        [self refreshJobRow:candidate];
    }
    [self refreshDisplayedLog];
}

- (void)selectJobClicked:(id)sender {
    DownloadJob *job = [self jobForIdentifier:[(NSButton *)sender identifier]];
    if (job) {
        [self selectJob:job];
    }
}

- (void)appendLog:(NSString *)text forJob:(DownloadJob *)job {
    if (text.length == 0) {
        return;
    }

    [job.log appendString:text];
    if (job == self.selectedJob) {
        [self refreshDisplayedLog];
    }
}

- (void)finishJob:(DownloadJob *)job {
    job.task = nil;
    [self.runningJobs removeObject:job];
    [self refreshJobRow:job];
    [self refreshSummary];
    if (job == self.selectedJob) {
        [self refreshDisplayedLog];
    }
    [self scheduleDownloads];
}

- (void)scheduleDownloads {
    while (self.runningJobs.count < MaxConcurrentDownloads && self.queuedJobs.count > 0) {
        DownloadJob *job = self.queuedJobs.firstObject;
        [self.queuedJobs removeObjectAtIndex:0];
        if (job.cancelRequested || job.state == DownloadJobStateCanceled) {
            continue;
        }

        [self.runningJobs addObject:job];
        [self startJob:job];
    }
    [self refreshSummary];
}

- (void)startJob:(DownloadJob *)job {
    job.progress = 0;
    job.state = DownloadJobStateRunning;
    [self refreshJobRow:job];
    [self refreshSummary];

    [self appendLog:@"开始运行 yt-dlp...\n" forJob:job];
    [self appendLog:[NSString stringWithFormat:@"链接: %@\n", job.url] forJob:job];
    [self appendLog:[NSString stringWithFormat:@"yt-dlp: %@\n", job.ytDlp] forJob:job];
    [self appendLog:[NSString stringWithFormat:@"代理: %@\n", job.proxy.length > 0 ? RedactedProxy(job.proxy) : @"无"] forJob:job];
    NSString *siteMode = job.isXTwitter
        ? @"X/Twitter 专用备用方案"
        : (job.isDouyin ? @"抖音链接规范化" : @"通用 yt-dlp");
    [self appendLog:[NSString stringWithFormat:@"站点模式: %@\n", siteMode] forJob:job];

    if (job.isDouyin) {
        NSString *normalized = NormalizedDouyinVideoURLFromText(job.url);
        if (normalized.length > 0 && ![normalized isEqualToString:job.url]) {
            [self appendLog:[NSString stringWithFormat:@"已规范化抖音链接: %@\n", normalized] forJob:job];
            job.url = normalized;
            [self refreshJobRow:job];
        } else if (DouyinURLNeedsResolution(job.url)) {
            [self resolveDouyinURLForJob:job];
            return;
        }
    }

    [self launchYtDlpForJob:job
                        url:job.url
           originalTweetURL:job.url
             useSyndication:NO
   allowSyndicationFallback:job.isXTwitter
      allowResolverFallback:job.isXTwitter];
}

- (void)cancelJobClicked:(id)sender {
    DownloadJob *job = [self jobForIdentifier:[(NSButton *)sender identifier]];
    if (!job || !DownloadJobCanCancel(job.state)) {
        return;
    }

    job.cancelRequested = YES;
    [self appendLog:@"\n用户已取消。\n" forJob:job];

    if (job.state == DownloadJobStateQueued) {
        [self.queuedJobs removeObject:job];
        job.state = DownloadJobStateCanceled;
        [self refreshJobRow:job];
        [self refreshSummary];
        return;
    }

    job.state = DownloadJobStateCanceled;
    [self refreshJobRow:job];
    [self refreshSummary];
    if (job.task.isRunning) {
        [job.task terminate];
    } else {
        [self finishJob:job];
    }
}

- (NSMutableArray<NSString *> *)ytDlpArgumentsForURL:(NSString *)url
                                               proxy:(NSString *)proxy
                                           useChrome:(BOOL)useChrome
                                      useSyndication:(BOOL)useSyndication {
    NSMutableArray<NSString *> *arguments = [@[
        @"--no-playlist",
        @"--format", @"bv*+ba/b",
        @"--merge-output-format", @"mp4",
        @"--newline",
        @"--progress",
        @"--concurrent-fragments", @"4",
        @"--trim-filenames", @"180",
        @"--paths", DownloadsPath(),
        @"--output", @"%(extractor)s-%(id)s-%(title).100s.%(ext)s",
    ] mutableCopy];

    if (HasBundledExecutable(@"ffmpeg")) {
        [arguments addObjectsFromArray:@[@"--ffmpeg-location", BundledBinPath()]];
    }
    if (useChrome) {
        [arguments addObjectsFromArray:@[@"--cookies-from-browser", @"chrome"]];
    }
    if (proxy.length > 0) {
        [arguments addObjectsFromArray:@[@"--proxy", proxy]];
    }
    if (useSyndication) {
        [arguments addObjectsFromArray:@[@"--extractor-args", @"twitter:api=syndication"]];
    }
    [arguments addObject:url];
    return arguments;
}

- (void)resolveDouyinURLForJob:(DownloadJob *)job {
    NSString *curl = FindExecutable(@"curl");
    if (!curl) {
        job.state = DownloadJobStateFailed;
        job.errorSummary = @"这台 Mac 上找不到 curl，无法解析抖音分享链接。";
        [self appendLog:[NSString stringWithFormat:@"失败：%@\n", job.errorSummary] forJob:job];
        [self finishJob:job];
        return;
    }

    job.state = DownloadJobStateResolving;
    job.progress = 0;
    [self refreshJobRow:job];
    [self appendLog:@"检测到抖音分享链接，正在解析最终视频链接...\n" forJob:job];

    NSMutableArray<NSString *> *arguments = [@[
        @"-L",
        @"-sS",
        @"--max-time", @"30",
        @"-o", @"/dev/null",
        @"-A", @"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126 Safari/537.36",
        @"-w", @"%{url_effective}",
    ] mutableCopy];
    if (job.proxy.length > 0) {
        [arguments addObjectsFromArray:@[@"--proxy", job.proxy]];
    }
    [arguments addObject:job.url];

    NSTask *task = [[NSTask alloc] init];
    task.executableURL = [NSURL fileURLWithPath:curl];
    task.currentDirectoryURL = [NSURL fileURLWithPath:AppRootPath() isDirectory:YES];
    task.environment = job.environment;
    task.arguments = arguments;

    NSPipe *pipe = [NSPipe pipe];
    task.standardOutput = pipe;
    task.standardError = pipe;

    __weak typeof(self) weakSelf = self;
    task.terminationHandler = ^(NSTask *finished) {
        NSData *data = [pipe.fileHandleForReading readDataToEndOfFile];
        NSString *output = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";

        dispatch_async(dispatch_get_main_queue(), ^{
            job.task = nil;
            if (job.cancelRequested) {
                job.state = DownloadJobStateCanceled;
                [weakSelf finishJob:job];
                return;
            }

            NSString *normalized = finished.terminationStatus == 0 ? NormalizedDouyinVideoURLFromText(output) : nil;
            if (normalized.length > 0) {
                [weakSelf appendLog:[NSString stringWithFormat:@"已解析抖音链接: %@\n", normalized] forJob:job];
                job.url = normalized;
                job.state = DownloadJobStateRunning;
                job.progress = 0;
                [weakSelf refreshJobRow:job];
                [weakSelf launchYtDlpForJob:job
                                        url:job.url
                           originalTweetURL:job.url
                             useSyndication:NO
                   allowSyndicationFallback:NO
                     allowResolverFallback:NO];
                return;
            }

            NSString *line = FailureSummaryFromLog(output) ?: TrimmedString(output);
            job.state = DownloadJobStateFailed;
            job.errorSummary = line.length > 0
                ? [NSString stringWithFormat:@"无法解析抖音视频链接：%@", LimitedString(line, 300)]
                : @"无法把这个抖音分享链接解析成单个视频。请先在 Chrome 打开它，再粘贴最终的 www.douyin.com/video/... 链接。";
            [weakSelf appendLog:[NSString stringWithFormat:@"失败：%@\n", job.errorSummary] forJob:job];
            [weakSelf finishJob:job];
        });
    };

    job.task = task;
    NSError *error = nil;
    if (![task launchAndReturnError:&error]) {
        job.task = nil;
        job.state = DownloadJobStateFailed;
        job.errorSummary = error.localizedDescription;
        [self appendLog:[NSString stringWithFormat:@"解析抖音链接失败：%@\n", error.localizedDescription] forJob:job];
        [self finishJob:job];
    }
}

- (void)resolveTweetVideoURLForJob:(DownloadJob *)job resolverIndex:(NSUInteger)resolverIndex {
    NSString *tweetURL = job.url;
    NSString *tweetID = TweetIDFromURL(tweetURL);
    NSArray<NSString *> *resolverNames = @[@"fxtwitter", @"vxtwitter"];
    NSArray<NSString *> *resolverURLs = tweetID ? @[
        [NSString stringWithFormat:@"https://api.fxtwitter.com/status/%@", tweetID],
        [NSString stringWithFormat:@"https://api.vxtwitter.com/status/%@", tweetID],
    ] : @[];

    if (!tweetID || resolverIndex >= resolverURLs.count) {
        job.state = DownloadJobStateFailed;
        job.errorSummary = job.useChrome
            ? @"X API 和公开解析备用方案都没有返回可下载视频。"
            : @"X API 和公开解析备用方案都没有返回可下载视频。如果浏览器里能打开，请启用“使用 Chrome 登录状态”后重试。";
        [self appendLog:[NSString stringWithFormat:@"失败：%@\n", job.errorSummary] forJob:job];
        [self finishJob:job];
        return;
    }

    NSString *curl = FindExecutable(@"curl");
    if (!curl) {
        job.state = DownloadJobStateFailed;
        job.errorSummary = @"这台 Mac 上找不到 curl，无法运行公开解析备用方案。";
        [self appendLog:[NSString stringWithFormat:@"失败：%@\n", job.errorSummary] forJob:job];
        [self finishJob:job];
        return;
    }

    NSString *resolverName = resolverNames[resolverIndex];
    NSString *resolverURL = resolverURLs[resolverIndex];
    job.state = DownloadJobStateResolving;
    job.progress = 0;
    [self refreshJobRow:job];
    [self appendLog:[NSString stringWithFormat:@"公开解析备用方案: %@\n", resolverName] forJob:job];

    NSMutableArray<NSString *> *arguments = [@[
        @"-L",
        @"-sS",
        @"--fail",
        @"--max-time", @"30",
        @"-A", @"XVideoDownloader/1.0",
    ] mutableCopy];
    if (job.proxy.length > 0) {
        [arguments addObjectsFromArray:@[@"--proxy", job.proxy]];
    }
    [arguments addObject:resolverURL];

    NSTask *task = [[NSTask alloc] init];
    task.executableURL = [NSURL fileURLWithPath:curl];
    task.currentDirectoryURL = [NSURL fileURLWithPath:AppRootPath() isDirectory:YES];
    task.environment = job.environment;
    task.arguments = arguments;

    NSPipe *pipe = [NSPipe pipe];
    task.standardOutput = pipe;
    task.standardError = pipe;

    __weak typeof(self) weakSelf = self;
    task.terminationHandler = ^(NSTask *finished) {
        NSData *data = [pipe.fileHandleForReading readDataToEndOfFile];
        NSString *output = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
        NSString *directURL = finished.terminationStatus == 0 ? BestVideoURLFromResolverData(data) : nil;

        dispatch_async(dispatch_get_main_queue(), ^{
            if (job.cancelRequested) {
                job.state = DownloadJobStateCanceled;
                [weakSelf finishJob:job];
                return;
            }

            job.task = nil;

            if (directURL.length > 0) {
                [weakSelf appendLog:[NSString stringWithFormat:@"已通过 %@ 解析到视频直链。\n", resolverName] forJob:job];
                job.state = DownloadJobStateRunning;
                job.progress = 0;
                [weakSelf refreshJobRow:job];
                [weakSelf launchYtDlpForJob:job
                                        url:directURL
                           originalTweetURL:tweetURL
                             useSyndication:NO
                   allowSyndicationFallback:NO
                     allowResolverFallback:NO];
                return;
            }

            NSString *line = FailureSummaryFromLog(output) ?: TrimmedString(output);
            if (line.length > 0) {
                [weakSelf appendLog:[NSString stringWithFormat:@"%@ 未返回视频：%@\n", resolverName, LimitedString(line, 300)] forJob:job];
            } else {
                [weakSelf appendLog:[NSString stringWithFormat:@"%@ 未返回视频。\n", resolverName] forJob:job];
            }
            [weakSelf resolveTweetVideoURLForJob:job resolverIndex:resolverIndex + 1];
        });
    };

    job.task = task;
    NSError *error = nil;
    if (![task launchAndReturnError:&error]) {
        job.task = nil;
        [self appendLog:[NSString stringWithFormat:@"%@ 解析器启动失败：%@\n", resolverName, error.localizedDescription] forJob:job];
        [self resolveTweetVideoURLForJob:job resolverIndex:resolverIndex + 1];
    }
}

- (void)launchYtDlpForJob:(DownloadJob *)job
                      url:(NSString *)url
         originalTweetURL:(NSString *)originalTweetURL
           useSyndication:(BOOL)useSyndication
 allowSyndicationFallback:(BOOL)allowSyndicationFallback
   allowResolverFallback:(BOOL)allowResolverFallback {
    job.beforeSnapshot = DownloadSnapshot();
    BOOL useChromeForAttempt = (IsXTwitterURL(originalTweetURL) && !IsXTwitterURL(url)) ? NO : job.useChrome;
    NSMutableArray<NSString *> *arguments = [self ytDlpArgumentsForURL:url
                                                                 proxy:job.proxy
                                                             useChrome:useChromeForAttempt
                                                        useSyndication:useSyndication];
    if (IsXTwitterURL(url)) {
        [self appendLog:[NSString stringWithFormat:@"Twitter API 模式: %@\n", useSyndication ? @"syndication 备用方案" : @"default GraphQL"] forJob:job];
    } else if (IsXTwitterURL(originalTweetURL)) {
        [self appendLog:@"下载模式: 已解析媒体直链\n" forJob:job];
    } else {
        [self appendLog:@"下载模式: 通用 yt-dlp\n" forJob:job];
    }

    NSTask *task = [[NSTask alloc] init];
    task.executableURL = [NSURL fileURLWithPath:job.ytDlp];
    task.currentDirectoryURL = [NSURL fileURLWithPath:AppRootPath() isDirectory:YES];
    task.environment = job.environment;
    task.arguments = arguments;

    NSPipe *pipe = [NSPipe pipe];
    task.standardOutput = pipe;
    task.standardError = pipe;

    __weak typeof(self) weakSelf = self;
    pipe.fileHandleForReading.readabilityHandler = ^(NSFileHandle *handle) {
        NSData *data = handle.availableData;
        if (data.length == 0) {
            return;
        }
        NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        if (!text) {
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf appendLog:text forJob:job];
            NSArray<NSString *> *lines = [text componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
            for (NSString *line in lines) {
                NSNumber *percent = ProgressPercent(line);
                if (percent) {
                    job.progress = percent.doubleValue;
                    if (job.state != DownloadJobStateCanceled) {
                        job.state = DownloadJobStateRunning;
                    }
                    [weakSelf refreshJobRow:job];
                }
            }
        });
    };

    task.terminationHandler = ^(NSTask *finished) {
        pipe.fileHandleForReading.readabilityHandler = nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            job.task = nil;
            if (job.cancelRequested || job.state == DownloadJobStateCanceled) {
                job.state = DownloadJobStateCanceled;
                [weakSelf finishJob:job];
                return;
            }

            if (finished.terminationStatus == 0) {
                NSString *downloaded = DownloadedPathFromYtDlpLog(job.log) ?: DetectDownloadedFile(job.beforeSnapshot);
                job.state = DownloadJobStateCompleted;
                job.progress = 100;
                job.downloadedPath = downloaded;
                if (downloaded.length > 0) {
                    [weakSelf appendLog:[NSString stringWithFormat:@"已完成: %@\n", downloaded.lastPathComponent] forJob:job];
                } else {
                    [weakSelf appendLog:@"已完成。请查看下载文件夹。\n" forJob:job];
                }
                [weakSelf finishJob:job];
            } else if (allowSyndicationFallback && LogSaysNoVideo(job.log)) {
                [weakSelf appendLog:@"\n默认 Twitter API 没有找到视频，正在用 syndication API 重试...\n" forJob:job];
                job.state = DownloadJobStateRetrying;
                job.progress = 0;
                [weakSelf refreshJobRow:job];
                [weakSelf launchYtDlpForJob:job
                                        url:url
                           originalTweetURL:originalTweetURL
                             useSyndication:YES
                   allowSyndicationFallback:NO
                     allowResolverFallback:allowResolverFallback];
            } else if (allowResolverFallback && LogSaysNoVideo(job.log)) {
                [weakSelf appendLog:@"\nX API 没有找到视频，正在尝试公开解析备用方案...\n" forJob:job];
                job.state = DownloadJobStateResolving;
                job.progress = 0;
                [weakSelf refreshJobRow:job];
                [weakSelf resolveTweetVideoURLForJob:job resolverIndex:0];
            } else {
                NSString *summary = FailureSummaryFromLog(job.log);
                NSString *message = [NSString stringWithFormat:@"yt-dlp 退出，代码 %d。", finished.terminationStatus];
                if (summary.length > 0) {
                    message = [message stringByAppendingFormat:@"\n\n%@", summary];
                }
                if (job.isDouyin && LogSaysDouyinNeedsCookies(job.log)) {
                    message = @"这个抖音视频需要新的浏览器验证 cookies。";
                    if (!job.useChrome) {
                        message = [message stringByAppendingString:@" 请先在 Chrome 打开视频并完成验证，然后启用“使用 Chrome 登录状态”后重新添加链接。"];
                    } else {
                        message = [message stringByAppendingString:@" 请先在 Chrome 打开视频并完成验证后重试。如果 Chrome 使用了不同资料，请先用默认 Chrome 资料打开链接。"];
                    }
                } else if (!IsXTwitterURL(originalTweetURL)) {
                    if (!useChromeForAttempt) {
                        message = [message stringByAppendingString:@"\n\n如果这个页面需要登录，请启用“使用 Chrome 登录状态”后重试。"];
                    }
                    message = [message stringByAppendingString:@"\n\n有些网站无法下载，尤其是 DRM 保护或只在 App 内播放的视频。"];
                }
                job.state = DownloadJobStateFailed;
                job.errorSummary = summary.length > 0 ? summary : [NSString stringWithFormat:@"yt-dlp 退出，代码 %d", finished.terminationStatus];
                [weakSelf appendLog:[NSString stringWithFormat:@"\n失败：%@\n", message] forJob:job];
                [weakSelf finishJob:job];
            }
        });
    };

    NSError *error = nil;
    job.task = task;
    if (![task launchAndReturnError:&error]) {
        job.task = nil;
        job.state = DownloadJobStateFailed;
        job.errorSummary = error.localizedDescription;
        [self appendLog:[NSString stringWithFormat:@"启动 yt-dlp 失败：%@\n", error.localizedDescription] forJob:job];
        [self finishJob:job];
    }
}

- (void)downloadClicked:(id)sender {
    NSString *url = ExtractURL(self.urlField.stringValue);
    if (!url) {
        [self showAlert:@"链接无效" message:@"请先粘贴一个有效的视频页面链接。"];
        [self.window makeFirstResponder:self.urlField];
        return;
    }

    NSString *ytDlp = FindExecutable(@"yt-dlp");
    if (!ytDlp) {
        [self showAlert:@"找不到 yt-dlp" message:@"没有在 App 内置工具目录、/opt/homebrew/bin 或 /usr/local/bin 找到 yt-dlp。"];
        return;
    }

    NSMutableDictionary<NSString *, NSString *> *environment = YtDlpEnvironment();
    NSString *proxy = TrimmedString(self.proxyField.stringValue);
    SaveProxy(proxy);
    ApplyProxyToEnvironment(environment, proxy);

    NSString *identifier = [NSString stringWithFormat:@"%lu", (unsigned long)self.nextJobNumber++];
    DownloadJob *job = [[DownloadJob alloc] initWithIdentifier:identifier
                                                           url:url
                                                         ytDlp:ytDlp
                                                   environment:environment
                                                         proxy:proxy
                                                     useChrome:self.chromeCheck.state == NSControlStateValueOn];
    [self.jobs addObject:job];
    [self.queuedJobs addObject:job];
    if (self.emptyJobsLabel) {
        self.emptyJobsLabel.hidden = YES;
    }
    [self.jobsStack addArrangedSubview:[self rowViewForJob:job]];
    [self selectJob:job];
    [self appendLog:[NSString stringWithFormat:@"已加入队列。等待空闲下载位（最多 %lu 个同时下载）。\n", (unsigned long)MaxConcurrentDownloads] forJob:job];
    self.urlField.stringValue = @"";
    [self refreshSummary];
    [self scheduleDownloads];
}

- (void)showAlert:(NSString *)title message:(NSString *)message {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = title;
    alert.informativeText = message;
    alert.alertStyle = NSAlertStyleWarning;
    [alert addButtonWithTitle:@"确定"];
    [alert beginSheetModalForWindow:self.window completionHandler:nil];
}

@end

int main(int argc, const char * argv[]) {
    @autoreleasepool {
        NSSetUncaughtExceptionHandler(&NativeExceptionHandler);
        NativeLog(@"main start");
        NSApplication *app = [NSApplication sharedApplication];
        app.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
        InstallMainMenu();
        static AppDelegate *delegate = nil;
        delegate = [[AppDelegate alloc] init];
        app.delegate = delegate;
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        NativeLog(@"app run");
        [app run];
        NativeLog(@"app returned");
    }
    return 0;
}
