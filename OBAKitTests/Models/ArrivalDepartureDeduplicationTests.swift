//
//  ArrivalDepartureDeduplicationTests.swift
//  OBAKitTests
//
//  Copyright © Open Transit Software Foundation
//  This source code is licensed under the Apache 2.0 license found in the
//  LICENSE file in the root directory of this source tree.
//

import Foundation
import Testing
@testable import OBAKitCore

@Suite(.serialized)
struct ArrivalDepartureDeduplicationTests {

    @Test func `filteringDuplicateVehicleReports keeps latest report in first-seen position`() throws {
        let older = try Fixtures.arrivalDeparture(
            predicted: true,
            scheduledArrival: 1_700_000_100,
            stopSequence: 5,
            tripID: "t1",
            vehicleID: "v1"
        )
        let other = try Fixtures.arrivalDeparture(
            predicted: true,
            scheduledArrival: 1_700_000_200,
            stopSequence: 5,
            tripID: "t2",
            vehicleID: "v2"
        )
        let newer = try Fixtures.arrivalDeparture(
            predicted: true,
            scheduledArrival: 1_700_000_300,
            stopSequence: 5,
            tripID: "t1",
            vehicleID: "v1"
        )

        let filtered = [older, other, newer].filteringDuplicateVehicleReports()
        #expect(filtered.count == 2)
        #expect(filtered[0].tripID == "t1")
        #expect(filtered[0].lastUpdated == newer.lastUpdated)
        #expect(filtered[1].tripID == "t2")
    }

    @Test func `filteringTerminalDuplicates prefers real-time over scheduled-only`() throws {
        let scheduledDeparture = try Fixtures.arrivalDeparture(
            predicted: false,
            stopSequence: 0,
            stopID: "s1",
            routeID: "r1",
            tripID: "t1",
            serviceDate: 1_700_000_000
        )
        let liveArrival = try Fixtures.arrivalDeparture(
            predicted: true,
            stopSequence: 12,
            stopID: "s1",
            routeID: "r1",
            tripID: "t1",
            serviceDate: 1_700_000_000
        )

        let filtered = [scheduledDeparture, liveArrival].filteringTerminalDuplicates()
        #expect(filtered.count == 1)
        #expect(filtered[0].predicted == true)
        #expect(filtered[0].stopSequence == 12)
    }

    @Test func `filteringTerminalDuplicates prefers departure over arrival when prediction ties`() throws {
        let arrival = try Fixtures.arrivalDeparture(
            predicted: true,
            stopSequence: 12,
            stopID: "s1",
            routeID: "r1",
            tripID: "t1",
            serviceDate: 1_700_000_000
        )
        let departure = try Fixtures.arrivalDeparture(
            predicted: true,
            stopSequence: 0,
            stopID: "s1",
            routeID: "r1",
            tripID: "t1",
            serviceDate: 1_700_000_000
        )

        let filtered = [arrival, departure].filteringTerminalDuplicates()
        #expect(filtered.count == 1)
        #expect(filtered[0].arrivalDepartureStatus == .departing)
    }

    @Test func `filteringTerminalDuplicates keeps distinct loop passes and distinct serviceDates separate`() throws {
        let passOne = try Fixtures.arrivalDeparture(
            predicted: true,
            stopSequence: 3,
            stopID: "s1",
            routeID: "r1",
            tripID: "t1",
            serviceDate: 1_700_000_000
        )
        let passTwo = try Fixtures.arrivalDeparture(
            predicted: true,
            stopSequence: 18,
            stopID: "s1",
            routeID: "r1",
            tripID: "t1",
            serviceDate: 1_700_000_000
        )
        let terminal = try Fixtures.arrivalDeparture(
            predicted: true,
            stopSequence: 0,
            stopID: "s1",
            routeID: "r1",
            tripID: "t1",
            serviceDate: 1_700_000_000
        )
        let nextDay = try Fixtures.arrivalDeparture(
            predicted: true,
            stopSequence: 0,
            stopID: "s1",
            routeID: "r1",
            tripID: "t1",
            serviceDate: 1_700_086_400
        )

        let filtered = [passOne, passTwo, terminal, nextDay].filteringTerminalDuplicates()
        #expect(filtered.count == 3)
    }
}
