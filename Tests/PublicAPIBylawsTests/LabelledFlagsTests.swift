// Hand-worked cases for "A call says what its Boolean flag means". Each test is self-contained: it
// writes its own sources inline and states its own expectations.

import PropertyBased
import PublicAPIBylaws
import StandardByLawsTestSupport
import Testing

@Suite("Labelled flags", .timeLimit(.minutes(1)))
struct LabelledFlagsTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.labelledFlags.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "labelled-flags")
        #expect(sut.name == "A call says what its Boolean flag means")
        #expect(sut.hint == "label the flag, or take an enum whose cases name each behavior")
    }

    @Test("A public function or initializer with an unlabelled flag after another argument is reported, at its line", arguments: [
        "public func render(_ page: Page, _ animated: Bool) {}",
        "public func render(_ page: Page, _ animated: Bool = true) {}",
        "public func render(page: Page, _ animated: Bool) {}",
        "public func render(_ page: Page, _ animated: Bool, scale: Double) {}",
        "public func render(_ page: Page, scale: Double, _ animated: Bool) {}",
        "public struct Renderer { public init(_ size: Size, _ isOpaque: Bool) {} }",
        "public struct Renderer { public static func render(_ page: Page, _ animated: Bool) {} }",
        "open class Renderer { open func render(_ page: Page, _ animated: Bool) {} }",
        "public protocol Renderer { func render(_ page: Page, _ animated: Bool) }",
        "public extension Renderer { func render(_ page: Page, _ animated: Bool) {} }",
    ])
    func reported(declaration: String) async throws {
        let codebase = Codebase(root: .sources(["Renderer.swift": "import Foundation\n\(declaration)"]))
        let sut = Bylaw.labelledFlags.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [2])
    }

    @Test("Anything else is left alone", arguments: [
        "public func render(_ page: Page, animated: Bool) {}",
        "public func render(_ page: Page, animated isAnimated: Bool) {}",
        "public func setEnabled(_ isEnabled: Bool) {}",
        "public func setEnabled(_ isEnabled: Bool, at date: Date) {}",
        "public func exclusiveOr(_ a: Bool, _ b: Bool) -> Bool { a != b }",
        "public func render(_ page: Page, _ scale: Double) {}",
        "public func render(_ page: Page, _ isIncluded: (Line) -> Bool) {}",
        "public func render() {}",
        "func render(_ page: Page, _ animated: Bool) {}",
        "package func render(_ page: Page, _ animated: Bool) {}",
        "protocol Renderer { func render(_ page: Page, _ animated: Bool) }",
        "public protocol Renderer { func render(_ page: Page, animated: Bool) }",
        "public struct Renderer { init(_ size: Size, _ isOpaque: Bool) {} }",
        "public struct Renderer { public init(_ size: Size, isOpaque: Bool) {} }",
        "public struct Renderer { public init(_ isOpaque: Bool) {} }",
        "public class Printer: Renderer { public override func render(_ page: Page, _ animated: Bool) {} }",
    ])
    func leftAlone(declaration: String) async throws {
        let codebase = Codebase(root: .sources(["Renderer.swift": declaration]))
        let sut = Bylaw.labelledFlags.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Of any functions, the public ones with an unlabelled flag after another argument are reported")
    func anyFunctions() async {
        let access = Gen.element(of: ["", "package ", "public "]).map { $0! }
        let parameter = Gen.element(of: ["_ a: Bool", "a: Bool", "_ a: Int", "a: Int"]).map { $0! }
        await propertyCheck(count: 200, input: zip(access, parameter.array(of: 0 ... 4)).array(of: 0 ... 8)) { functions in
            // One function to a line.
            let source = functions.enumerated().map { index, function in
                let (access, parameters) = function
                return "\(access)func f\(index)(\(parameters.joined(separator: ", "))) {}"
            }.joined(separator: "\n")
            let expected = functions.enumerated().filter { _, function in
                let (access, parameters) = function
                let startsWithABoolean = parameters.first.map { $0.hasSuffix("Bool") } ?? false
                return access == "public " && !startsWithABoolean && parameters.contains("_ a: Bool")
            }.map { $0.offset + 1 }
            let codebase = Codebase(root: .sources(["Functions.swift": source]))
            let sut = Bylaw.labelledFlags.rule(for: codebase)

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
