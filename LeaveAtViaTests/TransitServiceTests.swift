import XCTest
@testable import LeaveAtViaKit

final class TransitServiceTests: XCTestCase {

    // MARK: - Rail-over-bus sorting

    func testRailDeparturesSortedBeforeBus() async {
        let service = TransitService.shared

        let now = Date.now
        let railDep = Departure(
            id: "rail-1", stopID: "S1", routeID: "A", routeShortName: "A",
            headsign: "Far Rockaway", scheduledTime: now.addingTimeInterval(600),
            routeType: 1
        )
        let busDep = Departure(
            id: "bus-1", stopID: "S2", routeID: "M15", routeShortName: "M15",
            headsign: "East Houston St", scheduledTime: now.addingTimeInterval(300), // earlier than rail
            routeType: 3
        )
        let railStop = TransitStop(id: "S1", name: "A Station", latitude: 40.75, longitude: -74.0, agencyID: "MTA", routeTypes: [1])
        let busStop  = TransitStop(id: "S2", name: "Bus Stop",  latitude: 40.75, longitude: -74.0, agencyID: "MTA", routeTypes: [3])

        let transit = TransitService.NearbyTransit(
            stops: [busStop, railStop],
            departuresByStop: ["S1": [railDep], "S2": [busDep]],
            alerts: [],
            fetchedAt: now
        )

        let top = await service.topDepartures(from: transit, limit: 5)
        XCTAssertEqual(top.first?.departure.routeShortName, "A", "Rail should appear first even if bus departs sooner")
    }

    func testSubwaySortsBeforeMetroRail() async {
        let service = TransitService.shared
        let now = Date.now

        let subwayDep = Departure(id: "sub-1", stopID: "S1", routeID: "1", routeShortName: "1",
                                   headsign: "Van Cortlandt", scheduledTime: now.addingTimeInterval(500), routeType: 1)
        let commuterDep = Departure(id: "cr-1", stopID: "S2", routeID: "LIRR", routeShortName: "LIRR",
                                     headsign: "Penn Station", scheduledTime: now.addingTimeInterval(200), routeType: 2)

        let subwayStop  = TransitStop(id: "S1", name: "Subway",  latitude: 40.75, longitude: -74.0, agencyID: "MTA", routeTypes: [1])
        let commuterStop = TransitStop(id: "S2", name: "LIRR",   latitude: 40.75, longitude: -74.0, agencyID: "MTA", routeTypes: [2])

        let transit = TransitService.NearbyTransit(
            stops: [commuterStop, subwayStop],
            departuresByStop: ["S1": [subwayDep], "S2": [commuterDep]],
            alerts: [],
            fetchedAt: now
        )

        let top = await service.topDepartures(from: transit, limit: 5)
        XCTAssertEqual(top.first?.departure.routeShortName, "1", "Subway (type 1) before commuter rail (type 2)")
    }

    // MARK: - Walk time calculation

    func testWalkTimeCalculation() {
        let calc = WalkTimeCalculator(walkingSpeedMPS: 1.4)
        let userLocation = CLLocation(latitude: 40.7549, longitude: -73.9840)
        let stop = TransitStop(id: "T1", name: "Stop", latitude: 40.7558, longitude: -73.9847,
                               agencyID: "MTA", routeTypes: [1])
        let seconds = calc.walkSeconds(from: userLocation, to: stop)
        // ~130m straight line * 1.2 / 1.4 ≈ 111s → about 2 minutes
        XCTAssertGreaterThan(seconds, 60)
        XCTAssertLessThan(seconds, 300)
    }
}

// CLLocation is not Sendable in all contexts; import CoreLocation for tests
import CoreLocation
