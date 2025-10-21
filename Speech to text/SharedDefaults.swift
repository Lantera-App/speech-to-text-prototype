//
//  SharedDefaults.swift
//  Speech to text
//
//  Created by FWZ on 20/10/25.
//

import Foundation

enum SharedDefaults {
    static let suiteName = "group.fatih.Speech-to-text"
    static var defaults: UserDefaults {
        guard let ud = UserDefaults(suiteName: suiteName) else {
            assertionFailure("App Group UserDefaults not available. Check entitlements for \(suiteName).")
            return .standard
        }
        return ud
    }
}
