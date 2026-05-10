import XCTest
@testable import LeaveAtViaKit

final class RuleBasedParserTests: XCTestCase {
    let parser = RuleBasedParser()

    func testExtractsVenueFromAtSymbol() {
        let text = "Concert @ Madison Square Garden\nSaturday, June 14 at 8:00 PM"
        let result = parser.parse(ocrText: text)
        XCTAssertEqual(result.destination, "Madison Square Garden")
        XCTAssertNotNil(result.eventDate)
    }

    func testExtractsStreetAddress() {
        let text = "Dinner at 11 Madison Ave\nFriday, May 30 7:30 PM"
        let result = parser.parse(ocrText: text)
        XCTAssertTrue(result.destination?.contains("Madison") ?? false)
        XCTAssertNotNil(result.eventDate)
    }

    func testExtractsAtVenuePattern() {
        let text = "Join us at The Bowery Hotel\nJune 21, 2026 9 PM Doors"
        let result = parser.parse(ocrText: text)
        XCTAssertNotNil(result.destination)
        XCTAssertTrue(result.confidence > 0.2)
    }

    func testLowConfidenceForGibberish() {
        let text = "Lorem ipsum dolor sit amet consectetur adipiscing"
        let result = parser.parse(ocrText: text)
        XCTAssertLessThan(result.confidence, 0.5)
    }

    func testExtractsDateFromNSDataDetector() {
        let text = "Event on Saturday, July 12 at 7:00 PM at some venue"
        let result = parser.parse(ocrText: text)
        XCTAssertNotNil(result.eventDate, "NSDataDetector should find the date")
    }
}
