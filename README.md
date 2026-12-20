<p align="center">
  <img src="Resources/AppIcon.png" alt="" width="104" height="104">
</p>

<h1 align="center">League FPS Fix</h1>

<p align="center">
  A macOS menu bar app that lets League of Legends render above your display’s refresh rate.
</p>

<p align="center">
  <a href="#installation">Install</a> &nbsp;·&nbsp;
  <a href="#game-settings">Setup</a> &nbsp;·&nbsp;
  <a href="#account-safety">Account safety</a> &nbsp;·&nbsp;
  <a href="#troubleshooting">Help</a>
</p>

## How it works

<img align="right" src="docs/menu.png" width="44%" alt="League FPS Fix menu while waiting for a match">

League can lock its frame rate to **your display’s current refresh rate** mid-match or after you switch apps with Command‑Tab.

Even with VSync off and the frame rate cap set to 240 FPS, the counter can get stuck at **60 FPS on a 60 Hz display** or **120 FPS on a 120 Hz display**.

League FPS Fix creates a **300 Hz virtual display** when the match starts. macOS mirrors it to your screen, letting League render at a higher frame rate while your monitor runs at its usual refresh rate. The app restores your desktop layout when the match ends.

## Installation

**macOS 14 or later** · Apple silicon or Intel

1. Open the [latest release](https://github.com/potatoplaneta/league-fps-fix-macos/releases/latest) and download **League-FPS-Fix.zip** under **Assets**.
2. Unzip the file and drag **League FPS Fix.app** into **Applications**.
3. Open the app and look for the monitor with two chevrons in the menu bar.

The app starts automatically when you sign in. To change this, click the menu bar icon and toggle **Launch at Login**.

Release builds are ad hoc signed. macOS may block the first launch because Apple hasn’t notarized the app. [Apple’s guide to opening downloaded apps](https://support.apple.com/en-us/102445)

<details>
<summary>Build from source</summary>

1. Install the Xcode Command Line Tools with `xcode-select --install` if needed.
2. Clone the repository or choose **Code → Download ZIP** and unzip the archive.
3. Open Terminal in the project folder and run `make`.
4. Drag **League FPS Fix.app** from the `build` folder into **Applications** and open it.

</details>

## Game settings

In League, open **Options → Video** and use these settings.

| Setting | Value |
| --- | --- |
| Window Mode | Borderless |
| Wait for Vertical Sync | Off |
| Frame Rate Cap | Higher than your display’s refresh rate, or Uncapped |

### Choose your display

The app uses your main display by default. If you play on another screen, click the menu bar icon and select that screen under **Game Display**. The monitor icon fills in when the fix is active.

### Check the result

Start a Practice Tool match and confirm the menu says **Active on** followed by your display’s name. Wait until League’s FPS exceeds your display’s refresh rate. Switch to another app with <kbd>⌘</kbd> + <kbd>Tab</kbd> and return to the same scene. The FPS counter should return to roughly its previous value.

## Account safety

League FPS Fix runs outside the game. It asks macOS whether the League match process is running and uses macOS display mirroring. It never reads or writes game memory, injects code, or edits game files.

The app neither automates gameplay nor reveals hidden information, two behaviors Riot identifies as unfair advantages. Riot keeps its detection methods private, so we can’t guarantee zero risk of an account flag or ban. [Riot’s third-party application policy](https://support.riotgames.com/en-us/riot/events/third-party-applications)

## Troubleshooting

<details>
<summary>Why does the menu say “Waiting for a League match”?</summary>

The app stays idle in the Riot client and champion select. It activates when the match window opens. Keep the menu bar app running between matches.

</details>

<details>
<summary>Why is my FPS still locked to my display’s refresh rate?</summary>

Use League’s in-game FPS counter to check the result. macOS still reports your monitor’s normal refresh rate. If the counter stays locked, confirm that **Active on** names the screen running League and check the [video settings](#game-settings). Then choose **Stop for This Match** followed by **Retry Display Setup**.

</details>

<details>
<summary>What if my display is unavailable or the wrong one is active?</summary>

Choose **Stop for This Match** if the fix is active. Under **Game Display**, select the screen where League is already running. If the screen is marked **Mirrored**, turn off mirroring in **System Settings → Displays** first. During a match, select **Retry Display Setup** to apply your choice.

</details>

<details>
<summary>How do I restore my desktop during a match?</summary>

Select **Stop for This Match**. The app activates again when the next match starts. To keep it off until you open it manually, turn off **Launch at Login** and choose **Quit League FPS Fix**.

</details>

## Author and license

Created by [potatoplaneta](https://github.com/potatoplaneta) · [potatoplanet.studios@gmail.com](mailto:potatoplanet.studios@gmail.com)

You can use, modify and share League FPS Fix under its [source-available license](LICENSE). Redistributed copies, including modified versions, must be free of charge and visibly credit the original author.
