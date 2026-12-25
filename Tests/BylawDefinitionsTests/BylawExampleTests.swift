// Which lines of an example are marked `// ← reported`.

import BylawDefinitions
import PropertyBased
import StandardByLawsTestSupport
import Testing

@Suite("Bylaw.Example", .timeLimit(.minutes(1)))
struct BylawExampleTests {
    @Test("The marked lines are those that end with the marker, numbered from 1", arguments: [
        ("", []),
        ("class Point {}", []),
        ("// ← reported", [1]),
        ("class Point {} // ← reported", [1]),
        ("class A {}\nclass B {} // ← reported\nclass C {}", [2]),
        ("class A {} // ← reported\nclass B {} // ← reported", [1, 2]),
        ("class A {} // ← reported\n\nclass B {} // ← reported\n", [1, 3]),
        ("\n\n// ← reported", [3]),
        ("class A {} // ← reported twice", []),
        ("class A {} // ← reported ", []),
        ("class A {} // reported", []),
        ("// ← reported\nclass A {}", [1]),
    ] as [(String, [Int])])
    func markedLines(code: String, expected: [Int]) {
        let sut = Bylaw.Example(verdict: .fails, title: "A class", code: code)

        #expect(sut.markedLines == expected)
    }

    @Test("Of any lines, those a character-by-character scan finds marked are marked", .tags(.randomized))
    func agreesWithScan() async {
        let line = Gen.element(of: [
            "", "class A {}", "// ← reported", "let a = 1 // ← reported", "// ← reported }", "// ←", "reported",
        ]).map { $0! }
        await propertyCheck(count: 200, input: line.array(of: 0 ... 12)) { lines in
            let code = lines.joined(separator: "\n")
            let marker = Array("// ← reported")
            var expected: [Int] = []
            var number = 1
            var current: [Character] = []
            for character in Array(code) + ["\n"] {
                guard character == "\n" else {
                    current.append(character)
                    continue
                }
                if Array(current.suffix(marker.count)) == marker { expected.append(number) }
                number += 1
                current = []
            }
            let sut = Bylaw.Example(verdict: .fails, title: "Some lines", code: code)

            let actual = sut.markedLines

            #expect(actual == expected)
        }
    }
}
