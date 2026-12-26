import Foundation
import Security

extension Update {
    // Never update a development checkout, a translocated download, or an
    // app on a mounted disk image. Don't ask for admin rights to replace it.
    static func installedApp() throws -> URL {
        let app = Bundle.main.bundleURL
        let folders = ["/Applications", FileManager.default.homeDirectoryForCurrentUser.path + "/Applications"]
        guard folders.contains(where: { app.path == $0 + "/Tiles.app" }),
              app.resolvingSymlinksInPath().path == app.path,
              try app.resourceValues(forKeys: [.volumeIsLocalKey]).volumeIsLocal == true,
              FileManager.default.isWritableFile(atPath: app.deletingLastPathComponent().path)
        else { throw Problem.manualInstall }
        return app
    }

    // This is the Developer ID requirement of the first public release,
    // plus Apple's notarization check. The two OIDs identify Apple’s
    // Developer ID authority and a Developer ID Application certificate.
    // Pin the team rather than one certificate so renewals keep working.
    static func verifiedVersion(of app: URL) throws -> (version: String, build: Int) {
        // Check the expected executable name before asking macOS to locate it.
        // Read the file directly because Bundle can cache a replaced app's plist.
        // The version becomes trustworthy only after the signature check.
        let data = try Data(contentsOf: app.appending(path: "Contents/Info.plist"))
        guard let info = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              info["CFBundleIdentifier"] as? String == "com.radoshi.Tiles",
              info["CFBundlePackageType"] as? String == "APPL",
              info["CFBundleExecutable"] as? String == "Tiles",
              let version = info["CFBundleShortVersionString"] as? String,
              let number = info["CFBundleVersion"] as? String, let build = Int(number),
              let minimum = info["LSMinimumSystemVersion"] as? String
        else { throw Problem.invalidApp }

        let rule = """
            anchor apple generic and identifier "com.radoshi.Tiles"
            and certificate 1[field.1.2.840.113635.100.6.2.6] exists
            and certificate leaf[field.1.2.840.113635.100.6.1.13] exists
            and certificate leaf[subject.OU] = "2B577P7GAP" and notarized
            """
        var requirement: SecRequirement?
        var code: SecStaticCode?
        let flags = SecCSFlags(rawValue: kSecCSStrictValidate | kSecCSCheckAllArchitectures |
                               kSecCSCheckNestedCode | kSecCSRestrictSymlinks | kSecCSAllowNetworkAccess)
        guard SecRequirementCreateWithString(rule as CFString, [], &requirement) == errSecSuccess,
              let requirement,
              SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, flags, requirement) == errSecSuccess
        else { throw Problem.invalidApp }

        let os = ProcessInfo.processInfo.operatingSystemVersion
        guard try ![os.majorVersion, os.minorVersion, os.patchVersion].lexicographicallyPrecedes(numbers(minimum))
        else { throw Problem.incompatible }
        return (version, build)
    }

    // Work on the same local volume so one atomic exchange installs the
    // update and keeps the old copy available until the new app launches.
    func install(_ data: Data, at app: URL, launch: @MainActor @Sendable () async throws -> Void) async throws {
        let files = FileManager.default
        let folder = try files.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                   appropriateFor: app, create: true)
        var preserveBackup = false
        defer { if !preserveBackup { try? files.removeItem(at: folder) } }
        try files.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
        let staged = folder.appending(path: "Tiles.app")
        guard data.starts(with: "bplist00".utf8),
              let package = try? PropertyListDecoder().decode(UpdatePackage.self, from: data)
        else { throw Problem.invalidDownload }
        try package.write(to: staged)

        let next = try Self.verifiedVersion(of: staged)
        let old = try Self.verifiedVersion(of: app)
        guard next.version == version, next.build > old.build,
              try Self.numbers(old.version).lexicographicallyPrecedes(Self.numbers(next.version))
        else { throw Problem.invalidApp }

        // macOS may put the temporary folder under /var, itself a symlink.
        // Hold that private directory open and reject symlinks in both
        // the relative staging name and the entire Applications path.
        let directory = open(folder.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard directory >= 0 else { throw Problem.manualInstall }
        defer { close(directory) }
        func exchange() -> Bool {
            renameatx_np(directory, staged.lastPathComponent, AT_FDCWD, app.path,
                         UInt32(RENAME_SWAP | RENAME_NOFOLLOW_ANY)) == 0
        }
        guard exchange() else { throw Problem.manualInstall }
        do {
            // Check both paths again before launch in case another copy
            // replaced the installed app while we were preparing the update.
            guard try Self.verifiedVersion(of: staged) == old,
                  try Self.verifiedVersion(of: app) == next else { throw Problem.invalidApp }
            try await launch()
        } catch {
            guard exchange() else {
                preserveBackup = true
                throw Problem.recovery(staged)
            }
            throw error
        }
    }
}
