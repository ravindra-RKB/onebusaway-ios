//
//  EntityQueryFilteringTests.swift
//  OBAKitTests
//
//  Copyright © Open Transit Software Foundation
//  This source code is licensed under the Apache 2.0 license found in the
//  LICENSE file in the root directory of this source tree.
//

import AppIntents
import Foundation
import Testing
@testable import OBAKit

@Suite(.serialized)
struct EntityQueryFilteringTests {

    private struct SampleItem: Equatable {
        let name: String
        let rank: Int
    }

    // MARK: - EntityStringFilter

    @Test func `equalTo compares nil and case-diacritic-width insensitive strings`() {
        #expect(EntityStringFilter.equalTo(nil).matches(nil))
        #expect(!EntityStringFilter.equalTo(nil).matches("Seattle"))
        #expect(!EntityStringFilter.equalTo("Seattle").matches(nil))
        #expect(EntityStringFilter.equalTo("cafe").matches("CAFÉ"))
        #expect(!EntityStringFilter.equalTo("Route 40").matches("Route 44"))
    }

    @Test func `notEqualTo inverts equalTo including nil handling`() {
        #expect(!EntityStringFilter.notEqualTo(nil).matches(nil))
        #expect(EntityStringFilter.notEqualTo(nil).matches("Seattle"))
        #expect(EntityStringFilter.notEqualTo("Seattle").matches(nil))
        #expect(!EntityStringFilter.notEqualTo("cafe").matches("CAFÉ"))
        #expect(EntityStringFilter.notEqualTo("Route 40").matches("Route 44"))
    }

    @Test func `contains, hasPrefix, and hasSuffix reject empty needles and nil candidates`() {
        #expect(!EntityStringFilter.contains("").matches("Downtown"))
        #expect(!EntityStringFilter.contains("down").matches(nil))
        #expect(EntityStringFilter.contains("DOWN").matches("Downtown"))

        #expect(!EntityStringFilter.hasPrefix("").matches("Downtown"))
        #expect(!EntityStringFilter.hasPrefix("down").matches(nil))
        #expect(EntityStringFilter.hasPrefix("éast").matches("Eastlake"))
        #expect(!EntityStringFilter.hasPrefix("lake").matches("Eastlake"))

        #expect(!EntityStringFilter.hasSuffix("").matches("Downtown"))
        #expect(!EntityStringFilter.hasSuffix("town").matches(nil))
        #expect(EntityStringFilter.hasSuffix("TOWN").matches("Downtown"))
        #expect(!EntityStringFilter.hasSuffix("down").matches("Downtown"))
    }

    // MARK: - EntityPropertyFiltering

    @Test func `filter supports empty comparators, and mode, and or mode`() {
        let items = [
            SampleItem(name: "Alpha", rank: 1),
            SampleItem(name: "Beta", rank: 2),
            SampleItem(name: "Gamma", rank: 3),
        ]

        let unfiltered = EntityPropertyFiltering.filter(items, comparators: [String](), mode: .and) { _, _ in false }
        #expect(unfiltered == items)

        let andResult = EntityPropertyFiltering.filter(items, comparators: ["a", "b"], mode: .and) { item, needle in
            item.name.localizedStandardContains(needle)
        }
        #expect(andResult == [SampleItem(name: "Beta", rank: 2)])

        let orResult = EntityPropertyFiltering.filter(items, comparators: ["alpha", "gamma"], mode: .or) { item, needle in
            item.name.localizedStandardContains(needle)
        }
        #expect(orResult == [SampleItem(name: "Alpha", rank: 1), SampleItem(name: "Gamma", rank: 3)])
    }

    @Test func `compareOptionalStrings orders nils last and uses localizedStandardCompare`() {
        #expect(EntityPropertyFiltering.compareOptionalStrings(nil, nil) == .orderedSame)
        #expect(EntityPropertyFiltering.compareOptionalStrings(nil, "A") == .orderedDescending)
        #expect(EntityPropertyFiltering.compareOptionalStrings("A", nil) == .orderedAscending)
        #expect(EntityPropertyFiltering.compareOptionalStrings("Route 2", "Route 10") == .orderedAscending)
    }

    @Test func `compareValues, compareBools, limit, and nonBlank handle edge cases`() {
        #expect(EntityPropertyFiltering.compareValues(1, 2) == .orderedAscending)
        #expect(EntityPropertyFiltering.compareValues(2, 1) == .orderedDescending)
        #expect(EntityPropertyFiltering.compareValues(2, 2) == .orderedSame)

        #expect(EntityPropertyFiltering.compareBools(false, false) == .orderedSame)
        #expect(EntityPropertyFiltering.compareBools(false, true) == .orderedAscending)
        #expect(EntityPropertyFiltering.compareBools(true, false) == .orderedDescending)

        #expect(EntityPropertyFiltering.limit([1, 2, 3], to: nil) == [1, 2, 3])
        #expect(EntityPropertyFiltering.limit([1, 2, 3], to: 0) == [])
        #expect(EntityPropertyFiltering.limit([1, 2, 3], to: -1) == [])
        #expect(EntityPropertyFiltering.limit([1, 2, 3], to: 2) == [1, 2])

        #expect(EntityPropertyFiltering.nonBlank(nil) == nil)
        #expect(EntityPropertyFiltering.nonBlank("   \n\t ") == nil)
        #expect(EntityPropertyFiltering.nonBlank("  Seattle  ") == "Seattle")
    }
}
