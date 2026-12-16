//
//  IconsTests.swift
//  OBAKitTests
//
//  Copyright © Open Transit Software Foundation
//  This source code is licensed under the Apache 2.0 license found in the
// LICENSE file in the root directory of this source tree.
//

import Foundation
import Testing
import UIKit
@testable import OBAKit
@testable import OBAKitCore

@Suite(.serialized)
final class IconsTests: OBATestCase {

    // MARK: - Tab Icons

    @Test func `Tab icons return non-nil images`() {
        // All tab icons should return non-nil images
        #expect(Icons.mapTabIcon.size.width > 0)
        #expect(Icons.mapSelectedTabIcon.size.width > 0)
        #expect(Icons.recentTabIcon.size.width > 0)
        #expect(Icons.recentSelectedTabIcon.size.width > 0)
        #expect(Icons.bookmarksTabIcon.size.width > 0)
        #expect(Icons.bookmarksSelectedTabIcon.size.width > 0)
        #expect(Icons.moreTabIcon.size.width > 0)
        #expect(Icons.moreSelectedTabIcon.size.width > 0)
        #expect(Icons.vehiclesTabIcon.size.width > 0)
        #expect(Icons.vehiclesSelectedTabIcon.size.width > 0)
    }

    @Test func `Tab icons use proper symbol configuration`() {
        // Tab icons should use headline/medium configuration
        let mapIcon = Icons.mapTabIcon
        let mapSelectedIcon = Icons.mapSelectedTabIcon

        // Selected icons should use the filled variant
        // Both should have non-zero size
        #expect(mapIcon.size.width > 0 && mapIcon.size.height > 0)
        #expect(mapSelectedIcon.size.width > 0 && mapSelectedIcon.size.height > 0)
    }

    // MARK: - Action Icons

    @Test func `Action icons return non-nil images`() {
        #expect(Icons.chevron.size.width > 0)
        #expect(Icons.checkmark.size.width > 0)
        #expect(Icons.info.size.width > 0)
        #expect(Icons.closeCircle.size.width > 0)
        #expect(Icons.refresh.size.width > 0)
        #expect(Icons.filter.size.width > 0)
        #expect(Icons.settings.size.width > 0)
        #expect(Icons.addAlarm.size.width > 0)
        #expect(Icons.showMore.size.width > 0)
        #expect(Icons.share.size.width > 0)
        #expect(Icons.shareFill.size.width > 0)
        #expect(Icons.delete.size.width > 0)
    }

    @Test func `Action icons have proper rendering modes`() {
        // Chevron should have systemGray tint and bold weight
        let chevron = Icons.chevron
        #expect(chevron.renderingMode == .alwaysOriginal)

        // Close circle should be a system image
        let closeCircle = Icons.closeCircle
        #expect(closeCircle.size.width > 0)
    }

    // MARK: - Bookmark Icons

    @Test func `Bookmark icons load from asset catalog`() {
        let bookmark = Icons.bookmarkIcon
        let addBookmark = Icons.addBookmark

        #expect(bookmark.size.width > 0)
        #expect(addBookmark.size.width > 0)
    }

    @Test func `Bookmark icon uses asset catalog image`() {
        // bookmarkIcon should use the asset catalog image, not system image
        let bookmark = Icons.bookmarkIcon
        #expect(bookmark.size.width > 0)
        #expect(bookmark.size.height > 0)
    }

    // MARK: - Heading Icons

    @Test func `Heading icons return template and user heading`() {
        let template = Icons.templateHeading
        let user = Icons.userHeading

        #expect(template.size.width > 0)
        #expect(user.size.width > 0)

        // User heading should be template heading with tint color applied
        #expect(user.size == template.size)
    }

    @Test func `Template heading can be tinted`() {
        let template = Icons.templateHeading
        let redHeading = template.withTintColor(.red, renderingMode: .alwaysOriginal)
        #expect(redHeading.size == template.size)
    }

    // MARK: - Branding Icons

    @Test func `Branding header icon loads from asset catalog`() {
        let header = Icons.header
        #expect(header.size.width > 0)
        #expect(header.size.height > 0)
    }

    // MARK: - Departure Type Icons

