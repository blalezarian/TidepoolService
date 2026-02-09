//
//  TemporaryScheduleOverrideTests.swift
//  TidepoolServiceKitTests
//
//  Tests for standalone TemporaryScheduleOverride → TPumpSettingsOverrideDeviceEventDatum conversion.
//  This tests the datum conversion used by uploadTemporaryOverrideData().
//

import XCTest
import HealthKit
import LoopKit
import TidepoolKit
@testable import TidepoolServiceKit

class TemporaryScheduleOverrideTests: XCTestCase {

    func testDatumPreMealOverride() {
        let override = TemporaryScheduleOverride(context: .preMeal,
                                                  settings: TemporaryScheduleOverrideSettings(unit: .milligramsPerDeciliter,
                                                                                              targetRange: DoubleRange(minValue: 80.0, maxValue: 90.0),
                                                                                              insulinNeedsScaleFactor: 0.8),
                                                  startDate: Self.dateFormatter.date(from: "2020-05-14T14:38:39Z")!,
                                                  duration: .finite(.minutes(30)),
                                                  enactTrigger: .local,
                                                  syncIdentifier: UUID(uuidString: "A1B2C3D4-E5F6-7890-ABCD-EF1234567890")!)
        let datum = override.datum(for: "1234567890", hostIdentifier: "Loop", hostVersion: "1.2.3")
        let json = String(data: try! Self.encoder.encode(datum), encoding: .utf8)!
        XCTAssertTrue(json.contains("\"overrideType\" : \"preprandial\""), "Pre-meal should map to preprandial")
        XCTAssertTrue(json.contains("\"method\" : \"manual\""))
        XCTAssertTrue(json.contains("\"subType\" : \"pumpSettingsOverride\""))
        XCTAssertTrue(json.contains("\"type\" : \"deviceEvent\""))
        XCTAssertTrue(json.contains("\"duration\" : 1800"), "30 minutes = 1800 seconds")
    }

    func testDatumWorkoutOverride() {
        let override = TemporaryScheduleOverride(context: .legacyWorkout,
                                                  settings: TemporaryScheduleOverrideSettings(unit: .milligramsPerDeciliter,
                                                                                              targetRange: DoubleRange(minValue: 140.0, maxValue: 160.0),
                                                                                              insulinNeedsScaleFactor: 0.5),
                                                  startDate: Self.dateFormatter.date(from: "2020-05-14T14:38:39Z")!,
                                                  duration: .finite(.hours(2)),
                                                  enactTrigger: .local,
                                                  syncIdentifier: UUID(uuidString: "B2C3D4E5-F6A7-8901-BCDE-F12345678901")!)
        let datum = override.datum(for: "1234567890", hostIdentifier: "Loop", hostVersion: "1.2.3")
        let json = String(data: try! Self.encoder.encode(datum), encoding: .utf8)!
        XCTAssertTrue(json.contains("\"overrideType\" : \"physicalActivity\""), "Workout should map to physicalActivity")
        XCTAssertTrue(json.contains("\"duration\" : 7200"), "2 hours = 7200 seconds")
    }

    func testDatumPresetOverride() {
        let preset = TemporaryScheduleOverridePreset(id: UUID(uuidString: "C3D4E5F6-A7B8-9012-CDEF-123456789012")!,
                                                      symbol: "🏃",
                                                      name: "Running",
                                                      settings: TemporaryScheduleOverrideSettings(unit: .milligramsPerDeciliter,
                                                                                                  targetRange: DoubleRange(minValue: 150.0, maxValue: 170.0),
                                                                                                  insulinNeedsScaleFactor: 0.6),
                                                      duration: .finite(.hours(1)))
        let override = preset.createOverride(enactTrigger: .local, beginningAt: Self.dateFormatter.date(from: "2020-05-14T14:38:39Z")!)
        let datum = override.datum(for: "1234567890", hostIdentifier: "Loop", hostVersion: "1.2.3")
        let json = String(data: try! Self.encoder.encode(datum), encoding: .utf8)!
        XCTAssertTrue(json.contains("\"overrideType\" : \"preset\""), "Preset should map to preset")
        XCTAssertTrue(json.contains("\"overridePreset\" : \"Running\""), "Preset name should be included")
    }

