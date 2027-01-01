//
//  StopAlarmsCoordinatorTests.swift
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
private final class StubStopAlarmsEnvironment: StopViewModelEnvironment {
    let apiService: RESTAPIService? = nil
    let obacoService: ObacoAPIService? = nil
    let pushService: PushService? = nil
    let savedArrivals: SavedArrivalsStore? = nil

    let userDefaults: UserDefaults
    lazy var surveyService = SurveyService(apiService: nil, userDataStore: UserDefaultsStore(userDefaults: userDefaults))

    var userAlarms: [Alarm] = []
    private(set) var deleteExpiredCallCount = 0
    func addAlarm(_ alarm: Alarm) { userAlarms.append(alarm) }
    func deleteAlarm(_ alarm: Alarm) { userAlarms.removeAll { $0.url == alarm.url } }
    func deleteExpiredAlarms() { deleteExpiredCallCount += 1 }
    func recordRecentStop(_ stop: Stop, region: Region) {}
    var defaultAlarmLeadTimeMinutes: Int = 5
    var walkingSpeedMetersPerSecond: CLLocationSpeed = 1.4
    var bikeSpeedMetersPerSecond: CLLocationSpeed = 4.2
    var effectiveTravelVelocityMetersPerSecond: CLLocationSpeed = 1.4
    var bikeModeEnabled: Bool = false

    func stopPreferences(stopID: StopID, region: Region) -> StopPreferences { StopPreferences() }
    func setStopPreferences(_ prefs: StopPreferences, stop: Stop, region: Region) {}
    func hasStopPreferences(stopID: StopID, region: Region) -> Bool { false }

    var effectiveArrivalDepartureFilter: ArrivalDepartureFilter = .all
    func setArrivalDepartureFilter(_ filter: ArrivalDepartureFilter) { effectiveArrivalDepartureFilter = filter }

    var currentUserLocation: CLLocation?
    var shouldRequestDonations: Bool = false
    var obacoFeatureStatus: Application.FeatureStatus = .running
    var pushFeatureStatus: Application.FeatureStatus = .running
    func activeProximityAlert(for stopID: StopID) -> ProximityAlert? { nil }

    lazy var reviewPromptPolicy = ReviewPromptPolicy(userDefaults: userDefaults)
    func noteStopLoadFailed() {}
    lazy var promptCoordinator = PromptCoordinator(userDefaults: userDefaults)

    var analytics: Analytics? { nil }
    var formatters = Formatters(locale: .autoupdatingCurrent, calendar: .autoupdatingCurrent, themeColors: .shared)
    var currentRegion: Region? = Fixtures.pugetSoundRegion
    var currentRegionName: String? { currentRegion?.name }
    var isCellularDataRestricted: Bool = false
    let notificationCenter: NotificationCenter

    init(userDefaults: UserDefaults, notificationCenter: NotificationCenter = NotificationCenter()) {
        self.userDefaults = userDefaults
        self.notificationCenter = notificationCenter
    }
}

@MainActor
@Suite(.serialized)
struct StopAlarmsCoordinatorTests {

    private func makeDefaults() -> (UserDefaults, String) {
        let suite = "StopAlarmsCoordinatorTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        return (defaults, suite)
    }

    @Test func `canCreateAlarm requires running services and more than one minute until departure`() throws {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let env = StubStopAlarmsEnvironment(userDefaults: defaults)
        let coordinator = StopAlarmsCoordinator(environment: env, stopID: "stop_1", departuresProvider: { [] })

        let soon = Int(Date.timeIntervalSinceReferenceDate) + 30
        let later = Int(Date.timeIntervalSinceReferenceDate) + 600
        let soonDep = try Fixtures.arrivalDeparture(scheduledArrival: soon, scheduledDeparture: soon, stopSequence: 0)
        let laterDep = try Fixtures.arrivalDeparture(scheduledArrival: later, scheduledDeparture: later, stopSequence: 0)

        #expect(!coordinator.canCreateAlarm(for: soonDep))
        #expect(coordinator.canCreateAlarm(for: laterDep))

        env.obacoFeatureStatus = .off
        #expect(!coordinator.canCreateAlarm(for: laterDep))

        env.obacoFeatureStatus = .running
        env.pushFeatureStatus = .off
        #expect(!coordinator.canCreateAlarm(for: laterDep))
    }

    @Test func `alarmLeadTimeMinutes falls back to default and clamps to minimum`() throws {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let env = StubStopAlarmsEnvironment(userDefaults: defaults)
        let coordinator = StopAlarmsCoordinator(environment: env, stopID: "stop_1", departuresProvider: { [] })

        let missingDates = try Fixtures.loadAlarm(id: "missing")
        #expect(coordinator.alarmLeadTimeMinutes(missingDates) == AlarmLeadTime.defaultMinutes)

        let withOffset = try Fixtures.loadAlarm(id: "offset")
        let tripDate = Date(timeIntervalSince1970: 1_700_000_600)
        withOffset.set(tripDate: tripDate, alarmOffset: 5)
        #expect(coordinator.alarmLeadTimeMinutes(withOffset) == 5)
    }

    @Test func `registerAlarm stores alarm and cancelAlarm returns false when none exists`() async throws {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let env = StubStopAlarmsEnvironment(userDefaults: defaults)
        let coordinator = StopAlarmsCoordinator(environment: env, stopID: "stop_1", departuresProvider: { [] })

        let dep = try Fixtures.arrivalDeparture(tripID: "trip_a")
        #expect(await coordinator.cancelAlarm(for: dep) == false)

        let alarm = try Fixtures.loadAlarm(id: "registered")
        coordinator.registerAlarm(alarm, for: dep)
        #expect(coordinator.alarm(for: dep)?.url == alarm.url)
        #expect(env.userAlarms.count == 1)
    }

    @Test func `rebuildAlarmIndex clears alarms when region, departures, or userAlarms are missing`() throws {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let env = StubStopAlarmsEnvironment(userDefaults: defaults)
        var departures: [ArrivalDeparture]? = []
        let coordinator = StopAlarmsCoordinator(environment: env, stopID: "stop_1", departuresProvider: { departures })

        let dep = try Fixtures.arrivalDeparture(tripID: "trip_b")
        coordinator.registerAlarm(try Fixtures.loadAlarm(id: "b"), for: dep)

        env.userAlarms = []
        coordinator.rebuildAlarmIndex()
        #expect(coordinator.alarmsByDepartureID.isEmpty)

        env.userAlarms = [try Fixtures.loadAlarm(id: "b")]
        departures = nil
        coordinator.rebuildAlarmIndex()
        #expect(coordinator.alarmsByDepartureID.isEmpty)

        departures = []
        env.currentRegion = nil
        coordinator.rebuildAlarmIndex()
        #expect(coordinator.alarmsByDepartureID.isEmpty)
    }
}
