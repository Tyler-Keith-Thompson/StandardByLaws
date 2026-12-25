// Hand-worked cases for the types whose functions a library may have given their signatures. Each test
// is self-contained: it writes its own sources inline and states its own expectations.

import BylawDefinitions
import Testing

@Suite("Types a library shapes", .timeLimit(.minutes(1)))
struct LibraryShapesTests {
    @Test("A type that inherits from one the codebase doesn't declare is shaped by a library", arguments: [
        ("struct Disk: AsyncMiddleware {}", ["Disk"]),
        ("final class Disk: NSObject {}", ["Disk"]),
        ("struct Disk: Sendable, NIO.Handler {}", ["Disk"]),
        ("struct Disk: Collector<Int> {}", ["Disk"]),
        ("struct Disk {}; extension Disk: AsyncMiddleware {}", ["Disk"]),
        ("extension NIO.Channel: AsyncMiddleware {}", ["Channel"]),
        ("enum Server { struct Disk: AsyncMiddleware {} }", ["Disk"]),
        ("protocol Store: AsyncMiddleware {}", ["Store"]),
        ("protocol Store: AsyncMiddleware {}; struct Disk: Store {}", ["Disk", "Store"]),
    ])
    func shaped(source: String, expected: [String]) async throws {
        let sut = Codebase(root: .sources(["Disk.swift": source]))

        let actual = try await sut.typesALibraryShapes

        #expect(actual.sorted() == expected)
    }

    @Test("A type that inherits only from the codebase and the standard library isn't", arguments: [
        "struct Disk {}",
        "protocol Store {}; struct Disk: Store {}",
        "class Store {}; final class Disk: Store {}",
        "struct Disk: Hashable, Codable, @unchecked Sendable {}",
        "struct Disk: Swift.Sendable, ~Copyable {}",
        "struct Library {}; extension Library {}",
    ])
    func unshaped(source: String) async throws {
        let sut = Codebase(root: .sources(["Disk.swift": source]))

        let actual = try await sut.typesALibraryShapes

        #expect(actual.isEmpty)
    }

    @Test("A type's unqualified name is its last", arguments: [
        ("Message", "Message"),
        ("SwiftProtobuf.Message", "Message"),
        ("@unchecked Sendable", "Sendable"),
        ("~Copyable", "Copyable"),
        ("Collector<Int>", "Collector"),
        ("Server.Collector<[Swift.Int]>", "Collector"),
        ("", ""),
    ])
    func unqualified(written: String, expected: String) {
        #expect(written.unqualifiedTypeName == expected)
    }
}
