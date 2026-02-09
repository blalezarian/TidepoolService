//
//  TemporaryScheduleOverride.swift
//  TidepoolServiceKit
//
//  Converts standalone TemporaryScheduleOverride objects to Tidepool
//  TPumpSettingsOverrideDeviceEventDatum for upload via uploadTemporaryOverrideData().
//
//  Per Tidepool API (developer.tidepool.org/data-model/device-data/types/deviceEvent):
//  - preMeal → overrideType "preprandial"
//  - legacyWorkout → overrideType "physicalActivity"
//  - preset → overrideType "preset" with overridePreset name
//  - custom → overrideType "custom"
//

import LoopKit
import TidepoolKit

extension TemporaryScheduleOverride: IdentifiableDatum {
    var syncIdentifierAsString: String { syncIdentifier.uuidString }

    func datum(for userId: String, hostIdentifier: String, hostVersion: String) -> TPumpSettingsOverrideDeviceEventDatum {
        var datum = TPumpSettingsOverrideDeviceEventDatum(time: startDate,
                                                          overrideType: overrideType,
                                                          overridePreset: overridePresetName,
                                                          method: .manual,
                                                          duration: overrideDuration,
                                                          expectedDuration: nil,
                                                          bloodGlucoseTarget: settings.overrideBGTarget,
                                                          basalRateScaleFactor: settings.basalRateMultiplier,
                                                          carbohydrateRatioScaleFactor: settings.carbRatioMultiplier,
                                                          insulinSensitivityScaleFactor: settings.insulinSensitivityMultiplier,
                                                          units: settings.overrideUnits)
        let origin = datumOrigin(for: resolvedIdentifier(for: TPumpSettingsOverrideDeviceEventDatum.self), hostIdentifier: hostIdentifier, hostVersion: hostVersion)
        datum = datum.adornWith(id: datumId(for: userId, type: TPumpSettingsOverrideDeviceEventDatum.self),
                                payload: overridePayload,
                                origin: origin)
        return datum
    }

    var selector: TDatum.Selector {
        datumSelector(for: TPumpSettingsOverrideDeviceEventDatum.self)
    }

    private var overrideType: TPumpSettingsOverrideDeviceEventDatum.OverrideType {
        switch context {
        case .preMeal:
            return .preprandial
        case .legacyWorkout:
            return .physicalActivity
        case .preset:
            return .preset
        case .custom:
            return .custom
        }
    }

    private var overridePresetName: String? {
        guard case .preset(let preset) = context else {
            return nil
        }
        return preset.name
    }

    private var overrideDuration: TimeInterval? {
        switch duration {
        case .finite(let interval):
            return interval
        case .indefinite:
            return nil
        }
    }

    private var overridePayload: TDictionary {
        var dictionary = TDictionary()
        dictionary["syncIdentifier"] = syncIdentifier.uuidString
        return dictionary
    }
}

fileprivate extension TemporaryScheduleOverrideSettings {
    var overrideBGTarget: TPumpSettingsOverrideDeviceEventDatum.BloodGlucoseTarget? {
        guard let targetRange = targetRange else {
            return nil
        }
        return TPumpSettingsOverrideDeviceEventDatum.BloodGlucoseTarget(low: targetRange.lowerBound.doubleValue(for: .milligramsPerDeciliter),
                                                                         high: targetRange.upperBound.doubleValue(for: .milligramsPerDeciliter))
    }

    var overrideUnits: TPumpSettingsOverrideDeviceEventDatum.Units? {
        guard targetRange != nil else {
            return nil
        }
        return TPumpSettingsOverrideDeviceEventDatum.Units(bloodGlucose: .milligramsPerDeciliter)
    }
}
