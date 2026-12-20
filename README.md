<p align="center">
  <img src="Resources/AppIcon.png" alt="" width="112" height="112">
</p>

<h1 align="center">League FPS Fix for macOS</h1>

League of Legends can get stuck at **60 FPS after Command-Tab**, even with VSync off and a higher frame cap. This small menu bar app gives League a 300 Hz virtual display during matches and mirrors it to the screen you play on.

In a Practice Tool test on an M5 Pro, League’s FPS counter held at **240 FPS** after repeated app switches on a 60 Hz monitor. The monitor still refreshed at 60 Hz. Results depend on the Mac, display and game settings. Input latency was not measured.

## Build and launch

You need macOS 14 or newer and the Xcode Command Line Tools. The app builds for Apple silicon and Intel using the macOS SDK.

1. Download the repository with **Code → Download ZIP** and unzip it, or clone it with Git.
2. Open Terminal in the project folder. If you need the developer tools, run `xcode-select --install` and finish the installer.
3. Run `make run`. Look for the display icon in your menu bar.

To keep the app, quit it and drag **League FPS Fix.app** from the `build` folder into Applications. Launch it once per login. It can stay open between matches.

## Set up your display

1. In League, choose **Borderless**, disable **Wait for Vertical Sync**, and set your frame rate cap to the FPS you want.
2. Click the menu bar icon and open **Game Display**. The app follows the Mac’s main display by default. You can also pick a specific built-in or external screen. Choose the screen where League opens. The app leaves the game window in place.
3. Before joining a game, select **Test for 15 Seconds**. Your displays may briefly flicker as macOS changes the layout. The test restores the desktop automatically. You can also choose **End Display Test**.
4. Start a Practice Tool match. The menu should say **Active on** followed by your screen’s name. Check League’s FPS counter before and after switching to another app and back.

The app removes the virtual display when the match process exits. To restore your desktop earlier, select **Stop for This Match** or quit the app.

## Troubleshooting

| Symptom | What to try |
| --- | --- |
| Saved display disconnected | Reconnect it or choose **Game Display → Use Main Display**. A saved choice never silently falls back to another screen. |
| Display is marked as mirrored | In **System Settings → Displays**, turn off mirroring for the game screen, then try again. |
| Wrong screen or setup failed | Choose **Stop for This Match** if active, choose the correct screen, then select **Retry Display Setup**. |
| FPS still locks | Check that the selected screen contains the game window. Confirm Borderless mode and VSync settings. Try the timed test again outside the match. |

If you open an issue, include your macOS version, Mac model, display resolution and refresh rate, the menu status, and FPS before and after Command-Tab.

## How it works

The app checks for League’s match process every two seconds. It reads the selected screen’s desktop dimensions, scaling and position, creates a virtual display, then asks macOS to mirror that source onto the selected screen. The other screens keep their desktop positions. This changes the display timing available to the game while preserving the physical monitor’s refresh rate.

The app runs locally. It uses no network services, screen recording or game hooks. It stores a chosen display’s UUID in macOS preferences. It uses private CoreGraphics virtual display APIs, so macOS updates can affect compatibility. The timed test checks display setup independently of League.

## Development

- `make` builds and ad hoc signs the universal app.
- `make check` verifies the property list, signature and both CPU architectures.
- `make zip` packages the app, credits and license in `build/League-FPS-Fix.zip`. The archive is locally signed and has not been notarized by Apple.
- `make clean` removes the build directory.

[AppDelegate.m](Sources/AppDelegate.m) handles match detection and the menu. [DisplaySession.m](Sources/DisplaySession.m) manages mirroring and cleanup. [VirtualDisplay.m](Sources/VirtualDisplay.m) isolates the private API calls.

## Author and license

Original author **[potatoplaneta](https://github.com/potatoplaneta)** · [potatoplanet.studios@gmail.com](mailto:potatoplanet.studios@gmail.com)

This project is **source-available**. You may use, modify and share it for free. Redistributed copies, including modified versions, must retain visible credit and remain free of charge. Paid downloads, paywalls and paid bundles are prohibited. See the [full license](LICENSE).

League FPS Fix is an independent project. Riot Games does not sponsor or endorse it.
