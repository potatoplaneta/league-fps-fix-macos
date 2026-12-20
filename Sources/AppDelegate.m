#import "DisplaySession.h"
#import <ServiceManagement/ServiceManagement.h>
#import <signal.h>

static NSString *const GameBundle = @"com.riotgames.LeagueofLegends.GameClient";
static NSString *const PreferredDisplay = @"PreferredDisplayUUID";
static NSString *const DidSetUpLoginItem = @"DidSetUpLoginItem";
static NSString *const Waiting = @"Waiting for a League match";

static NSImage *MenuBarIcon(BOOL active) {
    NSImage *image = [NSImage imageWithSize:NSMakeSize(20, 18) flipped:NO drawingHandler:^BOOL(NSRect bounds) {
        NSRect screen = NSMakeRect(0.5, 4, bounds.size.width - 1, 13);
        NSBezierPath *icon = [NSBezierPath bezierPathWithRoundedRect:screen xRadius:3 yRadius:3];
        // The chevrons are solid inside the outline and cut out of the active screen.
        icon.windingRule = NSWindingRuleEvenOdd;
        if (!active) {
            [icon appendBezierPathWithRoundedRect:NSInsetRect(screen, 1.5, 1.5) xRadius:1.5 yRadius:1.5];
        }
        for (NSInteger i = 0; i < 2; i++) {
            CGFloat x = 5 + i * 5;
            [icon moveToPoint:NSMakePoint(x, 7.5)];
            [icon lineToPoint:NSMakePoint(x + 2.5, 7.5)];
            [icon lineToPoint:NSMakePoint(x + 5, 10.5)];
            [icon lineToPoint:NSMakePoint(x + 2.5, 13.5)];
            [icon lineToPoint:NSMakePoint(x, 13.5)];
            [icon lineToPoint:NSMakePoint(x + 2.5, 10.5)];
            [icon closePath];
        }
        [icon appendBezierPathWithRoundedRect:NSMakeRect(5.5, 1, 9, 1.5) xRadius:0.75 yRadius:0.75];
        [NSColor.blackColor setFill];
        [icon fill];
        return YES;
    }];
    image.template = YES;
    image.accessibilityDescription = @"League FPS Fix";
    return image;
}

static NSScreen *SelectedScreen(void) {
    NSString *preferred = [NSUserDefaults.standardUserDefaults stringForKey:PreferredDisplay];
    if (!preferred) return NSScreen.screens.firstObject;
    for (NSScreen *screen in NSScreen.screens) {
        if ([DisplayUUIDForScreen(screen) isEqualToString:preferred]) return screen;
    }
    return nil;
}

@interface AppDelegate : NSObject <NSApplicationDelegate, NSMenuDelegate>
@end

@implementation AppDelegate {
    NSStatusItem *_item;
    NSMenuItem *_status;
    NSMenuItem *_displayPicker;
    NSMenuItem *_action;
    NSMenuItem *_launchAtLogin;
    NSRunningApplication *_match;
    DisplaySession *_session;
    BOOL _connecting;
    dispatch_source_t _termination;
}

- (void)updateStatus:(NSString *)message {
    _status.title = message;
    _item.button.toolTip = message;
    _item.button.image = MenuBarIcon(_session.isConnected);
    _displayPicker.enabled = !_session;
    _action.hidden = !_match;
    _action.title = _session ? @"Stop for This Match" : @"Retry Display Setup";
}

- (void)stopWithMessage:(NSString *)message {
    [_session stop];
    _session = nil;
    _connecting = NO;
    [self updateStatus:message];
}

- (void)startSession {
    if (!_match || _match.terminated) return;
    NSScreen *screen = SelectedScreen();
    if (!screen) {
        [self updateStatus:@"Display unavailable. Choose a game display."];
        return;
    }
    _session = [[DisplaySession alloc] initWithScreen:screen];
    _connecting = YES;
    [self updateStatus:[@"Connecting to " stringByAppendingString:_session.screenName]];
    [_session startWithCompletion:^(NSString *error) {
        self->_connecting = NO;
        if (error) {
            [self stopWithMessage:error];
        } else {
            [self updateStatus:[@"Active on " stringByAppendingString:self->_session.screenName]];
        }
    }];
}

- (void)refresh {
    NSRunningApplication *game = [NSRunningApplication runningApplicationsWithBundleIdentifier:GameBundle].firstObject;
    if (game.terminated) game = nil;

    // One automatic attempt per game. A failure or manual stop stays put
    // until the user retries or a different match process starts.
    if (game.processIdentifier != _match.processIdentifier) {
        _match = game;
        if (!game) {
            [self stopWithMessage:Waiting];
        } else if (!_session) {
            [self startSession];
        }
    }
    if (_session && !_connecting && !_session.isConnected) {
        [self stopWithMessage:@"Display arrangement changed. Check setup."];
    }
}

- (void)toggleSession:(id)sender {
    if (_session) {
        [self stopWithMessage:@"Stopped for this match"];
    } else {
        [self startSession];
    }
}

- (void)selectDisplay:(NSMenuItem *)sender {
    if (_session) return;
    [NSUserDefaults.standardUserDefaults setObject:sender.representedObject forKey:PreferredDisplay];
    [self updateStatus:_match ? @"Ready to retry display setup" : Waiting];
}

