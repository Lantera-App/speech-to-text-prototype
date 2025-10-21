//
//  SharedDataProcess.swift
//  Speech to text
//
//  Created by FWZ on 21/10/25.
//

import Foundation

class SharedDataProcess {
    func detectHealth(in text: String) -> (DetectedType, String)? {
        let lower = text.lowercased()
        // Added "gula" as a simple key
        let sugarKeys = ["gula darah", "blood sugar", "blood glucose", "gula"]
        let bpKeys = ["tekanan darah", "blood pressure", "tekanan"]
        
        func findValue(after keyword: String) -> String? {
            guard let range = lower.range(of: keyword) else { return nil }
            let tail = String(lower[range.upperBound...])
            // Pattern captures first number and optional second number with flexible separators (/ ／ - – or space)
            let pattern = #"[^0-9]{0,10}(\d{1,4})(?:\s*[\/／\-–]\s*(\d{1,4})|\s+(\d{1,4}))?"#
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
            let ns = tail as NSString
            if let m = regex.firstMatch(in: tail, options: [], range: NSRange(location: 0, length: ns.length)) {
                let g1 = m.range(at: 1).location != NSNotFound ? ns.substring(with: m.range(at: 1)) : nil
                let g2a = m.range(at: 2).location != NSNotFound ? ns.substring(with: m.range(at: 2)) : nil
                let g2b = m.range(at: 3).location != NSNotFound ? ns.substring(with: m.range(at: 3)) : nil
                if let first = g1 {
                    if let second = g2a ?? g2b { return "\(first)/\(second)" }
                    return first
                }
            }
            return nil
        }
        
        for k in sugarKeys { if let v = findValue(after: k) { return (.sugar, v) } }
        for k in bpKeys { if let v = findValue(after: k) { return (.bp, v) } }
        return nil
    }
}
