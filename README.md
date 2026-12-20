<p align="center">
  <img src="Resources/AppIcon.png" alt="" width="96" height="96">
</p>

<h1 align="center">League FPS Fix</h1>

<p align="center">
  A macOS menu bar app that helps prevent League of Legends from locking to 60 FPS after Command-Tab.
</p>

## Installation

Requires **macOS 14 or later** and the Xcode Command Line Tools (`xcode-select --install`).

1. Clone the repository or choose **Code → Download ZIP** and unzip the archive.
2. Open Terminal in the project folder and run `make`.
3. Drag **League FPS Fix.app** from the `build` folder into **Applications** and open it.

## Setup

In League’s **Video** settings, select **Borderless**, turn off **Wait for Vertical Sync**, and choose your preferred frame rate cap.

The app uses your main display by default. If you play on another screen, select it under **Game Display** in the menu bar.

## How it works

During each match, League FPS Fix mirrors a virtual 300 Hz display to your screen. This lets League render at a higher frame rate without changing your monitor’s physical refresh rate. When the match ends, macOS restores your display layout.

---

Created by [potatoplaneta](https://github.com/potatoplaneta) · [potatoplanet.studios@gmail.com](mailto:potatoplanet.studios@gmail.com)

Under the [source-available license](LICENSE), anyone sharing the app or a modified version must credit the original author and provide it free of charge.
