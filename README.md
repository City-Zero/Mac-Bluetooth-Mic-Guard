# Mac Bluetooth Mic Guard

Recommended repository name: `mac-bluetooth-mic-guard`

Mac Bluetooth Mic Guard is a small macOS menu bar app that keeps your audio input on a Mac microphone while a music player is playing. It is built for the common AirPods / Bluetooth headphones problem: you want to listen to music through Bluetooth headphones, but you do not want macOS to switch the system input microphone to the Bluetooth headset.

When the selected player is playing, the app forces the macOS default input device back to your chosen microphone, usually the built-in MacBook or iMac microphone.

## Why

Many Bluetooth headsets cannot provide high-quality stereo playback and high-quality microphone input at the same time. On macOS, apps or devices may switch the default input to the Bluetooth headset, which can reduce audio quality or make calls and recordings sound worse.

This app solves that by keeping:

- Output: your Bluetooth headphones, AirPods, Sony, Bose, etc.
- Input: your Mac built-in microphone, or another microphone you choose.

## Features

- Menu bar app for macOS.
- Automatically switches the system default input device while the selected player is playing.
- Quick menu to choose the forced input microphone.
- Player provider architecture, so Spotify is only the first supported player.
- Built-in Simplified Chinese and English UI.
- No audio driver, no kernel extension, no background service beyond the menu bar app.

## Supported Players

| Player | Status | Detection |
| --- | --- | --- |
| Spotify | Supported | AppleScript playback state |

More players can be added by implementing a `PlaybackProvider`.

## Build and Run

Requirements:

- macOS 13 or later
- Xcode Command Line Tools
- Swift 6 compatible toolchain

Build the app:

```bash
./build_app.sh
```

Run it:

```bash
open "build/Mac Bluetooth Mic Guard.app"
```

After launch, look for `Mic Guard` with a microphone icon on the right side of the macOS menu bar.

## Permissions

The app reads playback state from the selected music player. For Spotify, macOS will ask for Automation permission the first time the app checks Spotify state.

Allow the permission when prompted. If you denied it by mistake:

System Settings -> Privacy & Security -> Automation

## Usage

1. Launch `Mac Bluetooth Mic Guard`.
2. Open the menu bar item `Mic Guard`.
3. Choose the microphone you want under `Choose forced input`.
4. Keep `Force input while selected player plays` enabled.
5. Play music in Spotify.

When Spotify is playing, the app will keep switching the system input device back to the selected microphone.

## Adding More Players

Playback detection is isolated behind `PlaybackProvider`:

- Protocol: `Sources/MacBluetoothMicGuard/PlaybackProvider.swift`
- Spotify implementation: `Sources/MacBluetoothMicGuard/SpotifyPlaybackProvider.swift`
- App/menu logic: `Sources/MacBluetoothMicGuard/AppDelegate.swift`

To add another player:

1. Add a new `XxxPlaybackProvider.swift`.
2. Conform to `PlaybackProvider`.
3. Return `playing`, `paused`, `stopped`, `notRunning`, or `unknown` from `currentState()`.
4. Register it in `PlaybackProviderRegistry.providers`.

The audio switching and menu UI do not need player-specific changes.

## Troubleshooting

If the menu bar item is not visible, check hidden menu bar utilities such as Bartender, Ice, or Hidden Bar.

If switching does not happen, check:

- The selected player is running and playing.
- Automation permission is allowed.
- The forced microphone is still connected.
- The target app is using the system default input device.

Some apps keep their own microphone setting. In that case, set that app's microphone to system default.

## GitHub Search Keywords

Recommended GitHub topics:

`macos`, `swift`, `coreaudio`, `bluetooth-headphones`, `bluetooth-microphone`, `airpods`, `microphone`, `audio-input`, `input-device`, `menu-bar-app`, `spotify`, `macbook-microphone`

## 中文说明

这个项目用于解决一个常见的 macOS 蓝牙耳机问题：你用 AirPods 或其他蓝牙耳机听歌，但不希望系统输入设备被切到蓝牙耳机麦克风。Mac Bluetooth Mic Guard 会在所选播放器播放时，把系统默认输入强制切回你选定的麦克风，通常是 Mac 自带麦克风。

当前已支持 Spotify。后续可以通过 `PlaybackProvider` 继续扩展 Apple Music、YouTube Music、浏览器播放器等。
