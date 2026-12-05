# MonoClock (iOS 12+ / iPhone 6)

A minimalist, full-screen iOS clock, countdown timer, and chronometer — pure white monospaced digits on a pure black screen (`#000000`).

Built natively in **Swift 5 + UIKit** targeting **iOS 12.0+** so it runs smoothly on an **iPhone 6** (which maxes out at iOS 12.5.x) as well as any newer iPhone.

## Features

- **Pure Minimalist Display**
  - Edge-to-edge pure black background with hidden status bar.
  - Pure white monospaced-digit typography (`UIFont.monospacedDigitSystemFont`) so digits never jitter.
  - Keeps the screen awake automatically (`isIdleTimerDisabled = true`) for desk/bedside use.
- **Portrait & Landscape Support**
  - **Landscape**: Giant horizontal digits filling the width of the iPhone 6 screen.
  - **Portrait**: Giant stacked `HH` / `MM` display in Clock mode, and crisp full-width digits in Timer and Chrono modes.
- **Tap-to-Reveal Controls (Auto-Hide)**
  - Tap anywhere on the screen to fade in subtle controls (`CLOCK` / `TIMER` / `CHRONO` at the top, mode actions at the bottom).
  - Controls automatically fade away after 4 seconds (or immediately if you tap empty space again), returning to pure numbers.
- **Three Modes**
  - **CLOCK**: Toggle `24H` / `12H`, `SEC` (seconds on/off), and `DIM` (night brightness). Preferences persist automatically.
  - **TIMER**: Quick presets (`1M`, `5M`, `10M`, `15M`, `30M`, `1H`) plus an `h / m / s` wheel picker, wall-clock accurate even if backgrounded, with pulsing digits, alert chime/vibration, and background notification when done.
  - **CHRONO**: High-precision 60fps stopwatch (`MM:SS.cc`), Start / Pause / Resume / Reset, and optional subtle `LAP` display.

---

## How to Install on Your iPhone 6

### Option 1: From Windows (No Mac Required)

iOS apps must be compiled with Apple's Xcode toolchain on macOS, so this repository includes a ready-to-run GitHub Actions workflow that builds `MonoClock.ipa` for free in the cloud:

1. Create a new GitHub repository (public or private) and upload/push this `MonoClock` folder.
2. Open the **Actions** tab in your GitHub repository and run **Build iOS IPA (iPhone 6 / iOS 12+)** (it also runs automatically on push to `main`).
3. When the job finishes, download the **`MonoClock-iPhone6-IPA`** artifact and unzip `MonoClock.ipa`.
4. On Windows, install **Sideloadly** (with iTunes / Apple Devices installed), connect your iPhone 6 via USB, drag `MonoClock.ipa` into Sideloadly, enter your Apple ID, and click **Start**.
5. On your iPhone 6, go to **Settings → General → Device Management** (or **Profiles & Device Management**), tap your Apple ID, and tap **Trust**.
6. Open **MonoClock** from your Home Screen.

> Note: With a free Apple ID, sideloaded apps need to be re-signed every 7 days (Sideloadly supports automatic Wi-Fi refresh). With a paid Apple Developer account, they last 1 year.

### Option 2: From a Mac with Xcode

1. Open `MonoClock.xcodeproj` in Xcode.
2. Select the **MonoClock** target → **Signing & Capabilities** → select your **Team** and change the **Bundle Identifier** (e.g. `com.yourname.monoclock`).
3. Connect your iPhone 6 via USB, choose it in the Xcode device selector, and press **Run (`⌘R`)**.