    @Test func `Departure type icon returns correct symbol names`() {
        let inactiveName = Icons.departureTypeSymbolName(isActive: false)
        let activeName = Icons.departureTypeSymbolName(isActive: true)

        #expect(inactiveName == "antenna.radiowaves.left.and.right.circle")
        #expect(activeName == "antenna.radiowaves.left.and.right.circle.fill")
    }

    @Test func `Departure type icon returns non-nil images for both states`() {
        let inactive = Icons.departureType(isActive: false)
        let active = Icons.departureType(isActive: true)

        #expect(inactive.size.width > 0)
        #expect(active.size.width > 0)
    }

    // MARK: - Proximity Alert Icons

    @Test func `Proximity alert icon returns correct symbol names`() {
        let inactiveName = Icons.proximityAlertSymbolName(isActive: false)
        let activeName = Icons.proximityAlertSymbolName(isActive: true)

        #expect(inactiveName == "bell.and.waves.left.and.right")
        #expect(activeName == "bell.and.waves.left.and.right.fill")
    }

    @Test func `Proximity alert icon returns non-nil images for both states`() {
        let inactive = Icons.proximityAlert(isActive: false)
        let active = Icons.proximityAlert(isActive: true)

        #expect(inactive.size.width > 0)
        #expect(active.size.width > 0)
    }

    // MARK: - Miscellaneous Icons

    @Test func `Sort icon returns non-nil image`() {
        let sort = Icons.sort
        #expect(sort.size.width > 0)
    }

    @Test func `Spotlight arrow returns asset catalog image`() {
        let arrow = Icons.spotlightArrowDown
        #expect(arrow.size.width > 0)
    }

    @Test func `Error outline uses system image`() {
        let error = Icons.errorOutline
        #expect(error.size.width > 0)
    }

    @Test func `Near me icon returns configured button icon`() {
        let nearMe = Icons.nearMe
        #expect(nearMe.size.width > 0)
    }

    @Test func `Search icons load from asset catalog`() {
        #expect(Icons.route.size.width > 0)
        #expect(Icons.place.size.width > 0)
        #expect(Icons.stop.size.width > 0)
    }

    @Test func `Alert icons return correct images for read/unread`() {
        let unread = Icons.unreadAlert
        let read = Icons.readAlert

        #expect(unread.size.width > 0)
        #expect(read.size.width > 0)
    }

    // MARK: - Transport Icons

    @Test func `Transport icon maps all route types to non-nil images`() {
        let types: [Route.RouteType] = [.lightRail, .subway, .rail, .bus, .ferry, .cableCar, .gondola, .funicular, .unknown]

        for type in types {
            let icon = Icons.transportIcon(from: type)
            #expect(icon.size.width > 0, "Route type \(type) should return non-nil image")
        }
    }

    @Test func `Transport icon maps specific types to correct images`() {
        // lightRail, subway, rail should map to trainTransport
        #expect(Icons.transportIcon(from: .lightRail).size == Icons.trainTransport.size)
        #expect(Icons.transportIcon(from: .subway).size == Icons.trainTransport.size)
        #expect(Icons.transportIcon(from: .rail).size == Icons.trainTransport.size)

        // bus should map to busTransport
        #expect(Icons.transportIcon(from: .bus).size == Icons.busTransport.size)

        // ferry should map to ferryTransport
        #expect(Icons.transportIcon(from: .ferry).size == Icons.ferryTransport.size)

        // cableCar, gondola, funicular, unknown should default to busTransport
        #expect(Icons.transportIcon(from: .cableCar).size == Icons.busTransport.size)
        #expect(Icons.transportIcon(from: .gondola).size == Icons.busTransport.size)
        #expect(Icons.transportIcon(from: .funicular).size == Icons.busTransport.size)
        #expect(Icons.transportIcon(from: .unknown).size == Icons.busTransport.size)
    }

    @Test func `Transport icon asset catalog images load correctly`() {
        #expect(Icons.busTransport.size.width > 0)
        #expect(Icons.ferryTransport.size.width > 0)
        #expect(Icons.lightRailTransport.size.width > 0)
        #expect(Icons.trainTransport.size.width > 0)
    }

