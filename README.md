# Countdown Timer

A tiny, minimalist countdown timer for macOS with Google-style smart input.
Type a time the way you'd type it on Google (`130` → `1:30`), hit return, and go.

<p align="center">
  <img src="docs/screenshot.png" width="280" alt="Countdown Timer">
</p>

## Install

One line in Terminal — no Xcode, no developer tools:

```bash
curl -fsSL https://raw.githubusercontent.com/hungson175/countdown-timer-mac/main/install.sh | bash
```

This downloads the latest app, puts it in your **Applications** folder, and opens it.

> The app is open-source and ad-hoc signed (not from the App Store). The installer
> clears the download quarantine for you, so it opens without a Gatekeeper warning.

## Features

- **Smart input** — fills in from the right and adds the `:` as you type. Digits only.
- **One-tap controls** — play / pause / resume, and reset.
- **Live progress bar** — turns orange in the final 10 seconds, green when done.
- **Alarm sound** — pick **Soft / Medium / Loud** from the **Alarm** menu in the menu bar.
- **Always on top** — tick *Stay on top* to float the timer over everything else.
- **Drag from anywhere** — the window has no title bar; grab it by its body to move it.
- **Remembers everything** — your last time, alarm choice, and *Stay on top* setting
  come back the next time you open it.
- **Quick presets** — your three most recent timers are one click away.

## How to type a time

Just type digits — the timer groups them from the right, exactly like Google's timer:

| You type | Shows | Means |
|----------|---------|-----------------------|
| `30`     | `30`    | 30 seconds            |
| `130`    | `1:30`  | 1 min 30 sec          |
| `500`    | `5:00`  | 5 minutes             |
| `1000`   | `10:00` | 10 minutes            |
| `9000`   | `90:00` | 90 minutes            |
| `10000`  | `1:00:00` | 1 hour              |
| `123456` | `12:34:56` | 12 h 34 m 56 s     |

Press **Return** to start the countdown. Maximum is **23:59:59**.

## Usage

1. Type a time and press **Return**, or choose a recent preset and click **▶**.
2. Click **⏸** to pause, **▶** to resume, or **↺** to reset.
3. When it hits zero you get a sound + a notification. Change the sound under
   **Alarm** in the menu bar.

## Build from source

Requires the Swift toolchain (Xcode Command Line Tools):

```bash
git clone https://github.com/hungson175/countdown-timer-mac.git
cd countdown-timer-mac/CountdownTimer
swift build -c release
```

The binary is produced at `.build/release/CountdownTimer`. The released `.app`
is that binary wrapped in a bundle (`Info.plist` + icon), ad-hoc signed.

## Uninstall

```bash
rm -rf "/Applications/Countdown Timer.app"
defaults delete com.timer.CountdownTimer
```

## Requirements

- macOS 13 (Ventura) or later — Apple Silicon.

## License

MIT — see [LICENSE](LICENSE).
