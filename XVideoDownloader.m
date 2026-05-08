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
    view.layer.borderColor = RGB(0xd7dde8).CGColor;
    return view;
}

void InstallMainMenu(void) {
    NSMenu *mainMenu = [[NSMenu alloc] initWithTitle:@""];

    NSMenuItem *appMenuItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:@"Universal Video Downloader"];
    [appMenu addItemWithTitle:@"Quit Universal Video Downloader" action:@selector(terminate:) keyEquivalent:@"q"];
    appMenuItem.submenu = appMenu;
    [mainMenu addItem:appMenuItem];

    NSMenuItem *editMenuItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    NSMenu *editMenu = [[NSMenu alloc] initWithTitle:@"Edit"];
    [editMenu addItemWithTitle:@"Cut" action:@selector(cut:) keyEquivalent:@"x"];
    [editMenu addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@"c"];
    [editMenu addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@"v"];
    [editMenu addItemWithTitle:@"Select All" action:@selector(selectAll:) keyEquivalent:@"a"];
    editMenuItem.submenu = editMenu;
    [mainMenu addItem:editMenuItem];

    NSApp.mainMenu = mainMenu;
}

NSArray<NSString *> *ToolPaths(void) {
    return @[@"/opt/homebrew/bin", @"/usr/local/bin", @"/usr/bin", @"/bin", @"/usr/sbin", @"/sbin"];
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

NSString *TrimmedString(NSString *value) {
    return [value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

NSString *LimitedString(NSString *value, NSUInteger limit) {
    if (value.length <= limit) {
        return value;
    }
    return [[value substringToIndex:limit] stringByAppendingString:@"..."];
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
    NSArray<NSString *> *needles = @[@"ERROR:", @"Unable to", @"No video", @"HTTP Error", @"ProxyError", @"TransportError"];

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

@interface AppDelegate : NSObject <NSApplicationDelegate>
@property NSWindow *window;
@property NSTextField *urlField;
@property NSTextField *statusLabel;
@property NSButton *chromeCheck;
@property NSTextField *proxyField;
@property NSButton *downloadButton;
@property NSProgressIndicator *progress;
@property NSTextView *logView;
@property NSTask *task;
- (void)resolveTweetVideoURL:(NSString *)tweetURL
                       ytDlp:(NSString *)ytDlp
                 environment:(NSDictionary<NSString *, NSString *> *)environment
                      before:(NSDictionary<NSString *, NSDate *> *)before
                       proxy:(NSString *)proxy
                   useChrome:(BOOL)useChrome
               resolverIndex:(NSUInteger)resolverIndex;
- (void)launchYtDlpForURL:(NSString *)url
         originalTweetURL:(NSString *)originalTweetURL
                    ytDlp:(NSString *)ytDlp
              environment:(NSDictionary<NSString *, NSString *> *)environment
                   before:(NSDictionary<NSString *, NSDate *> *)before
                    proxy:(NSString *)proxy
                useChrome:(BOOL)useChrome
           useSyndication:(BOOL)useSyndication
 allowSyndicationFallback:(BOOL)allowSyndicationFallback
    allowResolverFallback:(BOOL)allowResolverFallback;
@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    NativeLog(@"applicationDidFinishLaunching");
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
    self.window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 900, 560)
                                             styleMask:(NSWindowStyleMaskTitled |
                                                        NSWindowStyleMaskClosable |
                                                        NSWindowStyleMaskMiniaturizable |
                                                        NSWindowStyleMaskResizable)
                                               backing:NSBackingStoreBuffered
                                                 defer:NO];
    self.window.title = @"Universal Video Downloader";
    self.window.minSize = NSMakeSize(760, 500);
    self.window.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
    NativeLog(@"window object created");

    NSView *root = [[NSView alloc] initWithFrame:NSZeroRect];
    root.wantsLayer = YES;
    root.layer.backgroundColor = RGB(0xf3f6fb).CGColor;
    self.window.contentView = root;
    NativeLog(@"root view created");

    NSStackView *header = [[NSStackView alloc] init];
    header.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    header.alignment = NSLayoutAttributeCenterY;
    header.spacing = 12;
    header.translatesAutoresizingMaskIntoConstraints = NO;

    NSStackView *titleStack = [[NSStackView alloc] init];
    titleStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    titleStack.spacing = 4;

    NSTextField *title = Label(@"Universal Video Downloader", [NSFont boldSystemFontOfSize:25], RGB(0x132033));
    NSTextField *subtitle = Label(@"Paste any video page URL. X/Twitter gets extra fallbacks.", [NSFont systemFontOfSize:13], RGB(0x667085));
    [titleStack addArrangedSubview:title];
    [titleStack addArrangedSubview:subtitle];

    NSView *headerSpacer = [[NSView alloc] init];
    [headerSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];

    NSTextField *saveLabel = Label(@"Local folder", [NSFont systemFontOfSize:12 weight:NSFontWeightMedium], RGB(0x0f766e));
    saveLabel.toolTip = DownloadsPath();

    [header addArrangedSubview:titleStack];
    [header addArrangedSubview:headerSpacer];
    [header addArrangedSubview:saveLabel];
    [root addSubview:header];
    NativeLog(@"header added");

    NSView *controlCard = Card(NSColor.whiteColor, 14);
    controlCard.translatesAutoresizingMaskIntoConstraints = NO;
    [controlCard setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [controlCard setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [root addSubview:controlCard];

    NSStackView *controlStack = [[NSStackView alloc] init];
    controlStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    controlStack.alignment = NSLayoutAttributeWidth;
    controlStack.spacing = 14;
    controlStack.edgeInsets = NSEdgeInsetsMake(18, 18, 18, 18);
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
    inputRow.spacing = 12;

    self.urlField = [[NSTextField alloc] init];
    self.urlField.placeholderString = @"https://example.com/video-or-page";
    self.urlField.font = [NSFont systemFontOfSize:15];
    self.urlField.textColor = RGB(0x111827);
    self.urlField.backgroundColor = NSColor.whiteColor;
    self.urlField.bezelStyle = NSTextFieldRoundedBezel;
    self.urlField.focusRingType = NSFocusRingTypeExterior;
    [self.urlField setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [self.urlField setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];

    NSButton *pasteButton = [NSButton buttonWithTitle:@"Paste" target:self action:@selector(pasteClicked:)];
    pasteButton.bezelStyle = NSBezelStyleRounded;
    self.downloadButton = [NSButton buttonWithTitle:@"Download Best" target:self action:@selector(downloadClicked:)];
    self.downloadButton.keyEquivalent = @"\r";
    self.downloadButton.bezelStyle = NSBezelStyleRounded;
    self.downloadButton.controlSize = NSControlSizeLarge;

    [inputRow addArrangedSubview:self.urlField];
    [inputRow addArrangedSubview:pasteButton];
    [inputRow addArrangedSubview:self.downloadButton];
    [controlStack addArrangedSubview:inputRow];
    NativeLog(@"input row added");

    NSStackView *optionsRow = [[NSStackView alloc] init];
    optionsRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    optionsRow.alignment = NSLayoutAttributeCenterY;
    optionsRow.spacing = 12;

    self.chromeCheck = [NSButton checkboxWithTitle:@"Use Chrome session" target:nil action:nil];
    self.chromeCheck.attributedTitle = [[NSAttributedString alloc] initWithString:@"Use Chrome session"
                                                                       attributes:@{NSForegroundColorAttributeName: RGB(0x344054),
                                                                                    NSFontAttributeName: [NSFont systemFontOfSize:13]}];
    NSTextField *proxyLabel = Label(@"Proxy", [NSFont systemFontOfSize:12 weight:NSFontWeightMedium], RGB(0x667085));
    self.proxyField = [[NSTextField alloc] init];
    self.proxyField.placeholderString = @"http://127.0.0.1:1082";
    self.proxyField.stringValue = InitialProxy() ?: @"";
    self.proxyField.font = [NSFont systemFontOfSize:13];
    self.proxyField.textColor = RGB(0x111827);
    self.proxyField.backgroundColor = NSColor.whiteColor;
    self.proxyField.bezelStyle = NSTextFieldRoundedBezel;
    NSButton *openFolderButton = [NSButton buttonWithTitle:@"Open Downloads" target:self action:@selector(openDownloadsClicked:)];
    openFolderButton.bezelStyle = NSBezelStyleRounded;
    NSView *optionsSpacer = [[NSView alloc] init];
    [optionsSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];

    [optionsRow addArrangedSubview:self.chromeCheck];
    [optionsRow addArrangedSubview:proxyLabel];
    [optionsRow addArrangedSubview:self.proxyField];
    [optionsRow addArrangedSubview:optionsSpacer];
    [optionsRow addArrangedSubview:openFolderButton];
    [controlStack addArrangedSubview:optionsRow];
    NativeLog(@"options row added");

    self.statusLabel = Label(@"Ready. Paste a URL or use the Paste button.", [NSFont systemFontOfSize:13], RGB(0x667085));
    self.statusLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
    [controlStack addArrangedSubview:self.statusLabel];
    NativeLog(@"status label added");

    self.progress = [[NSProgressIndicator alloc] init];
    self.progress.indeterminate = NO;
    self.progress.minValue = 0;
    self.progress.maxValue = 100;
    self.progress.doubleValue = 0;
    [controlStack addArrangedSubview:self.progress];
    NativeLog(@"progress added");

    NSView *logCard = Card(NSColor.whiteColor, 14);
    logCard.translatesAutoresizingMaskIntoConstraints = NO;
    [logCard setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [logCard setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [root addSubview:logCard];

    NSStackView *logStack = [[NSStackView alloc] init];
    logStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    logStack.alignment = NSLayoutAttributeWidth;
    logStack.spacing = 10;
    logStack.edgeInsets = NSEdgeInsetsMake(16, 16, 16, 16);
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

    NSTextField *activityTitle = Label(@"Activity", [NSFont boldSystemFontOfSize:14], RGB(0x132033));
    NSTextField *activityHint = Label(@"yt-dlp output appears here", [NSFont systemFontOfSize:12], RGB(0x98a2b3));
    NSView *logSpacer = [[NSView alloc] init];
    [logSpacer setContentHuggingPriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [logHeader addArrangedSubview:activityTitle];
    [logHeader addArrangedSubview:logSpacer];
    [logHeader addArrangedSubview:activityHint];
    [logStack addArrangedSubview:logHeader];

    NSScrollView *scroll = [[NSScrollView alloc] init];
    scroll.borderType = NSNoBorder;
    scroll.hasVerticalScroller = YES;
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.wantsLayer = YES;
    scroll.layer.cornerRadius = 10;
    scroll.layer.borderWidth = 1;
    scroll.layer.borderColor = RGB(0xe4e7ec).CGColor;
    scroll.layer.backgroundColor = RGB(0xf8fafc).CGColor;

    self.logView = [[NSTextView alloc] init];
    self.logView.editable = NO;
    self.logView.font = [NSFont monospacedSystemFontOfSize:12 weight:NSFontWeightRegular];
    self.logView.textColor = RGB(0x1f2937);
    self.logView.backgroundColor = RGB(0xf8fafc);
    self.logView.string = @"Waiting for a download...\n";
    scroll.documentView = self.logView;
    [logStack addArrangedSubview:scroll];
    NativeLog(@"scroll added");

    [NSLayoutConstraint activateConstraints:@[
        [header.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:36],
        [header.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-36],
        [header.topAnchor constraintEqualToAnchor:root.topAnchor constant:28],
        [header.heightAnchor constraintEqualToConstant:56],

        [controlCard.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:36],
        [controlCard.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-36],
        [controlCard.topAnchor constraintEqualToAnchor:header.bottomAnchor constant:18],
        [controlCard.heightAnchor constraintEqualToConstant:152],

        [logCard.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:36],
        [logCard.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-36],
        [logCard.topAnchor constraintEqualToAnchor:controlCard.bottomAnchor constant:18],
        [logCard.bottomAnchor constraintEqualToAnchor:root.bottomAnchor constant:-28],

        [inputRow.heightAnchor constraintEqualToConstant:36],
        [self.proxyField.widthAnchor constraintEqualToConstant:240],
        [self.urlField.widthAnchor constraintGreaterThanOrEqualToConstant:420],
        [scroll.heightAnchor constraintGreaterThanOrEqualToConstant:170],
    ]];
    NativeLog(@"buildWindow end");
}

- (void)prefillFromClipboard {
    NSString *text = [[NSPasteboard generalPasteboard] stringForType:NSPasteboardTypeString];
    NSString *url = text ? ExtractURL(text) : nil;
    if (url) {
        self.urlField.stringValue = url;
        self.statusLabel.stringValue = @"Clipboard URL detected. Press Download Best.";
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

- (void)resolveTweetVideoURL:(NSString *)tweetURL
                       ytDlp:(NSString *)ytDlp
                 environment:(NSDictionary<NSString *, NSString *> *)environment
                      before:(NSDictionary<NSString *, NSDate *> *)before
                       proxy:(NSString *)proxy
                   useChrome:(BOOL)useChrome
               resolverIndex:(NSUInteger)resolverIndex {
    NSString *tweetID = TweetIDFromURL(tweetURL);
    NSArray<NSString *> *resolverNames = @[@"fxtwitter", @"vxtwitter"];
    NSArray<NSString *> *resolverURLs = tweetID ? @[
        [NSString stringWithFormat:@"https://api.fxtwitter.com/status/%@", tweetID],
        [NSString stringWithFormat:@"https://api.vxtwitter.com/status/%@", tweetID],
    ] : @[];

    if (!tweetID || resolverIndex >= resolverURLs.count) {
        self.task = nil;
        self.downloadButton.enabled = YES;
        self.statusLabel.stringValue = @"Failed: public resolver found no video";
        NSString *hint = useChrome
            ? @"The X APIs and public resolver fallback did not expose a downloadable video for this post."
            : @"The X APIs and public resolver fallback did not expose a downloadable video for this post. If it opens in your browser, enable Use Chrome session and try again.";
        [self showAlert:@"Download failed" message:hint];
        return;
    }

    NSString *curl = FindExecutable(@"curl");
    if (!curl) {
        self.task = nil;
        self.downloadButton.enabled = YES;
        self.statusLabel.stringValue = @"Failed: curl not found";
        [self showAlert:@"Download failed" message:@"curl was not found on this Mac, so the public resolver fallback could not run."];
        return;
    }

    NSString *resolverName = resolverNames[resolverIndex];
    NSString *resolverURL = resolverURLs[resolverIndex];
    [self appendLog:[NSString stringWithFormat:@"Public resolver: %@\n", resolverName]];

    NSMutableArray<NSString *> *arguments = [@[
        @"-L",
        @"-sS",
        @"--fail",
        @"--max-time", @"30",
        @"-A", @"XVideoDownloader/1.0",
    ] mutableCopy];
    if (proxy.length > 0) {
        [arguments addObjectsFromArray:@[@"--proxy", proxy]];
    }
    [arguments addObject:resolverURL];

    NSTask *task = [[NSTask alloc] init];
    task.executableURL = [NSURL fileURLWithPath:curl];
    task.currentDirectoryURL = [NSURL fileURLWithPath:AppRootPath() isDirectory:YES];
    task.environment = environment;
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
            weakSelf.task = nil;

            if (directURL.length > 0) {
                [weakSelf appendLog:[NSString stringWithFormat:@"Resolved video URL via %@.\n", resolverName]];
                weakSelf.statusLabel.stringValue = @"Downloading resolved video...";
                weakSelf.progress.doubleValue = 0;
                [weakSelf launchYtDlpForURL:directURL
                           originalTweetURL:tweetURL
                                      ytDlp:ytDlp
                                environment:environment
                                     before:before
                                      proxy:proxy
                                  useChrome:NO
                             useSyndication:NO
                   allowSyndicationFallback:NO
                     allowResolverFallback:NO];
                return;
            }

            NSString *line = FailureSummaryFromLog(output) ?: TrimmedString(output);
            if (line.length > 0) {
                [weakSelf appendLog:[NSString stringWithFormat:@"%@ did not return a video: %@\n", resolverName, LimitedString(line, 300)]];
            } else {
                [weakSelf appendLog:[NSString stringWithFormat:@"%@ did not return a video.\n", resolverName]];
            }
            [weakSelf resolveTweetVideoURL:tweetURL
                                     ytDlp:ytDlp
                               environment:environment
                                    before:before
                                     proxy:proxy
                                 useChrome:useChrome
                             resolverIndex:resolverIndex + 1];
        });
    };

    self.task = task;
    NSError *error = nil;
    if (![task launchAndReturnError:&error]) {
        self.task = nil;
        [self appendLog:[NSString stringWithFormat:@"%@ resolver failed to launch: %@\n", resolverName, error.localizedDescription]];
        [self resolveTweetVideoURL:tweetURL
                             ytDlp:ytDlp
                       environment:environment
                            before:before
                             proxy:proxy
                         useChrome:useChrome
                     resolverIndex:resolverIndex + 1];
    }
}

- (void)launchYtDlpForURL:(NSString *)url
         originalTweetURL:(NSString *)originalTweetURL
                    ytDlp:(NSString *)ytDlp
              environment:(NSDictionary<NSString *, NSString *> *)environment
                   before:(NSDictionary<NSString *, NSDate *> *)before
                    proxy:(NSString *)proxy
                useChrome:(BOOL)useChrome
           useSyndication:(BOOL)useSyndication
 allowSyndicationFallback:(BOOL)allowSyndicationFallback
   allowResolverFallback:(BOOL)allowResolverFallback {
    NSMutableArray<NSString *> *arguments = [self ytDlpArgumentsForURL:url
                                                                 proxy:proxy
                                                             useChrome:useChrome
                                                        useSyndication:useSyndication];
    if (IsXTwitterURL(url)) {
        [self appendLog:[NSString stringWithFormat:@"Twitter API mode: %@\n", useSyndication ? @"syndication fallback" : @"default GraphQL"]];
    } else if (IsXTwitterURL(originalTweetURL)) {
        [self appendLog:@"Download mode: resolved media URL\n"];
    } else {
        [self appendLog:@"Download mode: generic yt-dlp\n"];
    }

    NSTask *task = [[NSTask alloc] init];
    task.executableURL = [NSURL fileURLWithPath:ytDlp];
    task.currentDirectoryURL = [NSURL fileURLWithPath:AppRootPath() isDirectory:YES];
    task.environment = environment;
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
            [weakSelf appendLog:text];
            NSArray<NSString *> *lines = [text componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
            for (NSString *line in lines) {
                NSNumber *percent = ProgressPercent(line);
                if (percent) {
                    weakSelf.progress.doubleValue = percent.doubleValue;
                    weakSelf.statusLabel.stringValue = [NSString stringWithFormat:@"Downloading highest quality... %.1f%%", percent.doubleValue];
                }
            }
        });
    };

    task.terminationHandler = ^(NSTask *finished) {
        pipe.fileHandleForReading.readabilityHandler = nil;
        NSString *downloaded = DetectDownloadedFile(before);
        dispatch_async(dispatch_get_main_queue(), ^{
            weakSelf.task = nil;
            if (finished.terminationStatus == 0) {
                weakSelf.downloadButton.enabled = YES;
                weakSelf.progress.doubleValue = 100;
                if (downloaded) {
                    weakSelf.statusLabel.stringValue = [NSString stringWithFormat:@"Done: %@", downloaded.lastPathComponent];
                } else {
                    weakSelf.statusLabel.stringValue = @"Done. Check the downloads folder.";
                }
            } else if (allowSyndicationFallback && LogSaysNoVideo(weakSelf.logView.string)) {
                [weakSelf appendLog:@"\nDefault Twitter API found no video. Retrying with syndication API...\n"];
                weakSelf.statusLabel.stringValue = @"Retrying with syndication API...";
                weakSelf.progress.doubleValue = 0;
                [weakSelf launchYtDlpForURL:url
                           originalTweetURL:originalTweetURL
                                      ytDlp:ytDlp
                                environment:environment
                                     before:before
                                      proxy:proxy
                                  useChrome:useChrome
                             useSyndication:YES
                   allowSyndicationFallback:NO
                     allowResolverFallback:allowResolverFallback];
            } else if (allowResolverFallback && LogSaysNoVideo(weakSelf.logView.string)) {
                [weakSelf appendLog:@"\nX APIs found no video. Trying public resolver fallback...\n"];
                weakSelf.statusLabel.stringValue = @"Trying public resolver fallback...";
                weakSelf.progress.doubleValue = 0;
                [weakSelf resolveTweetVideoURL:originalTweetURL
                                         ytDlp:ytDlp
                                   environment:environment
                                        before:before
                                         proxy:proxy
                                     useChrome:useChrome
                                 resolverIndex:0];
            } else {
                weakSelf.downloadButton.enabled = YES;
                weakSelf.statusLabel.stringValue = [NSString stringWithFormat:@"Failed: yt-dlp exited with code %d", finished.terminationStatus];
                NSString *summary = FailureSummaryFromLog(weakSelf.logView.string);
                NSString *message = [NSString stringWithFormat:@"yt-dlp exited with code %d.", finished.terminationStatus];
                if (summary.length > 0) {
                    message = [message stringByAppendingFormat:@"\n\n%@", summary];
                }
                if (!IsXTwitterURL(originalTweetURL)) {
                    if (!useChrome) {
                        message = [message stringByAppendingString:@"\n\nIf this page needs login, enable Use Chrome session and try again."];
                    }
                    message = [message stringByAppendingString:@"\n\nSome sites cannot be downloaded, especially DRM-protected or app-only videos."];
                }
                [weakSelf showAlert:@"Download failed" message:message];
            }
        });
    };

    NSError *error = nil;
    self.task = task;
    if (![task launchAndReturnError:&error]) {
        self.task = nil;
        self.downloadButton.enabled = YES;
        self.statusLabel.stringValue = [NSString stringWithFormat:@"Failed: %@", error.localizedDescription];
        [self showAlert:@"Download failed" message:error.localizedDescription];
    }
}

- (void)downloadClicked:(id)sender {
    if (self.task) {
        return;
    }

    NSString *url = ExtractURL(self.urlField.stringValue);
    if (!url) {
        [self showAlert:@"Invalid URL" message:@"Paste a valid video page URL first."];
        [self.window makeFirstResponder:self.urlField];
        return;
    }

    NSString *ytDlp = FindExecutable(@"yt-dlp");
    if (!ytDlp) {
        [self showAlert:@"yt-dlp not found" message:@"yt-dlp was not found in /opt/homebrew/bin or /usr/local/bin."];
        return;
    }

    NSMutableDictionary<NSString *, NSString *> *environment = YtDlpEnvironment();
    NSString *proxy = TrimmedString(self.proxyField.stringValue);
    SaveProxy(proxy);
    ApplyProxyToEnvironment(environment, proxy);

    NSDictionary<NSString *, NSDate *> *before = DownloadSnapshot();
    self.progress.doubleValue = 0;
    self.logView.string = @"";
    [self appendLog:@"Starting yt-dlp...\n"];
    [self appendLog:[NSString stringWithFormat:@"URL: %@\n", url]];
    [self appendLog:[NSString stringWithFormat:@"yt-dlp: %@\n", ytDlp]];
    [self appendLog:[NSString stringWithFormat:@"Proxy: %@\n", proxy.length > 0 ? RedactedProxy(proxy) : @"none"]];
    BOOL isXTwitter = IsXTwitterURL(url);
    [self appendLog:[NSString stringWithFormat:@"Site mode: %@\n", isXTwitter ? @"X/Twitter specialized fallback" : @"generic yt-dlp"]];
    self.statusLabel.stringValue = @"Downloading highest quality...";
    self.downloadButton.enabled = NO;

    [self launchYtDlpForURL:url
           originalTweetURL:url
                      ytDlp:ytDlp
                environment:environment
                     before:before
                      proxy:proxy
                  useChrome:self.chromeCheck.state == NSControlStateValueOn
             useSyndication:NO
   allowSyndicationFallback:isXTwitter
     allowResolverFallback:isXTwitter];
}

- (void)appendLog:(NSString *)text {
    [[self.logView textStorage] appendAttributedString:[[NSAttributedString alloc] initWithString:text]];
    [self.logView scrollToEndOfDocument:nil];
}

- (void)showAlert:(NSString *)title message:(NSString *)message {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = title;
    alert.informativeText = message;
    alert.alertStyle = NSAlertStyleWarning;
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
