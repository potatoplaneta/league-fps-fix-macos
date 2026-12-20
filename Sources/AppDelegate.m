#import "DisplaySession.h"
#import <signal.h>

static NSString *const GameBundle = @"com.riotgames.LeagueofLegends.GameClient";
static NSString *const PreferredDisplay = @"PreferredDisplayUUID";
static NSString *const Waiting = @"Waiting for a League match";

static NSScreen *SelectedScreen(void) {
    NSString *preferred = [NSUserDefaults.standardUserDefaults stringForKey:PreferredDisplay];
    if (!preferred) return NSScreen.screens.firstObject;
    for (NSScreen *screen in NSScreen.screens) {
        if ([preferred isEqualToString:DisplayUUIDForScreen(screen)]) return screen;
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
    NSRunningApplication *_match;
    DisplaySession *_session;
    BOOL _connecting;
    dispatch_source_t _termination;
}

- (void)updateStatus:(NSString *)message {
    _status.title = message;
    _item.button.toolTip = message;
    NSString *icon = _session.isConnected ? @"display.2" : @"display";
    _item.button.image = [NSImage imageWithSystemSymbolName:icon accessibilityDescription:@"League FPS Fix"];
    _displayPicker.enabled = !_session;
    if (_match) {
        _action.title = _session ? @"Stop for This Match" : @"Retry Display Setup";
    } else {
        _action.title = _session ? @"End Display Test" : @"Test for 15 Seconds";
    }
}

- (void)stopWithMessage:(NSString *)message {
    [_session stop];
    _session = nil;
    _connecting = NO;
    [self updateStatus:message];
}

- (void)sessionDidConnect {
    if (_match) {
        [self updateStatus:[@"Active on " stringByAppendingString:_session.screenName]];
        return;
    }
    [self updateStatus:[@"Testing on " stringByAppendingString:_session.screenName]];
    __weak DisplaySession *test = _session;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 15 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        if (test && self->_session == test && !self->_match) [self stopWithMessage:Waiting];
    });
}

- (void)startSession {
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
            [self sessionDidConnect];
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
        } else if (!_connecting) {
            // A real match can take over a successful 15-second preview.
            [self sessionDidConnect];
        }
    }
    if (_session && !_connecting && !_session.isConnected) {
        [self stopWithMessage:@"Display arrangement changed. Check setup."];
    }
}

- (void)toggleSession:(id)sender {
    if (_session) {
        [self stopWithMessage:_match ? @"Stopped for this match" : Waiting];
    } else {
        [self startSession];
    }
}

- (void)selectDisplay:(NSMenuItem *)sender {
    if (_session) return;
    [NSUserDefaults.standardUserDefaults setObject:sender.representedObject forKey:PreferredDisplay];
    [self updateStatus:_match ? @"Ready to retry display setup" : Waiting];
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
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
        if ([preferred isEqualToString:uuid]) {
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
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:@"About League FPS Fix" action:@selector(showAbout:) keyEquivalent:@""].target = self;
    [menu addItemWithTitle:@"Quit League FPS Fix" action:@selector(terminate:) keyEquivalent:@"q"];
    _item.menu = menu;
    [self updateStatus:Waiting];
    [self refresh];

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
