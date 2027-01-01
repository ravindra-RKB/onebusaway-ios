//
//  ScreenshotBookmarkSeedTests.swift
//  OBAKitTests
//
//  Copyright © Open Transit Software Foundation
//  This source code is licensed under the Apache 2.0 license found in the
//  LICENSE file in the root directory of this source tree.
//

#if DEBUG
import Foundation
import Testing
@testable import OBAKitCore

@Suite(.serialized)
final class ScreenshotBookmarkSeedTests: OBATestCase {

    private var dataLoader: MockDataLoader!

    override init() async throws {
        try await super.init()
        dataLoader = try #require(restService.dataLoader as? MockDataLoader)
    }

    @Test func `decodes valid seed array and rejects malformed JSON`() throws {
        let json = #"[{"group":"Commute","name":"Downtown","stopID":"1_75414","routeID":"1_100269"}]"#
        let seeds = try JSONDecoder().decode([ScreenshotBookmarkSeed].self, from: Data(json.utf8))

        #expect(seeds.count == 1)
        #expect(seeds[0].group == "Commute")
        #expect(seeds[0].name == "Downtown")
        #expect(seeds[0].stopID == "1_75414")
        #expect(seeds[0].routeID == "1_100269")

        #expect(throws: DecodingError.self) {
            _ = try JSONDecoder().decode([ScreenshotBookmarkSeed].self, from: Data("not-json".utf8))
        }
    }

    @Test func `fromEnvironment returns nil when env var is absent`() {
        #expect(ScreenshotBookmarkSeed.fromEnvironment() == nil)
    }

    @Test func `makeBookmarks preserves matching seed order and omits missing routes`() async throws {
        let stopArrivals = try Fixtures.loadRESTAPIPayload(
            type: StopArrivals.self,
            fileName: "arrivals-and-departures-for-stop-1_75414.json"
        )
        let matchingRouteID = try #require(stopArrivals.arrivalsAndDepartures.first?.routeID)
        let arrivalsData = Fixtures.loadData(file: "arrivals-and-departures-for-stop-1_75414.json")

        dataLoader.mock(data: arrivalsData) { request in
            request.url?.path.contains("/api/where/arrivals-and-departures-for-stop/1_75414.json") == true
        }

        let seeds = try JSONDecoder().decode(
            [ScreenshotBookmarkSeed].self,
            from: Data(
                """
                [
                  {"group":"Work","name":"Missing","stopID":"1_75414","routeID":"1_NON_EXISTENT"},
                  {"group":"Work","name":"Match","stopID":"1_75414","routeID":"\(matchingRouteID)"}
                ]
                """.utf8
            )
        )

        let created = await ScreenshotBookmarkSeed.makeBookmarks(
            seeds,
            apiService: restService,
            regionIdentifier: 1
        )

        #expect(created.count == 1)
        #expect(created[0].seed.name == "Match")
        #expect(created[0].bookmark.name == "Match")
        #expect(created[0].bookmark.stopID == "1_75414")
        #expect(created[0].bookmark.regionIdentifier == 1)
    }
}
#endif
