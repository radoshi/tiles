import Foundation

// A binary property list holds exactly the data needed for this small app.
// The updater chooses every file name and permission. A download can't add
// a path, a symlink or an installer script. Only MacOS/Tiles can execute.
struct UpdatePackage: Codable {
    let info, executable, icon, license, signature, ticket: Data

    func write(to app: URL) throws {
        let contents = app.appending(path: "Contents")
        for folder in ["MacOS", "Resources", "_CodeSignature"] {
            try FileManager.default.createDirectory(at: contents.appending(path: folder),
                                                    withIntermediateDirectories: true)
        }
        try info.write(to: contents.appending(path: "Info.plist"))
        let binary = contents.appending(path: "MacOS/Tiles")
        try executable.write(to: binary)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: binary.path)
        try icon.write(to: contents.appending(path: "Resources/Tiles.icns"))
        try license.write(to: contents.appending(path: "Resources/LICENSE"))
        try signature.write(to: contents.appending(path: "_CodeSignature/CodeResources"))
        try ticket.write(to: contents.appending(path: "CodeResources"))
    }
}
