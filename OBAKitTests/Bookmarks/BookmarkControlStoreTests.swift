//
//  BookmarkControlStoreTests.swift
//  OBAKitTests
//
//  Copyright © Open Transit Software Foundation
//  This source code is licensed under the Apache 2.0 license found in the
//  LICENSE file in the root directory of this source tree.
//

#if os(iOS)
import Foundation
import Testing
@testable import OBAKitCore

@Suite(.serialized)
struct BookmarkControlStoreTests {

    @Test func `BookmarkControlOpenRequest posts expected userInfo payload`() throws {
        let stop = try Fixtures.dictionaryToModel(
            type: Stop.self,
            dictionary: [
                "id": "1_75414",
                "name": "Test Stop",
                "code": "75414",
                "direction": "N",
                "lat": 47.61,
                "lon": -122.34,
                "locationType": 0,
                "routeIds": [],
            ]
        )
        let bookmark = Bookmark(name: "Work", regionIdentifier: 1, stop: stop)
        let center = NotificationCenter()

        var received: Notification?
        let token = center.addObserver(
            forName: .bookmarkControlOpenRequested,
            object: nil,
            queue: nil
        ) { notification in
            received = notification
        }
        defer { center.removeObserver(token) }

        BookmarkControlOpenRequest.post(bookmark, notificationCenter: center)

        let notification = try #require(received)
        #expect(notification.userInfo?[BookmarkControlOpenRequest.stopIDUserInfoKey] as? String == "1_75414")
        #expect(notification.userInfo?[BookmarkControlOpenRequest.regionIDUserInfoKey] as? Int == 1)
        #expect(notification.userInfo?[BookmarkControlOpenRequest.bookmarkIDUserInfoKey] as? String == bookmark.id.uuidString)
    }

    @Test func `BookmarkControlStore returns empty state when appGroup is absent`() {
        let state = BookmarkControlStore.storedState()
        #expect(state.bookmarks.isEmpty)
        #expect(state.groups.isEmpty)
        #expect(state.region == nil)
        #expect(BookmarkControlStore.bookmarks().isEmpty)
        #expect(BookmarkControlStore.bookmarks(ids: [UUID()]).isEmpty)
        #expect(BookmarkControlStore.bookmarks(matching: "Work").isEmpty)
    }
}
#endif
