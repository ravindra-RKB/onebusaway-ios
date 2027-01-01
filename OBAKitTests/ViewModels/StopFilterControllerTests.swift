//
//  StopFilterControllerTests.swift
//  OBAKitTests
//
//  Copyright © Open Transit Software Foundation
//  This source code is licensed under the Apache 2.0 license found in the
//  LICENSE file in the root directory of this source tree.
//

import CoreLocation
import Foundation
import Testing
@testable import OBAKit
@testable import OBAKitCore

@MainActor
private final class StubStopFilterEnvironment: StopViewModelEnvironment {
    let apiService: RESTAPIService? = nil
    let obacoService: ObacoAPIService? = nil
    let pushService: PushService? = nil
    let savedArrivals: SavedArrivalsStore? = nil

    let userDefaults: UserDefaults
    lazy var surveyService = SurveyService(apiService: nil, userDataStore: UserDefaultsStore(userDefaults: userDefaults))

    var userAlarms: [Alarm] = []
    func addAlarm(_ alarm: Alarm) {}
    func deleteAlarm(_ alarm: Alarm) {}
    func deleteExpiredAlarms() {}
    func recordRecentStop(_ stop: Stop, region: Region) {}
    var defaultAlarmLeadTimeMinutes: Int = 5
    var walkingSpeedMetersPerSecond: CLLocationSpeed = 1.4
    var bikeSpeedMetersPerSecond: CLLocationSpeed = 4.2
    var effectiveTravelVelocityMetersPerSecond: CLLocationSpeed {
        bikeModeEnabled ? bikeSpeedMetersPerSecond : walkingSpeedMetersPerSecond
    }
    var bikeModeEnabled: Bool = false

    var storedPreferences: [StopID: StopPreferences] = [:]
    private(set) var setPreferencesCallCount = 0
    func stopPreferences(stopID: StopID, region: Region) -> StopPreferences {
        storedPreferences[stopID] ?? StopPreferences()
    }
    func setStopPreferences(_ prefs: StopPreferences, stop: Stop, region: Region) {
        setPreferencesCallCount += 1
        storedPreferences[stop.id] = prefs
    }
    func hasStopPreferences(stopID: StopID, region: Region) -> Bool {
        storedPreferences[stopID] != nil
    }

    var effectiveArrivalDepartureFilter: ArrivalDepartureFilter = .all
    private(set) var setFilterCallCount = 0
    func setArrivalDepartureFilter(_ filter: ArrivalDepartureFilter) {
        setFilterCallCount += 1
        effectiveArrivalDepartureFilter = filter
    }

    var currentUserLocation: CLLocation?
    var shouldRequestDonations: Bool = false
    var obacoFeatureStatus: Application.FeatureStatus = .off
    var pushFeatureStatus: Application.FeatureStatus = .off
    func activeProximityAlert(for stopID: StopID) -> ProximityAlert? { nil }

    lazy var reviewPromptPolicy = ReviewPromptPolicy(userDefaults: userDefaults)
    func noteStopLoadFailed() {}
    lazy var promptCoordinator = PromptCoordinator(userDefaults: userDefaults)

    var analytics: Analytics? { nil }
    var formatters = Formatters(locale: .autoupdatingCurrent, calendar: .autoupdatingCurrent, themeColors: .shared)
    var currentRegion: Region?
    var currentRegionName: String? { currentRegion?.name }
    var isCellularDataRestricted: Bool = false
    let notificationCenter: NotificationCenter

    init(userDefaults: UserDefaults, notificationCenter: NotificationCenter = NotificationCenter(), region: Region?) {
        self.userDefaults = userDefaults
        self.notificationCenter = notificationCenter
        self.currentRegion = region
    }
}

@MainActor
@Suite(.serialized)
struct StopFilterControllerTests {

    private func makeDefaults() -> (UserDefaults, String) {
        let suite = "StopFilterControllerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        return (defaults, suite)
    }

    @Test func `hasCustomizedPreferences returns false without region and reflects stored state with region`() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let env = StubStopFilterEnvironment(userDefaults: defaults, region: nil)
        let controller = StopFilterController(environment: env, stopID: "stop_1")
        #expect(!controller.hasCustomizedPreferences)

        env.currentRegion = Fixtures.pugetSoundRegion
        #expect(!controller.hasCustomizedPreferences)

        env.storedPreferences["stop_1"] = StopPreferences()
        #expect(controller.hasCustomizedPreferences)
    }

    @Test func `updateArrivalDepartureFilter persists only when changed`() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let env = StubStopFilterEnvironment(userDefaults: defaults, region: Fixtures.pugetSoundRegion)
        let controller = StopFilterController(environment: env, stopID: "stop_1")

        controller.updateArrivalDepartureFilter(.all)
        #expect(env.setFilterCallCount == 0)

        controller.updateArrivalDepartureFilter(.departuresOnly)
        #expect(env.setFilterCallCount == 1)
        #expect(controller.arrivalDepartureFilter == .departuresOnly)
    }

    @Test func `seedSortType updates local sort without persisting`() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let env = StubStopFilterEnvironment(userDefaults: defaults, region: Fixtures.pugetSoundRegion)
        let controller = StopFilterController(environment: env, stopID: "stop_1")

        controller.seedSortType(.route)
        #expect(controller.stopPreferences.sortType == .route)
        #expect(env.setPreferencesCallCount == 0)
    }

    @Test func `isRouteVisible respects isListFiltered and hiddenRoutes`() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let env = StubStopFilterEnvironment(userDefaults: defaults, region: Fixtures.pugetSoundRegion)
        let controller = StopFilterController(environment: env, stopID: "stop_1")

        var prefs = StopPreferences()
        prefs.hiddenRoutes = ["r1"]
        controller.updateStopPreferences(prefs, stop: nil)

        #expect(!controller.isRouteVisible("r1"))
        #expect(controller.isRouteVisible("r2"))

        controller.isListFiltered = false
        #expect(controller.isRouteVisible("r1"))
    }
}
