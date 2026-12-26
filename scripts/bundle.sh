# Shared by the build and release recipes in the justfile.

# Select a certificate by type and, optionally, fingerprint. An identity
# includes its matching private key, which stays in Keychain.
signing_identity() {
    kind=$1
    matches=$(security find-identity -v -p codesigning |
        awk -v kind="$kind" -v id="$2" '
            index($0, "\"" kind ": ") && (id == "" || $2 == toupper(id)) { print $2 }
        ' | sort -u)
    # Each fingerprint is one word. Never guess between developer teams.
    # shellcheck disable=SC2086
    set -- $matches
    if [ "$#" -ne 1 ]; then
        echo "Expected one valid $kind signing identity, found $#. See README.md for setup." >&2
        return 1
    fi
    echo "$1"
}

verify_app() {
    codesign --verify --strict -R='anchor apple generic and identifier "com.radoshi.Tiles"' "$1"
}

# Swift builds an executable. Finder needs it inside an app bundle with
# its icon and Info.plist. The caller supplies a fresh path for each build.
build_app() (
    bundle=$1
    identity=$2
    shift 2  # Remaining arguments are codesign options such as --timestamp.
    swift build -c release
    mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
    cp Info.plist "$bundle/Contents/"
    cp build/Tiles.icns LICENSE "$bundle/Contents/Resources/"
    cp .build/release/Tiles "$bundle/Contents/MacOS/"
    codesign --force --options runtime --sign "$identity" "$@" "$bundle"
    verify_app "$bundle"
)
