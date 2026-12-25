import BylawDefinitions
import Foundation
import StandardByLawsTestSupport

/// Writes the page of every bylaw into the checkout, and deletes the pages of bylaws that are gone.
@main
struct BylawDocs {
    static func main() throws {
        guard let workspace = ProcessInfo.processInfo.environment["BUILD_WORKSPACE_DIRECTORY"] else {
            throw NotRunByBazel()
        }
        let root = URL(filePath: workspace, directoryHint: .isDirectory)
        for page in try writtenPages(under: root) { try FileManager.default.removeItem(at: page) }
        for bylaw in [Bylaw].all {
            let page = root.appending(path: bylaw.pagePath)
            // The pages an earlier run wrote are gone, so what is left here was written by hand.
            guard !FileManager.default.fileExists(atPath: page.path) else {
                throw PageExists(path: bylaw.pagePath)
            }
            try FileManager.default.createDirectory(at: page.deletingLastPathComponent(), withIntermediateDirectories: true)
            try bylaw.page.write(to: page, atomically: true, encoding: .utf8)
            print("Wrote \(bylaw.pagePath)")
        }
    }

    /// The pages an earlier run wrote. A catalog's hand-written pages don't end with the notice.
    private static func writtenPages(under root: URL) throws -> [URL] {
        let sources = root.appending(path: "Sources")
        return try FileManager.default.subpathsOfDirectory(atPath: sources.path)
            .filter { $0.hasSuffix(".md") }
            .map { sources.appending(path: $0) }
            .filter { try String(contentsOf: $0, encoding: .utf8).hasSuffix(Bylaw.pageNotice + "\n") }
    }
}

/// The program was started without Bazel, which names the checkout to write to.
struct NotRunByBazel: Error, CustomStringConvertible {
    var description: String { "Run this through Bazel: just bylaw-docs" }
}

/// Something else is at the path of a bylaw's page: a page written by hand, or another bylaw's.
struct PageExists: Error, CustomStringConvertible {
    let path: String
    var description: String { "\(path) is already there. Give the bylaw another id." }
}
