# Use an ad hoc signature for local use unless you set SIGN_IDENTITY.
identity := env("SIGN_IDENTITY", "-")
app := "build/Tiles.app"

# Swift builds an executable. Finder needs an app bundle with its icon and Info.plist.
build: icon
    #!/bin/sh
    set -eu
    swift build -c release

    # macOS remembers a code requirement, not just the app's name or path.
    # For an ad hoc build this requirement contains the exact build's hash.
    requirement() {
        codesign -d -r- {{app}} 2>&1 | sed -n 's/^.*designated => //p'
    }
    previous="$(requirement)"

    mkdir -p {{app}}/Contents/MacOS {{app}}/Contents/Resources
    cp Info.plist {{app}}/Contents/
    cp build/Tiles.icns {{app}}/Contents/Resources/
    cp .build/release/Tiles {{app}}/Contents/MacOS/
    codesign --force --options runtime --sign "{{identity}}" {{app}}
    codesign --verify --strict {{app}}
    touch {{app}}
    if [ -n "$previous" ] && [ "$previous" != "$(requirement)" ]; then
        echo "Tiles’ signing identity changed. Existing window access may no longer work." >&2
        echo "If so, run 'just access' and remove and re-add Tiles in System Settings." >&2
    fi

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
