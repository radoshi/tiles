app := "build/Tiles.app"

# Update the local app, keeping its window access across rebuilds.
build: icon
    #!/bin/sh
    set -eu
    . ./scripts/bundle.sh
    identity=$(signing_identity "Apple Development" "${SIGN_IDENTITY:-}")

    # Sign a fresh bundle first. If Keychain access or signing fails,
    # the working copy of Tiles is still intact.
    stage=$(mktemp -d build/.signing.XXXXXX)
    cleanup() {
        # If installation or verification failed, put the old app back.
        if [ "$?" -ne 0 ] && [ -d "$stage/previous.app" ]; then
            if [ -d {{app}} ]; then mv {{app}} "$stage/rejected.app"; fi
            mv "$stage/previous.app" {{app}}
        fi
        rm -rf "$stage"
    }
    trap cleanup EXIT
    bundle="$stage/Tiles.app"
    build_app "$bundle" "$identity"

    # Check the new app against the same rule macOS saved for the old one.
    previous=$(codesign -d -r- {{app}} 2>&1 | sed -n 's/^.*designated => //p')
    if [ -n "$previous" ] && ! codesign --verify -R="$previous" "$bundle" 2>/dev/null; then
        echo "Tiles’ signing identity changed. Existing window access may no longer work." >&2
        echo "If so, run 'just access' and remove and re-add Tiles in System Settings." >&2
    fi
    # Merging folders leaves removed resources behind, breaking the signature.
    # Both moves stay within build/ so each is a directory rename.
    if [ -d {{app}} ]; then mv {{app}} "$stage/previous.app"; fi
    mv "$bundle" {{app}}
    verify_app {{app}}
    touch {{app}}

# Send the signed disk image to Apple for notarization. Publishing is separate.
release: test icon
    #!/bin/sh
    set -eu
    . ./scripts/bundle.sh
    identity=$(signing_identity "Developer ID Application" "${RELEASE_IDENTITY:-}")
    profile="${NOTARY_PROFILE:-tiles-notary}"

    # Allow local test builds, but only publish from a clean Git checkout.
    revision=local
    if status=$(git status --porcelain 2>/dev/null) && [ -z "$status" ]; then
        revision=$(git rev-parse HEAD)
    fi

    # Never re-sign the app the developer may be running.
    stage=$(mktemp -d build/.release.XXXXXX)
    trap 'rm -rf "$stage"' EXIT
    folder="$stage/Tiles"
    image="$stage/Tiles.dmg"
    build_app "$folder/Tiles.app" "$identity" --timestamp
    ln -s /Applications "$folder/Applications"

    # UDZO is a compressed, read-only disk image. Sign both layers, but
    # submit only the outer file that people will download.
    diskutil image create from --format UDZO "$folder" "$image"
    codesign --timestamp --sign "$identity" --identifier com.radoshi.Tiles.dmg "$image"
    codesign --verify --strict "$image"
    echo "Waiting for Apple to notarize Tiles.dmg…"
    result="$stage/notarization.plist"
    xcrun notarytool submit "$image" --keychain-profile "$profile" --wait --output-format plist > "$result"
    plutil -p "$result"
    test "$(plutil -extract status raw -o - "$result")" = Accepted

    # Attach Apple's ticket so Gatekeeper can check the download offline.
    xcrun stapler staple "$image"
    xcrun stapler validate "$image"
    spctl --assess --type open --context context:primary-signature --verbose "$image"

    # The same notarization covers the app inside the DMG. Staple the
    # app as well, then verify a round trip through the in-app update format.
    xcrun stapler staple "$folder/Tiles.app"
    swiftc -swift-version 6 Sources/Tiles/Update.swift Sources/Tiles/Install.swift \
        Sources/Tiles/UpdatePackage.swift scripts/PackUpdate.swift -o "$stage/pack"
    "$stage/pack" "$folder/Tiles.app" "$stage/Tiles.update"
    xcrun stapler validate "$stage/Check.app"

    # Replace previous downloads only after every check passes.
    mv "$image" build/Tiles.dmg
    mv "$stage/Tiles.update" build/Tiles.update
    checksum=$(shasum -a 256 build/Tiles.dmg build/Tiles.update)
    echo "$checksum"
    # Remember the source and exact bytes so publish never has to rebuild.
    echo "$revision $checksum" > build/Tiles.release

# Publish the tested image to GitHub Releases. Keep its name stable for the README.
publish:
    #!/bin/sh
    set -eu
    version=$(plutil -extract CFBundleShortVersionString raw -o - Info.plist)
    tag="v$version"
    commit=$(git rev-parse HEAD)
    repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner)
    remote=$(gh api "repos/$repo/commits/main" --jq .sha)
    status=$(git status --porcelain)
    if [ -n "$status" ] || [ "$commit" != "$remote" ]; then
        echo "Commit your changes and push them to $repo on main before publishing." >&2
        exit 1
    fi
    existing=$(git ls-remote --tags origin "refs/tags/$tag")
    if [ -n "$existing" ]; then
        echo "$tag already exists. Bump the version in Info.plist for a new release." >&2
        exit 1
    fi
    image=build/Tiles.dmg
    update=build/Tiles.update
    if [ ! -f "$image" ] || [ ! -f "$update" ] || [ ! -f build/Tiles.release ] || \
       [ "$(cat build/Tiles.release)" != "$commit $(shasum -a 256 "$image" "$update")" ]; then
        echo "Run just release on this commit and test the DMG before publishing." >&2
        exit 1
    fi
    xcrun stapler validate "$image"
    gh release create "$tag" "$image" "$update" --repo "$repo" --target "$commit" --latest \
        --title "Tiles $version" --generate-notes \
        --notes "[Download Tiles for macOS](https://github.com/$repo/releases/download/$tag/Tiles.dmg)"

run: build launch

# Open the existing app without rebuilding or signing it again.
launch:
    open {{app}}

# Show the exact signed bundle to select in the permission pane.
access:
    codesign --verify --strict {{app}}
    open -R {{app}}
    open 'x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility'

test:
    swift test

# Render every Finder and Dock size directly from the editable SVG.
icon:
    #!/bin/sh
    set -eu
    if [ build/Tiles.icns -nt Assets/Tiles.svg ]; then exit 0; fi
    mkdir -p build/Tiles.iconset
    for size in 16 32 128 256 512; do
        base=build/Tiles.iconset/icon_${size}x${size}
        sips -s format png -Z "$size" Assets/Tiles.svg --out "$base.png" >/dev/null
        sips -s format png -Z "$((size * 2))" Assets/Tiles.svg --out "$base@2x.png" >/dev/null
    done
    iconutil -c icns build/Tiles.iconset -o build/Tiles.icns