    func testDatumCustomOverride() {
        let override = TemporaryScheduleOverride(context: .custom,
                                                  settings: TemporaryScheduleOverrideSettings(unit: .milligramsPerDeciliter,
                                                                                              targetRange: nil,
                                                                                              insulinNeedsScaleFactor: 1.5),
                                                  startDate: Self.dateFormatter.date(from: "2020-05-14T14:38:39Z")!,
                                                  duration: .indefinite,
                                                  enactTrigger: .local,
                                                  syncIdentifier: UUID(uuidString: "D4E5F6A7-B8C9-0123-DEFA-234567890123")!)
        let datum = override.datum(for: "1234567890", hostIdentifier: "Loop", hostVersion: "1.2.3")
        let json = String(data: try! Self.encoder.encode(datum), encoding: .utf8)!
        XCTAssertTrue(json.contains("\"overrideType\" : \"custom\""), "Custom should map to custom")
        XCTAssertFalse(json.contains("\"duration\""), "Indefinite override should not have duration")
        XCTAssertFalse(json.contains("\"bg\""), "Override without target range should not include units")
    }

    func testDatumOverrideScaleFactors() {
        let override = TemporaryScheduleOverride(context: .preMeal,
                                                  settings: TemporaryScheduleOverrideSettings(unit: .milligramsPerDeciliter,
                                                                                              targetRange: DoubleRange(minValue: 80.0, maxValue: 90.0),
                                                                                              insulinNeedsScaleFactor: 2.0),
                                                  startDate: Self.dateFormatter.date(from: "2020-05-14T14:38:39Z")!,
                                                  duration: .finite(.hours(1)),
                                                  enactTrigger: .local,
                                                  syncIdentifier: UUID(uuidString: "E5F6A7B8-C9D0-1234-EFAB-345678901234")!)
        let datum = override.datum(for: "1234567890", hostIdentifier: "Loop", hostVersion: "1.2.3")
        let json = String(data: try! Self.encoder.encode(datum), encoding: .utf8)!
        // insulinNeedsScaleFactor = 2.0 means:
        // basalRateMultiplier = 2.0
        // carbRatioMultiplier = 1/2.0 = 0.5
        // insulinSensitivityMultiplier = 1/2.0 = 0.5
        XCTAssertTrue(json.contains("\"basalRateScaleFactor\" : 2"), "Basal rate scale should be 2")
        XCTAssertTrue(json.contains("\"carbRatioScaleFactor\" : 0.5"), "Carb ratio scale should be 0.5")
        XCTAssertTrue(json.contains("\"insulinSensitivityScaleFactor\" : 0.5"), "ISF scale should be 0.5")
        XCTAssertTrue(json.contains("\"bg\" : \"mg/dL\""), "Units should be included when target range is set")
    }

    func testDatumOverrideSyncIdentifier() {
        let syncId = UUID(uuidString: "F6A7B8C9-D0E1-2345-FABC-456789012345")!
        let override = TemporaryScheduleOverride(context: .custom,
                                                  settings: TemporaryScheduleOverrideSettings(unit: .milligramsPerDeciliter,
                                                                                              targetRange: nil,
                                                                                              insulinNeedsScaleFactor: 1.0),
                                                  startDate: Self.dateFormatter.date(from: "2020-05-14T14:38:39Z")!,
                                                  duration: .indefinite,
                                                  enactTrigger: .local,
                                                  syncIdentifier: syncId)
        let datum = override.datum(for: "1234567890", hostIdentifier: "Loop", hostVersion: "1.2.3")
        let json = String(data: try! Self.encoder.encode(datum), encoding: .utf8)!
        XCTAssertTrue(json.contains(syncId.uuidString), "Payload should contain the syncIdentifier")
        XCTAssertTrue(json.contains("\"origin\""), "Should have origin for deduplication")
    }

    func testOverrideSelector() {
        let syncId = UUID(uuidString: "A1B2C3D4-E5F6-7890-ABCD-EF1234567890")!
        let override = TemporaryScheduleOverride(context: .preMeal,
                                                  settings: TemporaryScheduleOverrideSettings(unit: .milligramsPerDeciliter,
                                                                                              targetRange: DoubleRange(minValue: 80.0, maxValue: 90.0),
                                                                                              insulinNeedsScaleFactor: 1.0),
                                                  startDate: Self.dateFormatter.date(from: "2020-05-14T14:38:39Z")!,
                                                  duration: .finite(.hours(1)),
                                                  enactTrigger: .local,
                                                  syncIdentifier: syncId)
        let selector = override.selector
        XCTAssertNotNil(selector.origin, "Selector should have an origin for matching")
        XCTAssertNotNil(selector.origin?.id, "Selector origin should have an id")
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder.tidepool
        encoder.outputFormatting.insert(.prettyPrinted)
        return encoder
    }()

    private static let dateFormatter = ISO8601DateFormatter()
}
