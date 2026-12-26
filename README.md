<div align="center">

<img src="Assets/Tiles.svg" width="104" height="104" alt="">

# Tiles

**Arrange windows on your Mac with five keyboard shortcuts.**<br>
Hold <kbd>Control</kbd> + <kbd>Option</kbd> and press <kbd>←</kbd> for the left half, then <kbd>↑</kbd> for the top-left quarter.

<a href="https://github.com/radoshi/tiles/releases/latest/download/Tiles.dmg"><img src="Assets/Download.svg" width="260" height="56" alt="Download Tiles for macOS"></a><br>
Apple silicon · macOS 27.3 or later · Signed and notarized

[Release notes](https://github.com/radoshi/tiles/releases/latest) · [Installation](#run-it) · [Privacy](#privacy-and-security) · [Code walkthrough](#read-the-code-by-following-a-keypress)

</div>

## Features

Tiles is a free, [open-source](LICENSE) menu bar app built with Astra. It's written in Swift using native macOS frameworks, with no third-party libraries.

- **[Privacy and security](#privacy-and-security).** Tiles works offline. It sends no data over the network, collects no analytics, and doesn't log your keystrokes.
- **[Try it first](#welcome-to-tiles).** Practice tiling on a miniature desktop before granting access to any apps.
- **[Custom shortcuts](#change-a-shortcut).** Change or clear any of the five defaults below.
- **[Independent width and height](#combine-arrows).** Left and Right cycle through ½ → ⅓ → full → ⅔ width. Up and Down toggle between half and full height.
- **Multiple displays.** Tiles keeps the window on its current display. If it spans two, Tiles uses the one containing more of the window.
- **[Launch at Login](#launch-at-login).** Choose whether Tiles starts when you sign in.

| Hold Control + Option and press | Result |
| --- | --- |
| ← or → | Change width and keep the left or right edge |
| ↑ or ↓ | Take the top or bottom half, then press again for full height |
| Return or keypad Enter | Fill the usable area and reset both cycles |

## Combine arrows

Width and height cycle independently. From a filled window, hold **Control + Option** and try these keys in order.

| Press | Window position | Width | Height |
| --- | --- | --- | --- |
| ← | Left half | ½ | Full |
| ↑ | Top-left quarter | ½ | ½ |
| ↑ | Left half again | ½ | Full |
| ← | Left third | ⅓ | Full |
| ↓ | Bottom half of the left third | ⅓ | ½ |
| ↓ | Left third again | ⅓ | Full |

Changing to the opposite arrow starts that axis at half. There's no time limit between presses. The same rules apply to menu commands and custom shortcuts.

If the window is floating or off the grid, the first arrow gives you a clean half-screen tile. Left and Right use the full usable height. Up and Down use the full usable width. When you switch windows or move one manually, Tiles starts a fresh cycle and keeps the other dimension if the window still fits the grid.

**Return** fills both dimensions, leaving room for the menu bar and Dock. If an app is in native full screen, exit full screen before tiling.

## Privacy and security

Open **Tiles → About Tiles…** to see the version, build and current access level. **Window Access…** opens System Settings. **View Source** opens this project's Swift files on GitHub in your browser. The [Welcome and About windows](Sources/Tiles/InfoWindow.swift) check permission silently and refresh when you return.

Tiles uses the macOS Accessibility API to move and resize windows in other apps. The [System & App Protection Override warning](https://support.apple.com/en-us/149699) describes everything that permission allows, including access to sensitive data and the ability to monitor typing.

- **Windows.** When you tile a Mail window, for example, Tiles [checks its position, size and full-screen state](Sources/Tiles/Window.swift). It changes only the position and size. It doesn't read the window title, subject line or message. It doesn't take screenshots.
- **Keyboard.** Tiles [registers your shortcuts with macOS](Sources/Tiles/Shortcuts.swift). macOS tells Tiles when you press one. The [shortcut editor](Sources/Tiles/ShortcutWindow.swift) listens for a new combination only while you're recording one in that window.
- **Storage.** Tiles saves your shortcuts, **Show in Dock** preference and whether you’ve seen the welcome window on your Mac. It keeps the [last window placement](Sources/Tiles/main.swift) in memory for cycling and forgets it when you quit. macOS manages the login item.
- **Network.** [The app](Sources/Tiles) makes no network requests and has [no third-party dependencies](Package.swift).

You can [limit or revoke access](#manage-window-access) at any time. Tiles doesn't request Full Disk Access.

## Run it

Tiles requires macOS 27.3 or later. First quit any other copy of Tiles and any app using the same shortcuts.

**From a disk image.** [Download Tiles.dmg](https://github.com/radoshi/tiles/releases/latest/download/Tiles.dmg) on an Apple silicon Mac. Open it and drag Tiles to Applications. Eject the disk image, open Tiles from Applications and [choose which apps it can control](#manage-window-access). Apple checks the signed download for [known malware](https://support.apple.com/en-us/102445). You still decide whether to grant window access.

**From source.** Install Xcode with the matching macOS SDK, [just](https://github.com/casey/just) and an [Apple Development signing identity](#how-signing-works).

```sh
git clone https://github.com/radoshi/tiles.git
cd tiles
just run
```

This builds, signs and opens `build/Tiles.app`. On later launches, open that app directly or run `just launch` to reuse the current build.

Look for three panes with a T-shaped gap in the menu bar. Click them to try a layout, open the permission pane or quit. **Show in Dock** adds Tiles to the Dock and Command-Tab switcher. It starts off and remembers your choice.

### Welcome to Tiles

On first launch, Tiles shows a [miniature desktop](Sources/Tiles/TilePreview.swift) if it needs permission. Click **←** then **↑** or hold **Control + Option** and press those arrows. While Welcome has focus, the shortcuts move only the sample window. It uses the same [layout rules](Sources/Tiles/Layout.swift) as a real window.

Choose **Open Settings…** to [set up window access](#manage-window-access), or **Not Now** to keep Tiles in the menu bar. The introduction won’t open again on its own. Choose **Tiles → Welcome to Tiles…** to revisit it anytime.

### Launch at Login

Choose **Tiles → Launch at Login** to start Tiles when you sign in. Choose it again to turn it off. Tiles only registers itself when you ask. If macOS needs approval, Tiles opens the Login Items pane in System Settings. The checkmark reflects the current [macOS login item](https://developer.apple.com/documentation/servicemanagement/smappservice/mainapp) each time you open the menu.

### Change a shortcut

Open **Tiles → Keyboard Shortcuts…**. Click the shortcut beside an action, then press your new combination. Changes take effect immediately and are saved on this Mac.

- Include Control, Option or Command. Shift can be added to any combination. F1 through F20 also work alone when the keyboard sends a function key.
- Press **Esc** to cancel recording or **Delete** to clear the selected action. Cleared actions are still available in the menu.
- To swap two shortcuts, clear one first. Return and keypad Enter share the same assignment.
- Click **Restore Defaults** to bring back all five original shortcuts.

Tiles registers physical keys. A global shortcut can take precedence over a command in another app. If macOS rejects an edit or a reset, Tiles keeps your previous settings and active shortcuts. Some system shortcuts may never reach the recorder. If a warning appears next to a binding at launch, quit the conflicting app and record the combination again.

### Manage window access

1. Click **Tiles → Window Access…**. It opens **System Settings → Privacy & Security → System & App Protection Override** directly. A dash beside **Window Access…** means selected apps are allowed. A checkmark means all apps are allowed.
2. Enable Tiles if listed. If it's missing, click **+** and look for **Tiles** under **Recently Requested**. You can also use **Tiles → Show Tiles in Finder** to locate the app bundle.
3. Choose the [level of access](https://support.apple.com/en-us/149699) you want.
   - **Selected apps.** If macOS offers **Choose Apps**, you can limit Tiles to specific apps. Tiles respects that choice on launch. If you try to tile an app outside that list, the menu shows an access warning.
   - **All apps.** Choose **Override System Protections** and review the warnings. If you agree, confirm **Allow System & App Protection Override** and authenticate in macOS. Reopen the Tiles menu to check the result.

To revoke access, return to the same settings pane and turn off Tiles. To switch from limited access to all apps, you may need to remove Tiles and add it again.

An exclamation mark in the bottom-right pane means there's a message at the top of the menu. If shortcuts failed to start, you can still use the menu to tile windows. Restart Tiles to retry shortcut setup.

### If shortcuts stop working after a rebuild

Open the Tiles menu to read the message behind the **!**. If you see a dash beside **Window Access…**, check that the app you're tiling is allowed. If there's no mark even though Tiles appears enabled in System Settings, the permission may still refer to an older build. Restarting leaves that permission unchanged.

1. Run `just access` from this directory. It verifies the existing build, selects it in Finder and opens System & App Protection Override. It doesn't change permissions or rebuild the app.
2. Remove the old Tiles entry with **−** and add the selected `build/Tiles.app` with **+**. Review the access request above. This leaves your shortcut choices intact.
3. Reopen the Tiles menu to refresh the checkmark. Try a shortcut on a resizable Finder window.

### How signing works

macOS uses a [designated requirement](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements) to recognize an app across updates. A local build and a downloaded release use different signing identities, so switching between them may require granting window access again. Each local rebuild checks the previous app’s requirement and warns if the new signature no longer matches.

- Run `security find-identity -v -p codesigning` to see usable signing identities. If you need one, open **Xcode → Settings → Apple Accounts**, select your team and use **Manage Certificates → + → Apple Development**.
- The build automatically uses the only valid Apple Development identity. If there are several, set `SIGN_IDENTITY` in your shell to the fingerprint of the one you want. Use the same identity across builds. The private key stays in Keychain.
- The build stops if it can’t select a certificate, and rejects ad hoc signing. It signs and verifies a fresh app, replaces the whole bundle in `build/Tiles.app` and restores the previous copy if final verification fails.

## Make a release

Run `just release` to produce `build/Tiles.dmg`. It runs the tests, builds a separate copy of Tiles and signs both the app and disk image with **Developer ID Application**. Your local `build/Tiles.app` stays untouched.

For the first release on a Mac, install a [Developer ID Application certificate](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) and store a [notarization profile](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow) in Keychain. Replace the email and team ID below. Enter the [app-specific password](https://support.apple.com/en-us/102654) only at the password prompt.

```sh
xcrun notarytool store-credentials tiles-notary --apple-id "you@example.com" --team-id "TEAM_ID"
```

If you have several Developer ID Application identities, set `RELEASE_IDENTITY` to the desired fingerprint. Set `NOTARY_PROFILE` to use a different Keychain profile.

The [release recipe](justfile) sends the signed DMG to Apple. Once Apple accepts it, the recipe attaches the ticket to the [disk image](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution), verifies it with Gatekeeper and prints the SHA-256 checksum.

### Publish on GitHub

1. Update the version and build number in [Info.plist](Info.plist). Commit and push to `main`.
2. Run `just release` from a clean checkout. Test the install from `build/Tiles.dmg`.
3. With the [GitHub CLI](https://cli.github.com/) signed in, run `just publish`. It checks the commit, checksum and notarization ticket, then publishes the tested DMG with release notes and a tag such as `v0.1`.

The button above follows [GitHub’s latest release](https://docs.github.com/en/repositories/releasing-projects-on-github/linking-to-releases). Keep the asset name `Tiles.dmg` across versions. The signing key and notarization credentials stay in your Mac’s Keychain.

## Roadmap

- **Preview a move.** Briefly highlight the destination rectangle. Make the preview optional.
- **Adjust spacing.** Set a gap between tiled windows, including zero for edge-to-edge layouts.
- **Collect preferences.** Give General, Shortcuts and About a shared native settings window.
- **Show Tiles in action.** Build a small download page with animated examples of combining arrows.

## Read the code by following a keypress

Open `Package.swift` in Xcode, or use any text editor. Start with [Layout.swift](Sources/Tiles/Layout.swift) for the geometry. Then follow **Control + Option + →** through the app.

1. [main.swift](Sources/Tiles/main.swift) starts AppKit's event loop. When launch finishes, the delegate builds the menu and registers the shortcuts. The app can now wait for events.
2. [Shortcuts.swift](Sources/Tiles/Shortcuts.swift) asks macOS to send an event for each specific combination. [Shortcut.swift](Sources/Tiles/Shortcut.swift) turns each key and its modifiers into a numeric ID. Tiles looks up the action assigned to that ID. Menu clicks already know the action, so both routes end up in `apply`.
3. [Window.swift](Sources/Tiles/Window.swift) asks the frontmost app for its focused window. macOS checks permission as each request arrives. A `guard` states what must be true to keep going. If a check fails, `throw` sends a problem back to the `catch` blocks in `apply`.
4. `Display.usableArea` in [Layout.swift](Sources/Tiles/Layout.swift) converts display coordinates and picks the display. `Window.move` reuses the last layout if the window, usable area and frame still match.
5. `Layout.apply` advances the horizontal cycle for **→**. It takes the new width and horizontal position from `Tile.frame` and keeps a tiled window's height and vertical position. On a 1,441-point display, the right half starts 720 points from the left and gets the remaining 721 points.
6. Back in `Window.move`, the app sends size and position requests through `write`. Some apps snap to text columns or enforce a minimum size. Tiles uses the size the app accepted to line up the right or bottom edge, then remembers the final frame for both cycles.

[ShortcutWindow.swift](Sources/Tiles/ShortcutWindow.swift) records a combination while the editor is focused. It uses ordinary window events and the shortcuts Tiles already owns, with no global keyboard monitor. When you edit a shortcut, `Shortcuts.commit` registers new keys before releasing old ones. If registration fails, it releases any new claims and keeps the current bindings. After a successful change it saves the bindings in `UserDefaults`.

## Icons

[Tiles.svg](Assets/Tiles.svg) is the editable source for the app icon. Four paths draw the frame and three panes. The gaps form a T. Run `just icon` to render each size from the SVG with `sips` and package them into `build/Tiles.icns` with `iconutil`. [MenuIcon.swift](Sources/Tiles/MenuIcon.swift) draws the same layout at 18 × 16 points in the menu bar’s light or dark color.

## Test and rebuild

- `just test` runs [shortcut tests](Tests/TilesTests/ShortcutTests.swift), [layout tests](Tests/TilesTests/LayoutTests.swift) and [a window test](Tests/TilesTests/WindowTests.swift). The window test needs a logged-in desktop. It uses two invisible windows of its own to check both cycles and what resets them.
- Quit Tiles before changing the build. `just build` creates the app without opening it. `just run` builds and opens it. Use the app bundle for permission testing so macOS sees the bundle identifier in [Info.plist](Info.plist).
- Both `just build` and [`just release`](#make-a-release) use [the same helper](scripts/bundle.sh) to assemble and sign a fresh app bundle. Only a release submits anything to Apple for notarization.