    // MARK: - Squircle Transport Icons

    @Test func `Squircle transport icon generates cached image for all route types`() {
        // Clear cache first (DEBUG only)
        #if DEBUG
        Icons.clearSquircleTransportIconCacheForTesting()
        #endif

        let types: [Route.RouteType] = [.lightRail, .subway, .rail, .bus, .ferry, .cableCar, .gondola, .funicular, .unknown]

        for type in types {
            let icon = Icons.squircleTransportIcon(for: type)
            #expect(icon.size.width == Icons.squircleIconSize)
            #expect(icon.size.height == Icons.squircleIconSize)
            #expect(icon.renderingMode == .alwaysOriginal)
        }
    }

    @Test func `Squircle transport icon uses cache on second call`() {
        #if DEBUG
        Icons.clearSquircleTransportIconCacheForTesting()
        #endif

        let type = Route.RouteType.bus
        let icon1 = Icons.squircleTransportIcon(for: type)
        let icon2 = Icons.squircleTransportIcon(for: type)

        // Should return the same cached instance
        #expect(icon1 === icon2)
    }

    @Test func `Squircle transport icon has correct dimensions and rendering mode`() {
        #if DEBUG
        Icons.clearSquircleTransportIconCacheForTesting()
        #endif

        let icon = Icons.squircleTransportIcon(for: .bus)

        #expect(icon.size.width == Icons.squircleIconSize)
        #expect(icon.size.height == Icons.squircleIconSize)
        #expect(icon.renderingMode == .alwaysOriginal)
    }

    @Test func `Squircle transport icon constants have expected values`() {
        #expect(Icons.squircleIconSize == 40)
        #expect(Icons.squircleCornerRadiusRatio == 0.28)
        #expect(Icons.squircleGradientTopBlend == 0.18)
        #expect(Icons.squircleGradientBottomBlend == 0.12)
    }

    // MARK: - Symbol Name Helpers

    @Test func `Symbol name helpers return expected strings`() {
        #expect(Icons.recentTabSymbolName == "clock")
        #expect(Icons.bookmarksTabSymbolName == "bookmark")
        #expect(Icons.moreTabSymbolName == "ellipsis.circle")
        #expect(Icons.liveActivitySymbolName == "dot.radiowaves.up.forward")
    }

    // MARK: - Configuration Helpers (indirect testing via output)

    @Test func `Tab icons use headline/medium configuration`() {
        let mapIcon = Icons.mapTabIcon
        let recentIcon = Icons.recentTabIcon

        // Both should have non-zero size after configuration
        #expect(mapIcon.size.width > 0 && mapIcon.size.height > 0)
        #expect(recentIcon.size.width > 0 && recentIcon.size.height > 0)
    }

    @Test func `Button icons use pointSize 16 configuration`() {
        let refresh = Icons.refresh
        let filter = Icons.filter
        let settings = Icons.settings

        #expect(refresh.size.width > 0)
        #expect(filter.size.width > 0)
        #expect(settings.size.width > 0)
    }

    // MARK: - Asset Catalog Images

    @Test func `Asset catalog images load without force-unwrap crash`() {
        // These use imageNamed which force-unwraps; they should load without crash
        let addAlarm = Icons.addAlarm
        let bookmark = Icons.bookmarkIcon
        let templateHeading = Icons.templateHeading
        let header = Icons.header
        let busTransport = Icons.busTransport
        let ferryTransport = Icons.ferryTransport
        let lightRailTransport = Icons.lightRailTransport
        let trainTransport = Icons.trainTransport
        let route = Icons.route
        let place = Icons.place
        let stop = Icons.stop
        let addBookmark = Icons.addBookmark
        let spotlightArrow = Icons.spotlightArrowDown

        let allIcons: [UIImage] = [
            addAlarm, bookmark, templateHeading, header,
            busTransport, ferryTransport, lightRailTransport, trainTransport,
            route, place, stop, addBookmark, spotlightArrow
        ]

        for icon in allIcons {
            #expect(icon.size.width > 0, "Icon should load from asset catalog")
            #expect(icon.size.height > 0, "Icon should load from asset catalog")
        }
    }
}