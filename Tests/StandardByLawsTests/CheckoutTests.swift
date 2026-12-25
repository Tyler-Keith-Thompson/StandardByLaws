// Lists what each bylaw reports in another project: `just try-bylaws <checkout>`. It only reads the
// checkout, and skips itself when BYLAWS_CHECKOUT isn't set.

import Foundation
import StandardByLaws
import StandardByLawsTestSupport
import Testing

// One at a time, so that one bylaw's list doesn't land inside another's.
@Suite("Another project's checkout", .serialized)
struct CheckoutTests {
    static let checkout = ProcessInfo.processInfo.environment["BYLAWS_CHECKOUT"].flatMap { $0.isEmpty ? nil : $0 }

    // A report isn't a failure here: reading it is how a false one is found. A file that doesn't parse is.
    @Test("The bylaw can be checked, and its reports are listed", .enabled(if: checkout != nil), arguments: [Bylaw].all)
    func tryBylaws(bylaw: Bylaw) async throws {
        let checkout = try #require(Self.checkout)
        let directory = [Bylaw].tests.contains { $0.id == bylaw.id } ? "Tests" : "Sources"
        // The Swift mode is given so that a checkout doesn't need a Package.swift to read it from.
        let codebase = Codebase(root: .directory(checkout), including: [Glob(stringLiteral: "\(directory)/**")], swiftLanguageMode: .v6)
        // Every bylaw passes on no files at all.
        try #require(try await !codebase.files.isEmpty, "\(checkout) has no Swift files in \(directory)")

        let reports = try await bylaw.rule(for: codebase).violations().offenders.map { offender in
            "  \(offender.location.filePath.replacing(checkout + "/", with: "")):\(offender.location.line)\n"
        }

        print("\(bylaw.id): \(reports.count) in \(directory)\n\(reports.joined())", terminator: "")
    }
}
