@testable import Runner
import XCTest

final class RunnerTests: XCTestCase {
  func testUserSelectionUpdatesIndexAndNotifies() {
    let model = NativeTabsModel()
    var selections: [Int] = []
    model.onSelect = { selections.append($0) }

    model.userSelect(2)

    XCTAssertEqual(model.selectedIndex, 2)
    XCTAssertEqual(selections, [2])
  }

  func testRepeatedSelectionDoesNotNotify() {
    let model = NativeTabsModel()
    var selections: [Int] = []
    model.onSelect = { selections.append($0) }

    model.userSelect(0)

    XCTAssertEqual(model.selectedIndex, 0)
    XCTAssertTrue(selections.isEmpty)
  }

  func testSyncDoesNotEmitSelection() {
    let model = NativeTabsModel()
    var selections: [Int] = []
    model.onSelect = { selections.append($0) }

    model.sync(visible: false, index: 1, dark: true)

    XCTAssertEqual(model.selectedIndex, 1)
    XCTAssertFalse(model.visible)
    XCTAssertTrue(model.dark)
    XCTAssertTrue(selections.isEmpty)
  }
}
