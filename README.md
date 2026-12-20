<p align="center">
  <img src="Resources/AppIcon.png" alt="" width="104" height="104">
</p>

<h1 align="center">League FPS Fix</h1>

<p align="center">
  A macOS menu bar app for the 60 FPS lock in League of Legends.
</p>

<p align="center">
  <a href="#installation">Installation</a> &nbsp;·&nbsp;
  <a href="#game-settings">Game settings</a> &nbsp;·&nbsp;
  <a href="#troubleshooting">Troubleshooting</a>
</p>

## How it works

<img align="right" src="docs/menu.png" width="44%" alt="League FPS Fix menu with Game Display and Test for 15 Seconds">

On some Macs, League drops to **60 FPS** after you switch apps and stays there even with VSync off and a higher frame cap.

When a match starts, League FPS Fix creates a **300 Hz virtual display** and mirrors it to your chosen screen. League can then render at a higher frame rate without changing your monitor’s physical refresh rate.

The app works through macOS without modifying League or recording your screen. Your usual display layout returns when the match ends.

## Installation

**macOS 14 or later** · Apple silicon or Intel · Xcode Command Line Tools

1. Clone the repository or choose **Code → Download ZIP** and unzip the archive.
2. Open Terminal in the project folder and run `make`.
3. Drag **League FPS Fix.app** from the `build` folder into **Applications** and open it.

<details>
<summary>How do I install the build tools?</summary>

Run `xcode-select --install` in Terminal to install the Xcode Command Line Tools. Then run `make` in the folder containing the `Makefile`.

</details>

## Game settings

In League, open **Options → Video** and use these settings.

| Setting | Value |
| --- | --- |
| Window Mode | Borderless |
| Wait for Vertical Sync | Off |
| Frame Rate Cap | Your preferred limit above 60 FPS |

### Choose your display

Click the display icon in the menu bar. The app uses your main display by default. If you play on another screen, select it under **Game Display**. Choose **Test for 15 Seconds** to preview the switch. Your desktop returns to its usual layout automatically.

### Check the result

Start a Practice Tool match. The menu should show **Active on** followed by your display’s name. Check League’s FPS counter, switch to another app with <kbd>⌘</kbd> + <kbd>Tab</kbd> and switch back. The counter should return to roughly the frame rate you saw before switching.

## Troubleshooting

<details>
<summary>Why does the menu say “Waiting for a League match”?</summary>

The app stays idle in the Riot client and champion select. It activates when the match window opens. Keep the menu bar app running between matches.

</details>

<details>
<summary>Why am I still seeing 60 FPS?</summary>

Check League’s in-game FPS counter. A 60 Hz monitor will still report 60 Hz in macOS. If the game itself stays at 60 FPS, confirm that **Active on** names the screen running League. Check the [video settings](#game-settings), then choose **Stop for This Match** followed by **Retry Display Setup**.

</details>

<details>
<summary>What if my display is unavailable or the wrong one is active?</summary>

Choose **Stop for This Match** if the fix is active. Under **Game Display**, select the screen where League is already running. If the screen is marked **Mirrored**, turn off mirroring in **System Settings → Displays** first. During a match, select **Retry Display Setup** to apply your choice.

</details>

<details>
<summary>How do I restore my desktop during a match?</summary>

Select **Stop for This Match**. The app activates again when the next match starts. To keep it off, choose **Quit League FPS Fix**.

</details>

## Author and license

Created by [potatoplaneta](https://github.com/potatoplaneta) · [potatoplanet.studios@gmail.com](mailto:potatoplanet.studios@gmail.com)

You can use, modify and share League FPS Fix under its [source-available license](LICENSE). Redistributed copies, including modified versions, must be free of charge and visibly credit the original author.
