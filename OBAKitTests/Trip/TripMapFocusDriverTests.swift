//
//  TripMapFocusDriverTests.swift
//  OBAKitTests
//
//  Copyright © Open Transit Software Foundation
//  This source code is licensed under the Apache 2.0 license found in the
//  LICENSE file in the root directory of this source tree.
//

import Foundation
import Testing
@testable import OBAKit
@testable import OBAKitCore

@MainActor
@Suite(.serialized)
struct TripMapFocusDriverTests {

    @Test func `initial state is not estimated and applyVehicleEstimate nil stays false`() {
        let driver = TripMapFocusDriver(isEstimationEnabled: { true })

        #expect(!driver.isVehiclePositionEstimated)

        driver.applyVehicleEstimate(nil)
        #expect(!driver.isVehiclePositionEstimated)
    }

    @Test func `resume and pause are safe before binding`() {
        let driver = TripMapFocusDriver(isEstimationEnabled: { false })

        driver.resume()
        driver.pause()
        driver.pause()

        #expect(!driver.isVehiclePositionEstimated)
    }
}
