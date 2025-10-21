//
//  SharedModels.swift
//  Speech to text
//
//  Created by FWZ on 21/10/25.
//

import Foundation

struct TranscriptItem: Identifiable, Codable {
    let id: UUID
    let date: Date
    let text: String
    let fileName: String?
    
    var dateFormatted: String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: date)
    }
}

enum TranscriptStore {
    private static let key = "transcript_history"
    
    static func load() -> [TranscriptItem] {
        guard let data = SharedDefaults.defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([TranscriptItem].self, from: data)) ?? []
    }
    
    static func save(_ items: [TranscriptItem]) {
        if let data = try? JSONEncoder().encode(items) {
            SharedDefaults.defaults.set(data, forKey: key)
        }
    }
    
    static func clear() {
        SharedDefaults.defaults.removeObject(forKey: key)
    }
}

struct HealthDataItem: Identifiable, Codable {
    let id: UUID
    let date: Date
    let value: String
}

enum HealthDataStore {
    private static let sugarKey = "health_sugar"
    private static let bpKey = "health_bp"
    
    static func loadSugar() -> [HealthDataItem] {
        guard let data = SharedDefaults.defaults.data(forKey: sugarKey) else { return [] }
        return (try? JSONDecoder().decode([HealthDataItem].self, from: data)) ?? []
    }
    
    static func saveSugar(_ items: [HealthDataItem]) {
        if let data = try? JSONEncoder().encode(items) {
            SharedDefaults.defaults.set(data, forKey: sugarKey)
        }
    }
    
    static func loadBP() -> [HealthDataItem] {
        guard let data = SharedDefaults.defaults.data(forKey: bpKey) else { return [] }
        return (try? JSONDecoder().decode([HealthDataItem].self, from: data)) ?? []
    }
    
    static func saveBP(_ items: [HealthDataItem]) {
        if let data = try? JSONEncoder().encode(items) {
            SharedDefaults.defaults.set(data, forKey: bpKey)
        }
    }
    
    static func clearAll() {
        SharedDefaults.defaults.removeObject(forKey: sugarKey)
        SharedDefaults.defaults.removeObject(forKey: bpKey)
    }
}

enum DetectedType: String { case sugar = "Gula Darah", bp = "Tekanan Darah" }


