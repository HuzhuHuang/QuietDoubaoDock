<p align="center"><img src="docs/icon.png" width="100" alt="QuietDoubaoDock icon"></p>
<h1 align="center">QuietDoubaoDock · 豆包角标助手</h1>
<p align="center">Hide Doubao’s unread count in the Mac Dock while keeping messages unread and notifications enabled.</p>
<p align="center">
  <a href="https://github.com/HuzhuHuang/QuietDoubaoDock/releases/download/v1.0.1/QuietDoubaoDock-1.0.1-macOS-arm64.zip"><strong>Download v1.0.1 · Apple silicon</strong></a> ·
  <a href="https://github.com/HuzhuHuang/QuietDoubaoDock/releases/tag/v1.0.1">Release notes</a> ·
  <a href="https://github.com/HuzhuHuang/QuietDoubaoDock/releases/download/v1.0.1/SHA256SUMS.txt">SHA256SUMS.txt</a> ·
  <a href="README.md">简体中文</a>
</p>

<p align="center">
  <img src="docs/dock-preview.png" width="100%" alt="A sample chat icon with three unread messages on the left and its badge covered on the right">
  <br><sub>Illustration with original sample icons. The badge is visible on the left and covered on the right.</sub>
</p>

The helper draws a small click-through overlay over the top-right corner of Doubao’s Dock icon. Clicking the icon still opens Doubao. The overlay disappears when the count reaches zero. Pause or quit to reveal any remaining badge. Marks in the chat sidebar stay visible.

## Requirements

- An **Apple silicon Mac**. Built on macOS 27.3 with macOS 14 as the minimum deployment target. Designed around Doubao 2.43.4 at `/Applications/Doubao.app`.
- A **visible bottom Dock** with auto-hide disabled. Side Docks are unsupported. Magnification, display changes and moving the icon can briefly affect alignment.
- **Accessibility permission** to locate the Dock tile. Review the local log access below before enabling it. The interface is in Simplified Chinese.

## Install and use

1. Download the ZIP and checksum file above. In the folder containing both files, run `shasum -a 256 -c SHA256SUMS.txt` and check for `OK`.
2. Unzip and move `豆包角标助手.app` to Applications. Quit any older build first. Run only one copy at a time.
3. Open the helper, click **授权定位图标** and allow it in System Settings → Privacy & Security → Accessibility. Start Doubao and wait for a badge update.
4. **Open the helper again** to pause (**暂停遮挡**), resume (**恢复遮挡**) or quit (**退出助手**). There is no separate Dock or menu bar icon. Launch at login (**登录时自动启动**) is optional and off by default.
5. If the background color looks different, click **选取底色** and sample a blank part of the Dock next to the icon. Repeat after changing wallpaper or choose **恢复默认底色** to reset.

> This build is ad hoc signed and has no Apple notarization. If macOS blocks it, verify the source and file integrity, then review [Apple’s guidance](https://support.apple.com/en-us/102445) or build from source.

## Privacy and limitations

- **Local logs.** With permission granted and monitoring active, the helper scans matching files in `~/Library/Application Support/Doubao/sdk_storage/log/` while Doubao runs. The scan can encounter unrelated log bytes in the latest file and up to three previous files. It extracts three types of badge events for the current Doubao process and keeps the latest count in memory. See [Watcher.swift](source/Watcher.swift).
- **Display.** Accessibility provides Dock tile information. The helper obtains the unbadged icon from the local Doubao installation. The download contains no Doubao icon, desktop captures or log files.
- **Storage.** Pause preferences and your chosen background color stay on the Mac. Enabling login launch creates a per-user LaunchAgent. The app does not save raw logs, make network requests, send messages, modify Doubao, edit its chat database or change notification settings.

**Badge still visible?** Check the permission, app path and Dock position. Reopen the helper to see its status. It may be waiting for an event. A Doubao update can change the log format or icon. The overlay color may differ from your Dock. When reporting an issue, include the versions and symptoms. Keep logs and chat screenshots private.

**Uninstall.** Uncheck launch at login, quit the helper, remove its Accessibility access and move it to the Trash. If moving the app, uncheck the login item first and enable it again at its new location.

## Build and test

Use a logged-in Apple silicon Mac with recent Xcode or Command Line Tools. Run these commands from the repository root.

```sh
./test.sh
./build.sh
open build/豆包角标助手.app
```

Tests use synthetic logs, a temporary login-item directory and offscreen drawing to check process filtering, log rotation, clearing, mask geometry and visibility. Tests do not read live Doubao logs. The public build has yet to be verified with live unread messages on other Macs. Run `./tools/release.sh` for a local ZIP and SHA-256 file.

[MIT license](LICENSE) · An independent project unaffiliated with Doubao or its developer.
