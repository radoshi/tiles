import Foundation
import Testing
@testable import Tiles

// Exercise release selection offline. No test contacts GitHub or installs an app.
@Test func stableUpdatesOnly() throws {
    func check(_ tag: String, preview: Bool = false) throws -> String? {
        let release = """
        {"tag_name":"\(tag)","draft":false,"prerelease":\(preview),"assets":[
          {"name":"Tiles.update","size":100,"digest":"sha256:\(String(repeating: "a", count: 64))"}
        ]}
        """
        return try Update.available(in: Data(release.utf8), current: "0.9")?.version
    }
    #expect(try check("v0.10") == "0.10")
    #expect(try check("v0.9.1") == "0.9.1")
    #expect(try check("v0.9.0") == nil)
    #expect(try check("v0.8") == nil)
    #expect(throws: Update.Problem.self) { try check("v1.0", preview: true) }
    #expect(throws: Update.Problem.self) { try check("v1.0/other") }
}
