import Foundation

// Run only by 'just release'. Package the same app Apple notarized inside
// the DMG, with its own ticket so macOS can check the app independently.
@main
struct PackUpdate {
    static func main() throws {
        let contents = URL(filePath: CommandLine.arguments[1]).appending(path: "Contents")
        let output = URL(filePath: CommandLine.arguments[2])
        func read(_ path: String) throws -> Data {
            try Data(contentsOf: contents.appending(path: path))
        }
        let files = try UpdatePackage(
            info: read("Info.plist"), executable: read("MacOS/Tiles"),
            icon: read("Resources/Tiles.icns"), license: read("Resources/LICENSE"),
            signature: read("_CodeSignature/CodeResources"), ticket: read("CodeResources")
        )
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        let data = try encoder.encode(files)
        guard data.count <= Update.maximumSize else { throw Update.Problem.invalidDownload }
        try data.write(to: output)

        // Reconstruct the download for the release recipe to verify.
        let copy = output.deletingLastPathComponent().appending(path: "Check.app")
        try PropertyListDecoder().decode(UpdatePackage.self, from: data).write(to: copy)
        let release = try Update.verifiedVersion(of: copy)
        _ = try Update.numbers(release.version)
        print("Verified update for Tiles \(release.version) (build \(release.build))")
    }
}
