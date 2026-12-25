import Bylaws
import Foundation

extension Bylaw.Example {
    /// The example's files, written to a directory of their own as a project.
    ///
    /// They go to the disk because that is the only place swift-bylaws reads a `Package.swift` from.
    struct Project {
        private let files: [File]
        private let directory = FileManager.default.temporaryDirectory.appending(path: "bylaw-\(UUID().uuidString)")

        /// Writes the files. ``remove()`` deletes them.
        init(_ files: [File]) throws {
            self.files = files
            for file in files {
                let url = directory.appending(path: file.path)
                try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                try file.code.write(to: url, atomically: true, encoding: .utf8)
            }
        }

        var codebase: Codebase { Codebase(root: .directory(directory.path)) }

        /// The example's line that `location` is on, or 0 for a place in none of its files.
        func line(of location: DeclarationLocation) -> Int {
            // The end of the path, as the temporary directory goes by more than one name on macOS.
            let suffix = "/\(directory.lastPathComponent)/"
            guard let root = location.filePath.range(of: suffix) else { return 0 }
            let path = location.filePath[root.upperBound...]
            return files.first { $0.path == path }.map { $0.linesBefore + location.line } ?? 0
        }

        func remove() { try? FileManager.default.removeItem(at: directory) }
    }
}
