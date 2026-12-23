import LoomCompiler
@testable import LoomCore
import XCTest

final class ListMembershipBindingTests: XCTestCase {
    func testOnlyRowsWhoseMembershipChangesReevaluate() throws {
        let document = try LoomCompiler.compile("""
        state rows = [["id": 1], ["id": 2], ["id": 3], ["id": 4]]
        state picked = []
        List {
            for row in rows key row.id {
                let selected = contains(picked, row.id)
                Text(selected ? "selected" : "clear")
            }
        }
        """, trust: .app)
        let runtime = LoomRuntime(document: document, trust: .app)
        let list = try XCTUnwrap(runtime.lazyForEaches.first)
        for row in 0..<4 { runtime.realize(list, row: row) }

        func labels() -> [String] {
            var values: [String] = []
            list.forEachDescendant { element in
                if element.kind == .text { values.append(element.style.text) }
            }
            return values
        }

        XCTAssertEqual(labels(), ["clear", "clear", "clear", "clear"])
        var before = runtime.stats.rowUpdates
        runtime.set("picked", .list([.int(2)]))
        _ = runtime.flush()
        XCTAssertEqual(runtime.stats.rowUpdates - before, 1)
        XCTAssertEqual(labels(), ["clear", "selected", "clear", "clear"])

        before = runtime.stats.rowUpdates
        runtime.set("picked", .list([.int(2), .int(2)]))
        _ = runtime.flush()
        XCTAssertEqual(runtime.stats.rowUpdates - before, 0)
        XCTAssertEqual(labels(), ["clear", "selected", "clear", "clear"])

        before = runtime.stats.rowUpdates
        runtime.set("picked", .list([.int(4)]))
        _ = runtime.flush()
        XCTAssertEqual(runtime.stats.rowUpdates - before, 2)
        XCTAssertEqual(labels(), ["clear", "clear", "clear", "selected"])

        runtime.set("picked", .list([.double(3)]))
        _ = runtime.flush()
        XCTAssertEqual(labels(), ["clear", "clear", "selected", "clear"])
    }
}
