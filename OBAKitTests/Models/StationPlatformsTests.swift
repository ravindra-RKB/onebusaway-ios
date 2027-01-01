//
//  StationPlatformsTests.swift
//  OBAKitTests
//
//  Copyright © Open Transit Software Foundation
//  This source code is licensed under the Apache 2.0 license found in the
//  LICENSE file in the root directory of this source tree.
//

import CoreLocation
import Foundation
import MapKit
import Testing
@testable import OBAKitCore

@Suite(.serialized)
final class StationPlatformsTests: OBATestCase {

    private func makeStop(
        id: String,
        name: String,
        direction: String = "N",
        locationType: Int = 0,
        parentStationID: String? = "station_1",
        lat: Double = 47.61,
        lon: Double = -122.34
    ) throws -> Stop {
        var dict: [String: Any] = [
            "id": id,
            "name": name,
            "code": id,
            "direction": direction,
            "lat": lat,
            "lon": lon,
            "locationType": locationType,
            "routeIds": [],
        ]
        if let parentStationID {
            dict["parentStationId"] = parentStationID
        }
        return try Fixtures.dictionaryToModel(type: Stop.self, dictionary: dict)
    }

    @Test func `matching returns empty when stop has no parentStationID`() throws {
        let stop = try makeStop(id: "s1", name: "Bay 1", parentStationID: nil)
        let other = try makeStop(id: "s2", name: "Bay 2", parentStationID: "station_1")

        #expect(StationPlatforms.matching([stop, other], around: stop).isEmpty)
    }

    @Test func `matching excludes self, other stations, non-stop entrances, and duplicates`() throws {
        let anchor = try makeStop(id: "s1", name: "Bay 1", direction: "N", parentStationID: "station_1")
        let otherStop = try makeStop(id: "s2", name: "Bay 2", direction: "S", parentStationID: "station_1")
        let duplicate = try makeStop(id: "s2", name: "Bay 2", direction: "S", parentStationID: "station_1")
        let entrance = try makeStop(id: "s3", name: "Entrance", locationType: 2, parentStationID: "station_1")
        let differentStation = try makeStop(id: "s4", name: "Other", parentStationID: "station_2")
        let orphan = try makeStop(id: "s5", name: "Street Stop", parentStationID: nil)

        let matched = StationPlatforms.matching(
            [anchor, otherStop, duplicate, entrance, differentStation, orphan],
            around: anchor
        )

        #expect(matched.map(\.id) == ["s2"])
    }

    @Test func `matching sorts by localized name, direction, then ID`() throws {
        let anchor = try makeStop(id: "anchor", name: "Anchor", parentStationID: "station_1")
        let bay10 = try makeStop(id: "b10", name: "Bay 10", direction: "N", parentStationID: "station_1")
        let bay2S = try makeStop(id: "b2_s", name: "Bay 2", direction: "S", parentStationID: "station_1")
        let bay2Na = try makeStop(id: "b2_na", name: "Bay 2", direction: "N", parentStationID: "station_1")
        let bay2Nb = try makeStop(id: "b2_nb", name: "Bay 2", direction: "N", parentStationID: "station_1")

        let matched = StationPlatforms.matching([bay10, bay2S, bay2Nb, bay2Na], around: anchor)
        #expect(matched.map(\.id) == ["b2_na", "b2_nb", "b2_s", "b10"])
    }

    @Test func `searchRegion centers on stop coordinate with double searchRadius span`() throws {
        let stop = try makeStop(id: "s1", name: "Bay 1", lat: 47.61, lon: -122.34)
        let region = StationPlatforms.searchRegion(around: stop)
        let expected = MKCoordinateRegion(
            center: stop.location.coordinate,
            latitudinalMeters: StationPlatforms.searchRadius * 2,
            longitudinalMeters: StationPlatforms.searchRadius * 2
        )

        #expect(region.center.latitude == expected.center.latitude)
        #expect(region.center.longitude == expected.center.longitude)
        #expect(abs(region.span.latitudeDelta - expected.span.latitudeDelta) < 1e-6)
        #expect(abs(region.span.longitudeDelta - expected.span.longitudeDelta) < 1e-6)
    }

    @Test func `load returns empty without calling API when parentStationID is nil`() async throws {
        let stop = try makeStop(id: "s1", name: "Street Stop", parentStationID: nil)
        let result = try await StationPlatforms.load(around: stop, using: restService)
        #expect(result.isEmpty)
    }
}
