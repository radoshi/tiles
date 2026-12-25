# Use an ad hoc signature for local use unless you set SIGN_IDENTITY.
identity := env("SIGN_IDENTITY", "-")
app := "build/Tiles.app"

# Swift builds an executable. Finder needs a bundle containing it and Info.plist.
build:
    swift build -c release
    mkdir -p {{app}}/Contents/MacOS
    cp Info.plist {{app}}/Contents/
    cp .build/release/Tiles {{app}}/Contents/MacOS/
    codesign --force --options runtime --sign "{{identity}}" {{app}}
    codesign --verify --strict {{app}}

run: build
    open {{app}}

test:
    swift test
