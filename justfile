app := "build/Tiles.app"

# Swift builds an executable. Finder needs an app bundle with its icon and Info.plist.
build: icon
    #!/bin/sh
    set -eu
    # Use the sole valid Apple Development certificate in the login
    # keychain. A fingerprint selects it even if an expired certificate
    # has the same name. The private key stays in Keychain.
    identity="${SIGN_IDENTITY:-}"
    if [ -z "$identity" ]; then
        candidates=$(security find-identity -v -p codesigning | awk '/"Apple Development: / {print $2}' | sort -u)
        # Each fingerprint is one word. Don't guess between teams.
        set -- $candidates
        if [ "$#" -ne 1 ]; then
            echo "Found $# valid Apple Development identities. Expected one." >&2
            echo "Create one in Xcode or set SIGN_IDENTITY to a valid certificate fingerprint." >&2
            exit 1
        fi
        identity="$1"
    fi
    if [ "$identity" = "-" ]; then
        echo "Ad hoc signing would tie window access to a single build. Use Apple Development." >&2
        exit 1
    fi

    swift build -c release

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
    mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
    cp Info.plist "$bundle/Contents/"
    cp build/Tiles.icns LICENSE "$bundle/Contents/Resources/"
    cp .build/release/Tiles "$bundle/Contents/MacOS/"
    codesign --force --options runtime --sign "$identity" "$bundle"
    verify() {
        codesign --verify --strict -R='anchor apple generic and identifier "com.radoshi.Tiles"' "$1"
    }
    verify "$bundle"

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
    verify {{app}}
    touch {{app}}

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

# Package each Mac icon size at standard and Retina resolutions.
icon:
    #!/bin/sh
    set -eu
    if [ build/Tiles.icns -nt Assets/Tiles.png ]; then exit 0; fi
    mkdir -p build/Tiles.iconset
    for size in 16 32 128 256 512; do
        base=build/Tiles.iconset/icon_${size}x${size}
        sips -Z "$size" Assets/Tiles.png --out "$base.png" >/dev/null
        sips -Z "$((size * 2))" Assets/Tiles.png --out "$base@2x.png" >/dev/null
    done
    iconutil -c icns build/Tiles.iconset -o build/Tiles.icns
