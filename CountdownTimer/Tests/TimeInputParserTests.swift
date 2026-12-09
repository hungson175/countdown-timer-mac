import XCTest
@testable import CountdownTimer

final class TimeInputParserTests: XCTestCase {
    private let parser = GoogleStyleParser()

    func testMinuteOnlyInputsCanExceedAnHour() {
        XCTAssertEqual(parser.parse("6000"), 3_600)
        XCTAssertEqual(parser.parse("9000"), 5_400)
        XCTAssertEqual(parser.parse("90:00"), 5_400)
        XCTAssertEqual(parser.parse("99:59"), 5_999)
    }

    func testExistingValidInputs() {
        XCTAssertEqual(parser.parse("30"), 30)
        XCTAssertEqual(parser.parse("130"), 90)
        XCTAssertEqual(parser.parse("59:59"), 3_599)
        XCTAssertEqual(parser.parse("1:00:00"), 3_600)
        XCTAssertEqual(parser.parse("23:59:59"), 86_399)
        XCTAssertEqual(parser.parse("00"), 0)
    }

    func testInvalidComponentsAndUnparseableInput() {
        for input in ["", "letters", "60", "90:60", "1:60:00", "24:00:00", "１２３"] {
            XCTAssertNil(parser.parse(input), "Expected \(input) to be invalid")
        }
    }
}
