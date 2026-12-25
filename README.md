<img src="Assets/Tiles.png" width="96" height="96" alt="Tiles icon" align="right">

# Tiles

Use five keyboard shortcuts to place the focused window on the left, right, top or bottom half of your screen, or fill the desktop. Tiles lives in the macOS menu bar and uses Swift and native macOS frameworks, with no third-party libraries.

| Hold Control + Option and press | Result |
| --- | --- |
| ← or → | Left or right half |
| ↑ or ↓ | Top or bottom half |
| Return or keypad Enter | Fill the usable area |

You can [change any shortcut](#change-a-shortcut). Fill keeps the window on the desktop, clear of the visible menu bar and Dock. Repeating the same shortcut keeps the same layout. If a window crosses two displays, Tiles uses the one containing more of the window.

[Build and run](#run-it) · [Roadmap](#roadmap) · [Code walkthrough](#read-the-code-by-following-a-keypress)

## Run it

Use macOS 27.3 or later with the matching SDK, Swift, [just](https://github.com/casey/just) and an [Apple Development signing identity](#how-signing-works). Quit Magnet or any other app using the same shortcuts first.

```sh
git clone https://github.com/radoshi/tiles.git
cd tiles
just run
```

This builds, signs and opens `build/Tiles.app`. On later launches, open that app directly or run `just launch` to reuse the current build.

Look for three panes with a T-shaped gap in the menu bar. Click them to try a layout, open the permission pane or quit. **Show in Dock** adds Tiles to the Dock and Command-Tab switcher. It starts off and remembers your choice. Tiles doesn't add itself to login items.

### Change a shortcut

Open **Tiles → Keyboard Shortcuts…**. Click the shortcut beside an action, then press your new combination. Changes take effect immediately and are saved on this Mac.

- Include Control, Option or Command. Shift can be added to any combination. F1 through F20 also work alone when the keyboard sends a function key.
- Press **Esc** to cancel recording or **Delete** to clear the selected action. Cleared actions are still available in the menu.
- To swap two shortcuts, clear one first. Return and keypad Enter share the same assignment.
- Click **Restore Defaults** to bring back all five original shortcuts.

Tiles registers physical keys. A global shortcut can take precedence over a command in another app. If macOS rejects a new shortcut, the previous one keeps working. Some system shortcuts may never reach the recorder. If a warning appears next to a binding at launch, quit the conflicting app and record the combination again.

### Give Tiles access to all apps

1. Click **Tiles → Window Access…**. It opens **System Settings → Privacy & Security → System & App Protection Override** directly. A checkmark beside **Window Access…** means Tiles already has all-app access.
2. Enable Tiles if listed. If it's missing, click **+** and look for **Tiles** under **Recently Requested**. You can also use **Tiles → Show Tiles in Finder** to locate the app bundle. If an existing entry only grants limited access, you may need to remove it and add it again.
3. For all-app access, choose **Override System Protections** and review the warnings. If you agree, confirm **Allow System & App Protection Override** and authenticate in macOS. Reopen the Tiles menu to check the result.

[Apple explains the scope of the override](https://support.apple.com/en-us/149699). It grants the ability to control your Mac and access sensitive data. Tiles uses it only when you invoke a layout, reading attributes of the focused window and writing its position and size. It has no network code, keyboard monitor, or Full Disk Access request.

An exclamation mark in the bottom-right pane means there's a message at the top of the menu. Some windows enforce a minimum size or snap to text columns. Exit native full screen before tiling.

### If shortcuts stop working after a rebuild

Open the Tiles menu to read the message behind the **!**. If **Window Access…** is unchecked even though Tiles appears enabled in System Settings, the permission may still refer to an older build. Restarting leaves that permission unchanged.

1. Run `just access` from this directory. It verifies the existing build, selects it in Finder and opens System & App Protection Override. It doesn't change permissions or rebuild the app.
2. Remove the old Tiles entry with **−** and add the selected `build/Tiles.app` with **+**. Review the access request above. This leaves your shortcut choices intact.
3. Reopen the Tiles menu to refresh the checkmark. Try a shortcut on a resizable Finder window.

### How signing works

macOS uses a [designated requirement](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements) to recognize an app across updates. The old ad hoc signature identified a single build by its hash. Switching to Apple Development may require one fresh approval. After that, the build checks each update against the previous app’s requirement and warns if the new signature no longer matches.

- Run `security find-identity -v -p codesigning` to see usable signing identities. If you need one, open **Xcode → Settings → Apple Accounts**, select your team and use **Manage Certificates → + → Apple Development**.
- The build automatically uses the only valid Apple Development identity. If there are several, set `SIGN_IDENTITY` in your shell to the fingerprint of the one you want. Use the same identity across builds. The private key stays in Keychain.
- The build stops if it can’t select a certificate, and rejects ad hoc signing. It signs and verifies a temporary app before updating `build/Tiles.app`, then verifies the installed copy too.

## Roadmap

### Next up — cycle window widths

The idea is to press **⌃⌥←** repeatedly to give the same window more or less room without learning a new shortcut. **⌃⌥→** would mirror the sequence on the right. The chosen edge stays put.

| Press | Width | Left edge | Right edge |
| --- | --- | :---: | :---: |
| 1 | Half | `███···` | `···███` |
| 2 | Two thirds | `████··` | `··████` |
| 3 | One third | `██····` | `····██` |
| 4 | Half again | `███···` | `···███` |

Today, repeating a shortcut keeps the same layout. The first version should work with custom shortcuts, leave other windows alone and keep the window on its current display. A manual resize or a change of direction should start a fresh cycle at half width.

### Other ideas

- **Undo a tile.** Restore the window’s original position and size with a configurable shortcut, initially **⌃⌥⌫**. One undo should reverse the entire width cycle.
- **Choose what a repeat does.** Offer double-tap to restore as an alternative to cycling. Keep the current fixed-width behavior available too.
- **Start at login.** Add an opt-in setting so Tiles is ready after a restart.
- **Explain access problems.** Distinguish a shortcut conflict from a missing permission and point to the action that fixes it.
- **Preview a move.** Briefly highlight the destination rectangle. Make the preview optional.
- **Adjust spacing.** Set a gap between tiled windows, including zero for edge-to-edge layouts.
- **Collect preferences.** Give General, Shortcuts and About a shared native settings window.

### Sharing Tiles

The [standalone repository](https://github.com/radoshi/tiles) is the home of the source code. For a downloadable release, sign with Developer ID, notarize the app, package it in a DMG and build a small landing page with animated examples of width cycling.

## Read the code by following a keypress

Open `Package.swift` in Xcode, or use any text editor. Start with [Layout.swift](Sources/Tiles/Layout.swift) for the geometry. Then follow **Control + Option + →** through the app.

1. [main.swift](Sources/Tiles/main.swift) starts AppKit's event loop. When launch finishes, the delegate builds the menu and registers the shortcuts. The app can now wait for events.
2. [Shortcuts.swift](Sources/Tiles/Shortcuts.swift) asks macOS to send an event for each specific combination. [Shortcut.swift](Sources/Tiles/Shortcut.swift) turns each key and its modifiers into a numeric ID. Tiles looks up the action assigned to that ID. Menu clicks already know the action, so both routes end up in `apply`.
3. [Window.swift](Sources/Tiles/Window.swift) asks the frontmost app for its focused window. macOS checks permission as each request arrives. A `guard` states what must be true to keep going. If a check fails, `throw` sends a problem back to the `catch` blocks in `apply`.
4. [Layout.swift](Sources/Tiles/Layout.swift) converts display coordinates, picks the display, then cuts its usable rectangle in two. On a 1,441-point display, the right half starts 720 points from the left and gets the remaining 721 points. Swift's `.right` is shorthand for `Tile.right` when the type is clear.
5. Back in `Window.move`, the app sends size and position requests. You can see the exact calls in `write`. This is the only function that changes another app's window.

[ShortcutWindow.swift](Sources/Tiles/ShortcutWindow.swift) records a combination while the editor is focused. It uses ordinary window events and the shortcuts Tiles already owns, with no global keyboard monitor. When you edit a shortcut, `Shortcuts.commit` registers new keys before releasing old ones. If registration fails, it releases any new claims and keeps the current bindings. After a successful change it saves the bindings in `UserDefaults`.

## Icons

[MenuIcon.swift](Sources/Tiles/MenuIcon.swift) redraws the three panes at 18 × 16 points. The template image follows the menu bar’s light or dark appearance. The build converts [the full-color artwork](Assets/Tiles.png) to a multi-resolution `.icns` file for Finder and the Dock using the built-in `sips` and `iconutil` tools.

## Test and rebuild

- `just test` runs [shortcut tests](Tests/TilesTests/ShortcutTests.swift), [layout tests](Tests/TilesTests/LayoutTests.swift) and [a window test](Tests/TilesTests/WindowTests.swift). The latter needs a logged-in desktop. It moves its own invisible window through nine placements.
- Quit Tiles before changing the build. `just build` creates the app without opening it. `just run` builds and opens it. Use the app bundle for permission testing so macOS sees the bundle identifier in [Info.plist](Info.plist).
- [The build recipe](justfile) signs for local development. Public distribution would be a separate Developer ID signing and notarization step.
