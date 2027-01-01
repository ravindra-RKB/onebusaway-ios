//
//  InternalTypesTests.swift
//  OBAKitTests
//
//  Copyright © Open Transit Software Foundation
//  This source code is licensed under the Apache 2.0 license found in the
//  LICENSE file in the root directory of this source tree.
//

import CoreLocation
import Foundation
import Testing
@testable import OBAKitCore

@Suite(.serialized)
struct InternalTypesTests {

    private struct DateWrapper: Codable {
        let timestamp: Date
    }

    private struct OptionalLocationWrapper: Decodable {
        let location: CLLocation?

        enum CodingKeys: String, CodingKey {
            case location
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            location = try CLLocation(container: container, key: .location)
        }
    }

    @Test func `LocationModel decodes lat/lon keys and initializes CLLocation`() throws {
        let data = Data(#"{"lat":47.6062,"lon":-122.3321}"#.utf8)
        let model = try JSONDecoder().decode(LocationModel.self, from: data)
        let location = CLLocation(locationModel: model)

        #expect(location.coordinate.latitude == 47.6062)
        #expect(location.coordinate.longitude == -122.3321)
    }

    @Test func `CLLocation container init returns nil when key is absent or null`() throws {
        let missing = try JSONDecoder().decode(OptionalLocationWrapper.self, from: Data(#"{}"#.utf8))
        let nullValue = try JSONDecoder().decode(OptionalLocationWrapper.self, from: Data(#"{"location":null}"#.utf8))
        let present = try JSONDecoder().decode(
            OptionalLocationWrapper.self,
            from: Data(#"{"location":{"lat":47.61,"lon":-122.34}}"#.utf8)
        )

        #expect(missing.location == nil)
        #expect(nullValue.location == nil)
        #expect(present.location?.coordinate.latitude == 47.61)
        #expect(present.location?.coordinate.longitude == -122.34)
    }

    @Test func `obacoServiceDecoder parses ISO8601 dates with and without milliseconds`() throws {
        let withMillis = try JSONDecoder.obacoServiceDecoder.decode(
            DateWrapper.self,
            from: Data(#"{"timestamp":"2026-06-15T12:30:45.250Z"}"#.utf8)
        )
        let withoutMillis = try JSONDecoder.obacoServiceDecoder.decode(
            DateWrapper.self,
            from: Data(#"{"timestamp":"2026-06-15T12:30:45Z"}"#.utf8)
        )

        #expect(abs(withMillis.timestamp.timeIntervalSince(withoutMillis.timestamp) - 0.25) < 1e-6)
    }

    @Test func `obacoServiceDecoder throws on invalid date strings`() {
        #expect(throws: DecodingError.self) {
            _ = try JSONDecoder.obacoServiceDecoder.decode(
                DateWrapper.self,
                from: Data(#"{"timestamp":"not-a-date"}"#.utf8)
            )
        }
    }

    @Test func `RESTEncoder and RESTDecoder round-trip millisecond timestamps and regionIdentifier`() throws {
        let original = DateWrapper(timestamp: Date(timeIntervalSince1970: 1_700_000_000.123))
        let encoded = try JSONEncoder.RESTEncoder().encode(original)
        let decoder = JSONDecoder.RESTDecoder(regionIdentifier: 42)
        let decoded = try decoder.decode(DateWrapper.self, from: encoded)

        #expect(abs(decoded.timestamp.timeIntervalSince(original.timestamp)) < 0.001)
        #expect(decoder.userInfo[References.regionIdentifierUserInfoKey] as? Int == 42)
        #expect(JSONDecoder.RESTDecoder().userInfo[References.regionIdentifierUserInfoKey] == nil)
    }
}
