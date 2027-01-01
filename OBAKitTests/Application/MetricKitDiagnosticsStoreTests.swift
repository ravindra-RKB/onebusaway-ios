//
//  MetricKitDiagnosticsStoreTests.swift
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
struct MetricKitDiagnosticsStoreTests {

    private func makeTempDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("MetricKitDiagnosticsStoreTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func sampleMetric(offset: TimeInterval = 0, version: String? = "1.0.0") -> MetricKitMetricSummary {
        let base = Date(timeIntervalSince1970: 1_700_000_000 + offset)
        return MetricKitMetricSummary(
            recordedAt: base,
            timeStampBegin: base,
            timeStampEnd: base.addingTimeInterval(3600),
            appVersion: version,
            launchTimeToFirstDrawMs: 420.5,
            foregroundNormalExitCount: -2,
            foregroundWatchdogExitCount: 1
        )
    }

    @Test func `sanitize redacts URLs, UUIDs, stop IDs, labeled IDs, coordinates, and paths`() {
        let raw = "url=https://api.example.com/stop?key=secret uuid=123e4567-e89b-12d3-a456-426614174000 "
            + "stop=1_75414 trip_id=abc999 47.6062,-122.3321 lat=47.61 /Users/dev/app.sqlite"
        let sanitized = MetricKitPrivacyRedactor.sanitize(raw)

        #expect(!sanitized.contains("https://api.example.com"))
        #expect(!sanitized.contains("123e4567-e89b-12d3-a456-426614174000"))
        #expect(!sanitized.contains("1_75414"))
        #expect(!sanitized.contains("abc999"))
        #expect(!sanitized.contains("47.6062,-122.3321"))
        #expect(!sanitized.contains("lat=47.61"))
        #expect(!sanitized.contains("/Users/dev/app.sqlite"))
        #expect(sanitized.contains("[REDACTED_URL]"))
        #expect(sanitized.contains("[REDACTED_UUID]"))
        #expect(sanitized.contains("[REDACTED_ID]"))
        #expect(sanitized.contains("[REDACTED_COORD]"))
        #expect(sanitized.contains("[REDACTED_PATH]"))
    }

    @Test func `sanitize truncates strings longer than 256 characters`() {
        let long = String(repeating: "a", count: 400)
        #expect(MetricKitPrivacyRedactor.sanitize(long).count == 256)
    }

    @Test func `MetricKit summaries clamp negative counts and sanitize strings`() {
        let metric = sampleMetric(version: "2.0.0 stop_id=1_999")
        #expect(metric.foregroundNormalExitCount == 0)
        #expect(metric.foregroundWatchdogExitCount == 1)
        #expect(metric.appVersion?.contains("1_999") == false)

        let crash = MetricKitCrashSummary(terminationReason: "crash at /var/mobile/Containers/Data/file")
        #expect(crash.terminationReason?.contains("/var/mobile/Containers") == false)

        let hang = MetricKitHangSummary(durationMs: -50)
        #expect(hang.durationMs == 0)
    }

    @Test func `store persists, exports, combines logs, writes export file, and clears`() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = MetricKitDiagnosticsStore(directoryURL: dir)
        #expect(store.loadReport() == nil)
        #expect(store.exportedJSONData() == nil)
        #expect(store.combinedLogAndDiagnosticsText(logs: "  ") == "")
        #expect(store.combinedLogAndDiagnosticsText(logs: "log line") == "log line")
        #expect(try store.writeExportFile(in: dir) == nil)

        store.recordMetricSummary(sampleMetric(offset: 0))
        let loaded = try #require(store.loadReport())
        #expect(loaded.metricSummaries.count == 1)

        let combined = store.combinedLogAndDiagnosticsText(logs: "log line")
        #expect(combined.contains("log line"))
        #expect(combined.contains("MetricKit Diagnostics (Redacted JSON)"))

        let exportDir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: exportDir) }
        let exportedURL = try #require(store.writeExportFile(in: exportDir))
        #expect(FileManager.default.fileExists(atPath: exportedURL.path))

        store.clear()
        #expect(store.existingFileURLs().isEmpty)
        #expect(store.loadReport() == nil)
    }

    @Test func `store rotates active file when cap is exceeded and merges exports oldest first`() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = MetricKitDiagnosticsStore(directoryURL: dir, maxFileSizeBytes: 512, maxRotatedFiles: 1)
        store.recordMetricSummary(sampleMetric(offset: 10, version: "first"))
        store.recordMetricSummary(sampleMetric(offset: 20, version: "second"))
        store.recordMetricSummary(sampleMetric(offset: 30, version: "third"))

        #expect(store.existingFileURLs().count == 2)

        let exportedData = try #require(store.exportedJSONData())
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let merged = try decoder.decode(MetricKitDiagnosticsReport.self, from: exportedData)
        #expect(merged.metricSummaries.count >= 2)
        #expect(merged.metricSummaries.last?.appVersion == "third")
    }
}
