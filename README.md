<div align="center">

<img src="Assets/Tiles.svg" width="104" height="104" alt="">

# Tiles

**Arrange windows on your Mac with five keyboard shortcuts.**<br>
A free, open-source menu bar app that works offline.

<a href="https://github.com/radoshi/tiles/releases/latest/download/Tiles.dmg"><img src="Assets/Download.svg" width="260" height="56" alt="Download Tiles for macOS"></a><br>
Apple silicon · macOS 27.3 or later · Signed and notarized

[Get started](#get-started) · [Shortcuts](#keyboard-shortcuts) · [Updates](#updates) · [Privacy and security](#privacy-and-security) · [Release notes](https://github.com/radoshi/tiles/releases/latest)

</div>

## Get started

1. [Download Tiles.dmg](https://github.com/radoshi/tiles/releases/latest/download/Tiles.dmg), open it and drag **Tiles** into **Applications**. Eject the disk image and open Tiles from Applications.
2. **Try a corner.** In the welcome window, hold <kbd>Control</kbd> + <kbd>Option</kbd> and press <kbd>←</kbd>, then <kbd>↑</kbd>. You can also click the arrows. Only the sample window moves, so you can try this before granting access.
3. Click **Open Settings…** and [choose which apps Tiles can control](#manage-window-access). Switch to a window in one of those apps and try the same keys.

Tiles lives in the menu bar. Click the three-pane icon to pick a layout, reopen **Welcome to Tiles…** or turn on **Launch at Login**. Choose **Show in Dock** to include Tiles in the Dock and the Command-Tab switcher.

## Keyboard shortcuts

| Hold <kbd>Control</kbd> + <kbd>Option</kbd> and press | What happens |
| --- | --- |
| <kbd>←</kbd> or <kbd>→</kbd> | Align left or right. Each press cycles the width through ½ → ⅓ → full → ⅔. |
| <kbd>↑</kbd> or <kbd>↓</kbd> | Take the top or bottom half. Press again for full height. |
| <kbd>Return</kbd> or keypad <kbd>Enter</kbd> | Fill the screen, leaving room for the menu bar and Dock. |

**Combine arrows.** Left and right change the width. Up and down change the height. Hold **Control + Option** and press **←** for the left half, **↑** for the top-left quarter, then **↑** again to return to the left half. There’s no time limit between presses.

Tiles keeps the window on its current display. If it spans two displays, Tiles uses the one containing more of the window.

<details>
<summary>Change a shortcut</summary>

Open **Tiles → Keyboard Shortcuts…** in the menu bar. Click the shortcut beside an action and press your new combination. Changes take effect immediately and stay on this Mac.

- Include Control, Option or Command. You can add Shift. F1 through F20 also work alone when your keyboard sends a function key.
- Press **Esc** to cancel or **Delete** to clear a shortcut. You can still use the action from the menu.
- To swap shortcuts, clear one first. Return and keypad Enter share the same assignment.
- Click **Restore Defaults** to bring back the five original shortcuts.

</details>

<details>
<summary>How repeated presses work</summary>

Switching to the opposite arrow starts that direction at half. **Control + Option + Return** resets both cycles.

If you move a window by hand or switch windows, Tiles starts a fresh cycle. It keeps the other dimension if the window still fits the grid. Otherwise, the first arrow gives you a clean half of the screen.

</details>

## Updates

**Upgrading from 0.1?** Quit Tiles, [download the latest DMG](https://github.com/radoshi/tiles/releases/latest/download/Tiles.dmg) and replace Tiles in Applications. Open the new copy. You only need to do this once to get the updater.

Starting with 0.2, choose **Tiles → Check for Updates…**. If a new version is available, choose **Update and Restart** or **Later**. If you choose Later, **Update Available** stays in the menu until you quit. Click it to install that version.

Tiles checks only when you ask. It verifies the download before replacing the app. If macOS can’t launch the update, Tiles tries to put the previous version back. If you can’t write to Applications, use the DMG to install manually.

## Privacy and security

Tiles uses macOS Accessibility to move and resize the focused window. [Apple’s warning](https://support.apple.com/en-us/149699) describes everything that access could allow, including reading sensitive data and monitoring typing.

- **Windows.** Tiles checks the window’s position, size and full-screen state. It never reads titles or contents, takes screenshots or requests Full Disk Access.
- **Keyboard.** macOS tells Tiles when you press a shortcut. Tiles doesn’t log what you type.
- **Data.** Your settings stay on your Mac. Tiles collects no analytics.
- **Updates.** Tiling works offline. Only a manual check or download contacts GitHub. GitHub sees your IP address and the requested release. Tiles sends no window information, shortcuts or device identifier.

### Manage window access

Choose **Tiles → Window Access…** to open **System Settings → Privacy & Security → System & App Protection Override**. Turn on Tiles. If it’s missing, click **+** and look under **Recently Requested**.

- **Selected apps.** If macOS offers **Choose Apps**, pick just the apps you want to tile.
- **All apps.** Choose **Override System Protections**, review the warning and confirm **Allow System & App Protection Override** if you agree.

Check your current access in **Tiles → About Tiles…**. To revoke access, turn off Tiles in the same System Settings pane. To switch from selected apps to all apps, you may need to remove Tiles and add it again.

<details>
<summary>What if a shortcut does nothing or the menu bar icon shows an exclamation mark?</summary>

Click the Tiles icon to read the message at the top of the menu.

- **Window access.** A dash beside **Window Access…** means selected apps are allowed. Check that the app you’re using is on the list. A checkmark means all apps are allowed. If you need to add Tiles manually, choose **Show Tiles in Finder**.
- **Shortcut in use.** Quit any other app using the same keys, then record the shortcut again in **Keyboard Shortcuts…**. If shortcuts failed to start, restart Tiles. You can still use the menu.
- **Window won’t move.** Exit full screen and try a resizable window. Some apps limit how small their windows can get.

</details>

---

## Hack on Tiles

Tiles is written in Swift using native macOS frameworks, with [no third-party dependencies](Package.swift). It was built with Astra and is available under the [BSD 2-Clause license](LICENSE).

[Build from source](#build-from-source) · [Code walkthrough](#read-the-code-by-following-a-keypress) · [Tests](#test-and-rebuild) · [Releases](#make-a-release) · [Roadmap](#roadmap)

### Build from source

On macOS 27.3 or later, install Xcode with the matching macOS SDK, [just](https://github.com/casey/just) and an [Apple Development signing identity](#how-signing-works). Quit any running copy of Tiles so the new build can register its shortcuts.

```sh
git clone https://github.com/radoshi/tiles.git
cd tiles
just run
```

You can also [download the source ZIP](https://github.com/radoshi/tiles/archive/refs/heads/main.zip), unzip it and use `just run` inside the extracted folder.

`just run` builds, signs and opens `build/Tiles.app`. [Grant window access](#manage-window-access) to this copy. On later launches, open the app directly or use `just launch` to skip the rebuild.

### Read the code by following a keypress

Open `Package.swift` in Xcode, or use any text editor. Start with [Layout.swift](Sources/Tiles/Layout.swift) for the geometry. Then follow **Control + Option + →** through the app.

1. [main.swift](Sources/Tiles/main.swift) starts AppKit's event loop. When launch finishes, the delegate builds the menu and registers the shortcuts. The app can now wait for events.
2. [Shortcuts.swift](Sources/Tiles/Shortcuts.swift) asks macOS to send an event for each specific combination. [Shortcut.swift](Sources/Tiles/Shortcut.swift) turns each key and its modifiers into a numeric ID. Tiles looks up the action assigned to that ID. Menu clicks already know the action, so both routes end up in `apply`.
3. [Window.swift](Sources/Tiles/Window.swift) asks the frontmost app for its focused window. macOS checks permission as each request arrives. A `guard` states what must be true to keep going. If a check fails, `throw` sends a problem back to the `catch` blocks in `apply`.
4. `Display.usableArea` in [Layout.swift](Sources/Tiles/Layout.swift) converts display coordinates and picks the display. `Window.move` reuses the last layout if the window, usable area and frame still match.
5. `Layout.apply` advances the horizontal cycle for **→**. It takes the new width and horizontal position from `Tile.frame` and keeps a tiled window's height and vertical position. On a 1,441-point display, the right half starts 720 points from the left and gets the remaining 721 points.
6. Back in `Window.move`, the app sends size and position requests through `write`. Some apps snap to text columns or enforce a minimum size. Tiles uses the size the app accepted to line up the right or bottom edge, then remembers the final frame for both cycles.

[ShortcutWindow.swift](Sources/Tiles/ShortcutWindow.swift) records a combination while the editor is focused. It uses ordinary window events and the shortcuts Tiles already owns, with no global keyboard monitor. When you edit a shortcut, `Shortcuts.commit` registers new keys before releasing old ones. If registration fails, it releases any new claims and keeps the current bindings. After a successful change it saves the bindings in `UserDefaults`.

[InfoWindow.swift](Sources/Tiles/InfoWindow.swift) builds the Welcome and About windows and refreshes the access status when either regains focus. While Welcome has focus, shortcuts go to [TilePreview.swift](Sources/Tiles/TilePreview.swift). It runs the same layout code on a sample rectangle without querying another app.

Tiles stores shortcut bindings, the Dock preference and whether you’ve seen Welcome in `UserDefaults`. The last window placement stays in memory until you quit. macOS manages [Launch at Login](https://developer.apple.com/documentation/servicemanagement/smappservice/mainapp).

### How the updater works

1. [UpdateMenu.swift](Sources/Tiles/UpdateMenu.swift) starts a check only on a menu click. [Update.swift](Sources/Tiles/Update.swift) asks [GitHub for the latest stable release](https://docs.github.com/en/rest/releases/releases#get-the-latest-release) using an ephemeral session without cookies or saved credentials. It compares numeric versions and remembers the offered tag, file size and SHA-256 digest.
2. When you choose to install, Tiles downloads that version from a fixed GitHub URL. It accepts redirects only to GitHub’s release asset host and caps downloads at 8 MiB. The digest catches a changed file. GitHub controls that digest, so Tiles independently checks the publisher.
3. [UpdatePackage.swift](Sources/Tiles/UpdatePackage.swift) writes six fixed files into a private folder on the same volume. Only the app binary gets execute permission. [Install.swift](Sources/Tiles/Install.swift) asks macOS to verify the signed resources, bundle ID, Developer ID Application certificate, team and notarization. The signed version must match the offer, the version and build must both increase, and the installed macOS must be supported.
4. Tiles swaps the two bundles atomically and keeps the old one until macOS reports a successful launch. It releases the global shortcuts before starting the new copy. If launch fails, it reclaims the shortcuts and swaps back. If the swap back fails, it reveals the backup in Finder.

Only official releases installed as `/Applications/Tiles.app` or `~/Applications/Tiles.app` can replace themselves. The updater runs as the current user, without a privileged helper or shell commands. Forks that distribute updates need their own GitHub URLs and [signing requirement](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements).

### Test and rebuild

- `just test` runs [shortcut tests](Tests/TilesTests/ShortcutTests.swift), [layout tests](Tests/TilesTests/LayoutTests.swift), [offline update checks](Tests/TilesTests/UpdateTests.swift) and [a window test](Tests/TilesTests/WindowTests.swift). The window test needs a logged-in desktop. It uses two invisible windows of its own to check both cycles and what resets them.
- Quit Tiles before changing the build. `just build` creates the app without opening it. `just run` builds and opens it. Use the app bundle for permission testing so macOS sees the bundle identifier in [Info.plist](Info.plist).
- Both `just build` and [`just release`](#make-a-release) use [the same helper](scripts/bundle.sh) to assemble and sign a fresh app bundle. Only a release submits anything to Apple for notarization.

### Icons

[Tiles.svg](Assets/Tiles.svg) is the editable source for the app icon. Four paths draw the frame and three panes. The gaps form a T. Run `just icon` to render each size from the SVG with `sips` and package them into `build/Tiles.icns` with `iconutil`. [MenuIcon.swift](Sources/Tiles/MenuIcon.swift) draws the same layout at 18 × 16 points in the menu bar’s light or dark color.

### How signing works

macOS uses a [designated requirement](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements) to recognize an app across updates. A local build and a downloaded release use different signing identities, so switching between them may require granting window access again. Each local rebuild checks the previous app’s requirement and warns if the new signature no longer matches.

- Run `security find-identity -v -p codesigning` to see usable signing identities. If you need one, open **Xcode → Settings → Apple Accounts**, select your team and use **Manage Certificates → + → Apple Development**.
- The build automatically uses the only valid Apple Development identity. If there are several, set `SIGN_IDENTITY` in your shell to the fingerprint of the one you want. Use the same identity across builds. The private key stays in Keychain.
- The build stops if it can’t select a certificate, and rejects ad hoc signing. It signs and verifies a fresh app, replaces the whole bundle in `build/Tiles.app` and restores the previous copy if final verification fails.

#### If shortcuts stop working after a rebuild

Open the Tiles menu to read the message behind the **!**. If you see a dash beside **Window Access…**, check that the app you're tiling is allowed. If there's no mark even though Tiles appears enabled in System Settings, the permission may still refer to an older build. Restarting leaves that permission unchanged.

1. Run `just access` from this directory. It verifies the existing build, selects it in Finder and opens System & App Protection Override. It doesn't change permissions or rebuild the app.
2. Remove the old Tiles entry with **−** and add the selected `build/Tiles.app` with **+**. [Choose which apps to allow](#manage-window-access). This leaves your shortcut choices intact.
3. Reopen the Tiles menu to refresh the checkmark. Try a shortcut on a resizable Finder window.

### Make a release

Run `just release` to produce `build/Tiles.dmg` for manual installs and `build/Tiles.update` for the updater. It runs the tests, builds a separate copy of Tiles and signs both the app and disk image with **Developer ID Application**. Your local `build/Tiles.app` stays untouched.

For the first release on a Mac, install a [Developer ID Application certificate](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) and store a [notarization profile](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow) in Keychain. Replace the email and team ID below. Enter the [app-specific password](https://support.apple.com/en-us/102654) only at the password prompt.

```sh
xcrun notarytool store-credentials tiles-notary --apple-id "you@example.com" --team-id "TEAM_ID"
```

If you have several Developer ID Application identities, set `RELEASE_IDENTITY` to the desired fingerprint. Set `NOTARY_PROFILE` to use a different Keychain profile.

The [release recipe](justfile) sends the signed DMG to Apple. Once Apple accepts it, the recipe attaches the ticket to the [disk image](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution) and verifies it with Gatekeeper. [PackUpdate.swift](scripts/PackUpdate.swift) packages the same signed app and its own notarization ticket as a binary property list. The recipe reconstructs the app, runs the updater’s signature check, validates the ticket and records both SHA-256 checksums.

#### Publish on GitHub

1. Increase both the version (such as `0.3` or `0.3.1`) and the integer build number in [Info.plist](Info.plist). Commit and push to `main`.
2. Run `just release` from a clean checkout. Test the install from `build/Tiles.dmg`.
3. With the [GitHub CLI](https://cli.github.com/) signed in, run `just publish`. It checks the commit, both checksums and the DMG ticket, then publishes both files with release notes and a tag such as `v0.2`.

The button above follows [GitHub’s latest release](https://docs.github.com/en/repositories/releasing-projects-on-github/linking-to-releases). Keep both asset names and the six fields in the update package stable across versions. The signing key and notarization credentials stay in your Mac’s Keychain.

### Roadmap

- **Preview a move.** Briefly highlight the destination rectangle. Make the preview optional.
- **Adjust spacing.** Set a gap between tiled windows, including zero for edge-to-edge layouts.
- **Collect preferences.** Give General, Shortcuts and About a shared native settings window.
- **Show Tiles in action.** Build a small download page with animated examples of combining arrows.