- (void)setLaunchAtLogin:(BOOL)enabled {
    SMAppService *service = SMAppService.mainAppService;
    NSError *error = nil;
    BOOL success = enabled ? [service registerAndReturnError:&error]
                           : [service unregisterAndReturnError:&error];
    if (success) return;

    NSAlert *alert = [NSAlert new];
    alert.messageText = enabled ? @"Couldn’t enable Launch at Login" : @"Couldn’t turn off Launch at Login";
    alert.informativeText = error.localizedDescription ?: @"Check Login Items in System Settings.";
    [alert addButtonWithTitle:@"OK"];
    [alert addButtonWithTitle:@"Open Login Items…"];
    [NSApp activate];
    if ([alert runModal] == NSAlertSecondButtonReturn) [SMAppService openSystemSettingsLoginItems];
}

- (void)toggleLaunchAtLogin:(id)sender {
    SMAppServiceStatus status = SMAppService.mainAppService.status;
    if (status == SMAppServiceStatusRequiresApproval) {
        [SMAppService openSystemSettingsLoginItems];
        return;
    }
    [self setLaunchAtLogin:status != SMAppServiceStatusEnabled];
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    SMAppServiceStatus status = SMAppService.mainAppService.status;
    _launchAtLogin.state = status == SMAppServiceStatusEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    _launchAtLogin.title = status == SMAppServiceStatusRequiresApproval ? @"Launch at Login…" : @"Launch at Login";

    if (_session) return;
    NSMenu *picker = _displayPicker.submenu;
    [picker removeAllItems];
    NSString *preferred = [NSUserDefaults.standardUserDefaults stringForKey:PreferredDisplay];
    NSMenuItem *automatic = [picker addItemWithTitle:@"Use Main Display" action:@selector(selectDisplay:)
                                     keyEquivalent:@""];
    automatic.target = self;
    automatic.state = preferred ? NSControlStateValueOff : NSControlStateValueOn;
    [picker addItem:NSMenuItem.separatorItem];

    BOOL found = NO;
    for (NSScreen *screen in NSScreen.screens) {
        CGDirectDisplayID screenID = DisplayIDForScreen(screen);
        NSString *uuid = DisplayUUIDForScreen(screen);
        CGRect bounds = CGDisplayBounds(screenID);
        BOOL mirrored = CGDisplayIsInMirrorSet(screenID);
        NSString *label = [NSString stringWithFormat:@"%@   %.0f × %.0f", screen.localizedName,
                           bounds.size.width, bounds.size.height];
        if (mirrored) {
            label = [label stringByAppendingString:@"  (Mirrored)"];
        } else if (screenID == CGMainDisplayID()) {
            label = [label stringByAppendingString:@"  (Main)"];
        }

        NSMenuItem *choice = [picker addItemWithTitle:label action:@selector(selectDisplay:) keyEquivalent:@""];
        choice.target = self;
        choice.representedObject = uuid;
        choice.enabled = uuid && !mirrored;
        choice.toolTip = [NSString stringWithFormat:@"Desktop position (%.0f, %.0f)", bounds.origin.x, bounds.origin.y];
        if (preferred && [uuid isEqualToString:preferred]) {
            choice.state = NSControlStateValueOn;
            found = YES;
        }
    }
    if (preferred && !found) {
        NSMenuItem *missing = [picker addItemWithTitle:@"Saved display disconnected" action:nil keyEquivalent:@""];
        missing.enabled = NO;
        missing.state = NSControlStateValueOn;
    }
}

- (void)showAbout:(id)sender {
    [NSApp activate];
    [NSApp orderFrontStandardAboutPanel:sender];
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    _item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"League FPS Fix"];
    menu.autoenablesItems = NO;
    menu.delegate = self;
    _status = [menu addItemWithTitle:Waiting action:nil keyEquivalent:@""];
    _status.enabled = NO;
    [menu addItem:NSMenuItem.separatorItem];
    _displayPicker = [menu addItemWithTitle:@"Game Display" action:nil keyEquivalent:@""];
    _displayPicker.submenu = [[NSMenu alloc] initWithTitle:@"Game Display"];
    _displayPicker.submenu.autoenablesItems = NO;
    _action = [menu addItemWithTitle:@"" action:@selector(toggleSession:) keyEquivalent:@""];
    _action.target = self;
    _launchAtLogin = [menu addItemWithTitle:@"Launch at Login" action:@selector(toggleLaunchAtLogin:) keyEquivalent:@""];
    _launchAtLogin.target = self;
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:@"About League FPS Fix" action:@selector(showAbout:) keyEquivalent:@""].target = self;
    [menu addItemWithTitle:@"Quit League FPS Fix" action:@selector(terminate:) keyEquivalent:@"q"];
    _item.menu = menu;
    [self updateStatus:Waiting];
    [self refresh];

    // Apply the default once. After that, respect changes made here or in System Settings.
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if (![defaults boolForKey:DidSetUpLoginItem]) {
        [defaults setBool:YES forKey:DidSetUpLoginItem];
        // A first install can report NotFound until the first registration.
        SMAppServiceStatus status = SMAppService.mainAppService.status;
        if (status == SMAppServiceStatusNotRegistered || status == SMAppServiceStatusNotFound) {
            [self setLaunchAtLogin:YES];
        }
    }

    NSTimer *timer = [NSTimer timerWithTimeInterval:2 repeats:YES block:^(NSTimer * __unused timer) {
        [self refresh];
    }];
    timer.tolerance = 0.25;
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];

    signal(SIGTERM, SIG_IGN);
    _termination = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGTERM, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(_termination, ^{ [NSApp terminate:nil]; });
    dispatch_resume(_termination);
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    [_session stop];
}

@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        AppDelegate *delegate __attribute__((objc_precise_lifetime)) = [AppDelegate new];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
