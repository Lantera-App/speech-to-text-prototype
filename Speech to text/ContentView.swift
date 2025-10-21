//
//  ContentView.swift
//  Speech to text
//
//  Created by Kelvin Bong on 08/10/25.
//

import SwiftUI
import AVFoundation
import Speech
import ActivityKit

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    private let sharedAppGroupID = "group.fatih.Speech-to-text"
    private let userDidRequestStopKey = "userDidRequestStop"
//    private var sharedDefaults: UserDefaults? { UserDefaults(suiteName: sharedAppGroupID) }
    private var sharedDefaults: UserDefaults { SharedDefaults.defaults }
    
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "house.fill") }
            HistoryView()
                .tabItem { Label("Histori", systemImage: "clock.fill") }
            DataView()
                .tabItem { Label("Data", systemImage: "list.bullet.rectangle") }
        }
        .onOpenURL { url in
            // Check if it's your specific stop URL
            guard url.scheme == "app", url.host == "rekam", url.path == "/stop" else {
                return
            }
            
            // Post the notification for HomeView to receive
            print("Deep link received. Posting stop notification.")
            NotificationCenter.default.post(name: .stopRecordingNotification, object: nil)
        }
        .onChange(of: scenePhase) { oldValue, newValue in
            guard newValue == .active else { return }
            if sharedDefaults.bool(forKey: userDidRequestStopKey) == true {
                // Post the same notification HomeView can listen to
                NotificationCenter.default.post(name: .stopRecordingNotification, object: nil)
                // Reset flag
                sharedDefaults.setValue(false, forKey: userDidRequestStopKey)
            }
        }
    }
}

struct HomeView: View {
    @State private var isRecording = false
    @State private var showSuccessAlert = false
    @State private var lastFileURL: URL? = nil
    @State private var micPermissionDenied = false
    @State private var speechPermissionDenied = false
    @State private var transcript: String = ""
    @State private var pendingTranscript: String = ""
    @State private var editablePending: String = ""
    @State private var useOnDeviceIfAvailable = false
    @State private var autoPunctuation = true
    @State private var isLiveTranscribing = false
    @State private var liveTranscript: String = ""
    @State private var isPlaying = false
    
    @State private var detectedType: DetectedType? = nil
    @State private var detectedValue: String = ""
    @State private var showDetectAlert = false
    
    @State private var recordingActivity: Activity<Speech_to_text_WidgetAttributes>?
    @State private var waveformTimer: Timer?
    
    private let sharedAppGroupID = "group.fatih.Speech-to-text"
    private let userDidRequestStopKey = "userDidRequestStop"
    
//    private var sharedDefaults: UserDefaults? {
//        UserDefaults(suiteName: sharedAppGroupID)
//    }
    private var sharedDefaults: UserDefaults { SharedDefaults.defaults }
    
    private let recorder = AudioRecorder()
    private let player = AudioPlayer()
    private let transcriber = SpeechTranscriber()
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header Title
                VStack {
                    Text("Perekam Suara Sederhana")
                        .font(.title2).bold()
                }
                
                Divider()
                
                // Toggles
                VStack(spacing: 10) {
                    Toggle("Gunakan On-Device jika tersedia", isOn: $useOnDeviceIfAvailable)
                        .toggleStyle(.switch)
                        .padding(.horizontal)
                    
                    Toggle("Perbaiki tanda baca otomatis", isOn: $autoPunctuation)
                        .toggleStyle(.switch)
                        .padding(.horizontal)
                }
                
                Divider()
                
                // Rekaman & File Terakhir
                VStack(spacing: 12) {
                    if let url = lastFileURL {
                        VStack(spacing: 8) {
                            Text("File terakhir:")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(url.lastPathComponent)
                                .font(.callout)
                                .textSelection(.enabled)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal)
                    } else {
                        Text("Belum ada rekaman tersimpan")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    
                    Button(action: toggleRecording) {
                        HStack(spacing: 10) {
                            Image(systemName: isRecording ? "stop.fill" : "record.circle")
                            Text(isRecording ? "Stop" : "Rekam")
                                .bold()
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isRecording ? Color.red.opacity(0.2) : Color.blue.opacity(0.2))
                        .foregroundStyle(isRecording ? .red : .blue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(micPermissionDenied)
                    
                    if let url = lastFileURL, !isRecording {
                        Button(action: { togglePlayback(url: url) }) {
                            HStack(spacing: 10) {
                                Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                                Text(isPlaying ? "Stop" : "Play")
                                    .bold()
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isPlaying ? Color.orange.opacity(0.2) : Color.green.opacity(0.2))
                            .foregroundStyle(isPlaying ? .orange : .green)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                
                Divider()
                
                // Transcribe dari File
                if let url = lastFileURL {
                    Button(action: { transcribe(url: url) }) {
                        HStack(spacing: 10) {
                            Image(systemName: "text.viewfinder")
                            Text("Transcribe").bold()
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.purple.opacity(0.2))
                        .foregroundStyle(.purple)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(speechPermissionDenied)
                }
                
                Divider()
                
                // Live Transcribe
                VStack(alignment: .leading, spacing: 12) {
                    Text("Live Transcribe (Mic → Teks)").font(.headline)
                    Button(action: toggleLiveTranscribe) {
                        HStack(spacing: 10) {
                            Image(systemName: isLiveTranscribing ? "stop.fill" : "waveform")
                            Text(isLiveTranscribing ? "Stop Live" : "Mulai Live").bold()
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isLiveTranscribing ? Color.red.opacity(0.2) : Color.blue.opacity(0.2))
                        .foregroundStyle(isLiveTranscribing ? .red : .blue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(micPermissionDenied || speechPermissionDenied)
                    
                    if !liveTranscript.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Hasil Live")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            ScrollView {
                                Text(liveTranscript)
                                    .font(.body)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .frame(maxHeight: 160)
                        }
                    }
                }
                
                Divider()
                
                // Peringatan izin
                if micPermissionDenied {
                    Text("Izin mikrofon ditolak. Buka Pengaturan untuk mengizinkan.")
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                Divider()
                
                // Konfirmasi Hasil
                if !pendingTranscript.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Konfirmasi Hasil")
                            .font(.headline)
                        TextEditor(text: $editablePending)
                            .frame(minHeight: 120, maxHeight: 200)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                            .onAppear { if editablePending.isEmpty { editablePending = pendingTranscript } }
                        
                        HStack {
                            Button {
                                savePendingToHistory()
                            } label: {
                                Label("Simpan ke Riwayat", systemImage: "checkmark.circle")
                            }
                            .buttonStyle(.borderedProminent)
                            
                            Button {
                                reRecord()
                            } label: {
                                Label("Rekam Ulang", systemImage: "arrow.counterclockwise")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                
                Spacer()
            }
            .padding()
        }
        .onAppear {
            requestMicrophonePermission()
            requestSpeechPermission()
        }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
            // Check if our specific key was changed to 'true'
            guard sharedDefaults.bool(forKey: userDidRequestStopKey) == true else {
                return
            }
            
            print("HomeView: Received stop request via UserDefaults.")
            
            // 1. Reset the flag immediately to prevent re-triggering
            sharedDefaults.setValue(false, forKey: userDidRequestStopKey)
            
            // 2. Only stop if we are actually recording
            if self.isRecording {
                self.toggleRecording()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .stopRecordingNotification)) { _ in
            if self.isRecording { self.toggleRecording() }
        }
        .alert("Rekaman Tersimpan", isPresented: $showSuccessAlert, actions: {
            Button("OK", role: .cancel) {}
        }, message: {
            if let url = lastFileURL {
                Text("Berhasil menyimpan ke: \(url.lastPathComponent)")
            } else {
                Text("Berhasil menyimpan rekaman.")
            }
        })
        .alert("Konfirmasi Data", isPresented: $showDetectAlert, actions: {
            Button("Batal", role: .cancel) {}
            Button("Simpan") {
                saveDetected()
            }
        }, message: {
            if let t = detectedType {
                Text("Deteksi \(t.rawValue): \(detectedValue). Simpan ke Data?")
            } else {
                Text("Simpan data terdeteksi?")
            }
        })
        .onDisappear {
            waveformTimer?.invalidate(); waveformTimer = nil
        }
    }
    
    private func requestMicrophonePermission() {
        switch AVAudioApplication.shared.recordPermission { // iOS 17+
        case .undetermined:
            AVAudioApplication.requestRecordPermission { granted in
                DispatchQueue.main.async {
                    self.micPermissionDenied = !granted
                }
            }
        case .denied:
            micPermissionDenied = true
        case .granted:
            micPermissionDenied = false
        @unknown default:
            micPermissionDenied = true
        }
    }
    
    private func requestSpeechPermission() {
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                switch status {
                case .authorized:
                    self.speechPermissionDenied = false
                case .denied, .restricted:
                    self.speechPermissionDenied = true
                case .notDetermined:
                    self.speechPermissionDenied = true
                @unknown default:
                    self.speechPermissionDenied = true
                }
            }
        }
    }
    
    private func toggleRecording() {
        if isRecording {
            if let url = recorder.stopRecording() {
                self.lastFileURL = url
                self.showSuccessAlert = true
            }
            
            // Stop waveform updates
            waveformTimer?.invalidate(); waveformTimer = nil
            // End Live Activity if active
            if let activity = recordingActivity {
                Task {
                    let finalState = Speech_to_text_WidgetAttributes.ContentState(
                        isRecording: false,
                        startDate: activity.content.state.startDate,
                        waveformSamples: []
                    )
                    let finalContent = ActivityContent(state: finalState, staleDate: nil)
                    await activity.end(finalContent, dismissalPolicy: .immediate)
                    recordingActivity = nil
                }
            }
            
            isRecording = false
        } else {
            // Clear any old flags when starting a new recording
            sharedDefaults.setValue(false, forKey: userDidRequestStopKey)
            
            do {
                let url = try recorder.startRecording()
                self.lastFileURL = url
                isRecording = true
                
                // Start Live Activity
                let attrs = Speech_to_text_WidgetAttributes(name: "Rekaman", id: UUID().uuidString)
                let state = Speech_to_text_WidgetAttributes.ContentState(
                    isRecording: true,
                    startDate: Date(),
                    waveformSamples: Array(repeating: 0.2, count: 16)
                )
                if ActivityAuthorizationInfo().areActivitiesEnabled {
                    do {
                        let content = ActivityContent(state: state, staleDate: nil)
                        let activity = try Activity.request(attributes: attrs, content: content, pushType: nil)
                        self.recordingActivity = activity
                        startWaveformUpdates()
                    } catch {
                        // Live Activity request failed; ignore gracefully
                    }
                }
            } catch {
                // Jika gagal mulai rekam (misal permission), tandai ditolak
                self.micPermissionDenied = true
            }
        }
    }
    
    @MainActor private func startWaveformUpdates() {
        waveformTimer?.invalidate()
        waveformTimer = Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { _ in
            Task { @MainActor in
                // Snapshot the activity and its startDate before any awaits to avoid cross-actor warnings
                guard let activity = recordingActivity else { return }
                let startDate = activity.content.state.startDate
                // Get current audio level from recorder (0...1)
                let level = recorder.currentLevel()
                // Build a 16-bar waveform around the current level with slight randomness for visual interest
                let base = max(0.05, min(1.0, level))
                var samples: [CGFloat] = []
                for i in 0..<16 {
                    // Shape across bars: center taller, edges smaller
                    let centerFactor = 1.0 - abs(CGFloat(i) - 7.5) / 7.5 // 0..1
                    let jitter = CGFloat.random(in: -0.08...0.08)
                    let value = max(0.05, min(1.0, base * (0.6 + 0.6 * centerFactor) + jitter))
                    samples.append(value)
                }
                let updated = Speech_to_text_WidgetAttributes.ContentState(
                    isRecording: true,
                    startDate: startDate,
                    waveformSamples: samples
                )
                let content = ActivityContent(state: updated, staleDate: nil)
                await activity.update(content)
            }
        }
    }
    
    private func togglePlayback(url: URL) {
        if isPlaying {
            player.stop()
            isPlaying = false
        } else {
            do {
                try player.play(url: url) {
                    // Callback saat selesai
                    DispatchQueue.main.async {
                        self.isPlaying = false
                    }
                }
                isPlaying = true
            } catch {
                // Jika gagal memutar, matikan status playing
                isPlaying = false
            }
        }
    }
    
    private func transcribe(url: URL) {
        transcript = "" // reset old field
        transcriber.transcribeFile(at: url, requiresOnDevice: useOnDeviceIfAvailable) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let text):
                    self.pendingTranscript = self.maybePostProcess(text)
                    self.editablePending = self.pendingTranscript
                    self.transcript = ""
                    // Removed automatic detectHealthData call here per instructions
                    // self.detectHealthData(in: self.pendingTranscript)
                case .failure:
                    self.transcript = "Gagal melakukan transkripsi. Pastikan format audio kompatibel."
                }
            }
        }
    }
    
    private func toggleLiveTranscribe() {
        if isLiveTranscribing {
            transcriber.stopLiveTranscription()
            isLiveTranscribing = false
        } else {
            liveTranscript = ""
            transcriber.startLiveTranscription(requiresOnDevice: useOnDeviceIfAvailable) { partial in
                DispatchQueue.main.async {
                    self.liveTranscript = self.maybePostProcess(partial)
                }
            } finalHandler: { finalText in
                DispatchQueue.main.async {
                    let final = self.maybePostProcess(finalText)
                    self.liveTranscript = final
                    self.pendingTranscript = final
                    self.editablePending = final
                    self.isLiveTranscribing = false
                    // Removed automatic detectHealthData call here per instructions
                    // self.detectHealthData(in: final)
                }
            } onError: { error in
                DispatchQueue.main.async {
                    self.isLiveTranscribing = false
                }
            }
            isLiveTranscribing = true
        }
    }
    
    private static func postProcess(text: String) -> String {
        // 0) Early return for empty
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return t }
        
        // 1) Normalize multiple spaces
        while t.contains("  ") { t = t.replacingOccurrences(of: "  ", with: " ") }
        
        // 2) Ensure a space after punctuation , . ? ! when followed by a letter/number
        let puncts = [",", ".", "?", "!"]
        for p in puncts {
            t = t.replacingOccurrences(of: "\(p)", with: "\(p) ")
            while t.contains("\(p)  ") { t = t.replacingOccurrences(of: "\(p)  ", with: "\(p) ") }
        }
        
        // 3) Split into sentences by .?! while keeping delimiters
        let enders = CharacterSet(charactersIn: ".?!")
        var sentences: [String] = []
        var current = ""
        for ch in t {
            current.append(ch)
            if String(ch).rangeOfCharacter(from: enders) != nil {
                sentences.append(current.trimmingCharacters(in: .whitespaces))
                current = ""
            }
        }
        if !current.trimmingCharacters(in: .whitespaces).isEmpty {
            sentences.append(current.trimmingCharacters(in: .whitespaces))
        }
        
        // 4) Capitalize each sentence's first letter and ensure ending punctuation
        let enderSet: Set<Character> = [".", "?", "!"]
        sentences = sentences.map { s in
            let trimmed = s.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return trimmed }
            var out = trimmed
            // Capitalize first letter
            out = out.prefix(1).uppercased() + out.dropFirst()
            // Ensure end punctuation
            if let last = out.last, !enderSet.contains(last) {
                out += "."
            }
            return out
        }
        
        // 5) Join sentences with single space
        var result = sentences.joined(separator: " ")
        
        // 6) Domain replacements (case-insensitive)
        let replacements: [String: String] = [
            "pt ": "PT ",
            "bpjs": "BPJS",
            "npwp": "NPWP"
        ]
        for (k, v) in replacements {
            result = result.replacingOccurrences(of: k, with: v, options: [.caseInsensitive])
        }
        
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func maybePostProcess(_ text: String) -> String {
        return autoPunctuation ? Self.postProcess(text: text) : text
    }
    
    private func savePendingToHistory() {
        let toSave = editablePending.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !toSave.isEmpty else { return }
        let item = TranscriptItem(id: UUID(), date: Date(), text: toSave, fileName: lastFileURL?.lastPathComponent)
        var history = TranscriptStore.load()
        history.insert(item, at: 0)
        TranscriptStore.save(history)
        pendingTranscript = ""
        editablePending = ""
    }
    
    private func clearHistory() {
        // This method is no longer used from HomeView UI, but kept for completeness.
        var history = TranscriptStore.load()
        history.removeAll()
        TranscriptStore.clear()
    }
    
    private func reRecord() {
        // Kosongkan hasil pending dan file terakhir agar pengguna merekam ulang
        pendingTranscript = ""
        editablePending = ""
        transcript = ""
        isRecording = false
        isPlaying = false
        lastFileURL = nil
    }
    
    private func detectHealthData(in text: String) {
        let lower = text.lowercased()
        // Patterns for keywords
        let sugarKeys = ["gula darah", "blood sugar", "blood glucose","gula"]
        let bpKeys = ["tekanan darah", "blood pressure", "tekanan","darah"]
        
        // Regex for a value right after keyword: captures number or number/number
        // We'll search the full text for keyword then look ahead for value.
        func findValue(after keyword: String) -> String? {
            guard let range = lower.range(of: keyword) else { return nil }
            let tail = lower[range.upperBound...]
            // Regex: optional non-digits then (\d{1,4}(?:/\d{1,4})?)
            let pattern = #"[^0-9]{0,10}(\d{1,4}(?:/\d{1,4})?)"#
            if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
                let tailStr = String(tail)
                let ns = tailStr as NSString
                let matches = regex.matches(in: tailStr, options: [], range: NSRange(location: 0, length: ns.length))
                if let m = matches.first, m.numberOfRanges >= 2 {
                    let val = ns.substring(with: m.range(at: 1))
                    return val
                }
            }
            return nil
        }
        
        for k in sugarKeys {
            if let v = findValue(after: k) {
                detectedType = .sugar
                detectedValue = v
                showDetectAlert = true
                return
            }
        }
        for k in bpKeys {
            if let v = findValue(after: k) {
                detectedType = .bp
                detectedValue = v
                showDetectAlert = true
                return
            }
        }
    }
    
    private func saveDetected() {
        guard let t = detectedType else { return }
        switch t {
        case .sugar:
            var arr = HealthDataStore.loadSugar()
            arr.insert(HealthDataItem(id: UUID(), date: Date(), value: detectedValue), at: 0)
            HealthDataStore.saveSugar(arr)
        case .bp:
            var arr = HealthDataStore.loadBP()
            arr.insert(HealthDataItem(id: UUID(), date: Date(), value: detectedValue), at: 0)
            HealthDataStore.saveBP(arr)
        }
        // reset
        detectedType = nil
        detectedValue = ""
    }
}

enum DetectedType: String { case sugar = "Gula Darah", bp = "Tekanan Darah" }

struct HistoryView: View {
    @State private var items: [TranscriptItem] = TranscriptStore.load()
    
    @State private var showDetectAlert = false
    @State private var detectedType: DetectedType? = nil
    @State private var detectedValue: String = ""
    
    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Riwayat Transkripsi")) {
                    if items.isEmpty {
                        Text("Belum ada riwayat").foregroundStyle(.secondary)
                    } else {
                        ForEach(items) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(item.dateFormatted).font(.caption).foregroundStyle(.secondary)
                                    Spacer()
                                    if let name = item.fileName { Text(name).font(.caption2).foregroundStyle(.secondary) }
                                }
                                Text(item.text).font(.body).lineLimit(4)
                                HStack {
                                    Spacer()
                                    Button {
                                        if let (t, val) = detectHealth(in: item.text) {
                                            detectedType = t
                                            detectedValue = val
                                            showDetectAlert = true
                                        } else {
                                            // No match: show a gentle info alert
                                            detectedType = nil
                                            detectedValue = ""
                                            showDetectAlert = true
                                        }
                                    } label: {
                                        Label("Deteksi & Simpan ke Data", systemImage: "stethoscope")
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { idx in
                            items.remove(atOffsets: idx)
                            TranscriptStore.save(items)
                        }
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if !items.isEmpty {
                        Button(role: .destructive) {
                            items.removeAll()
                            TranscriptStore.clear()
                        } label: {
                            Label("Hapus Semua", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("Histori")
        }
        .onAppear {
            items = TranscriptStore.load()
        }
        .alert("Deteksi Data", isPresented: $showDetectAlert, actions: {
            Button("Tutup", role: detectedType == nil ? .cancel : .none) {}
            if let _ = detectedType {
                Button("Simpan") { saveDetectedFromHistory() }
                Button("Batal", role: .cancel) {}
            }
        }, message: {
            if let t = detectedType {
                Text("Deteksi \(t.rawValue): \(detectedValue). Simpan ke Data?")
            } else {
                Text("Tidak ditemukan pola gula darah atau tekanan darah pada teks ini.")
            }
        })
    }
    
    private func detectHealth(in text: String) -> (DetectedType, String)? {
        let lower = text.lowercased()
        let sugarKeys = ["gula darah", "blood sugar", "blood glucose"]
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
    
    private func saveDetectedFromHistory() {
        guard let t = detectedType else { return }
        switch t {
        case .sugar:
            var arr = HealthDataStore.loadSugar()
            arr.insert(HealthDataItem(id: UUID(), date: Date(), value: detectedValue), at: 0)
            HealthDataStore.saveSugar(arr)
        case .bp:
            var arr = HealthDataStore.loadBP()
            arr.insert(HealthDataItem(id: UUID(), date: Date(), value: detectedValue), at: 0)
            HealthDataStore.saveBP(arr)
        }
        detectedType = nil
        detectedValue = ""
    }
}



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

final class AudioRecorder {
    private var audioRecorder: AVAudioRecorder?
    
    func startRecording() throws -> URL {
        // Siapkan session
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)
        
        // Lokasi file di Documents
        let fileURL = try makeNewRecordingURL()
        
        // Pengaturan format rekaman WAV 16kHz mono
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 16_000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false
        ]
        
        let recorder = try AVAudioRecorder(url: fileURL, settings: settings)
        recorder.isMeteringEnabled = true
        recorder.prepareToRecord()
        recorder.record()
        self.audioRecorder = recorder
        return fileURL
    }
    
    func stopRecording() -> URL? {
        guard let recorder = audioRecorder else { return nil }
        recorder.stop()
        let url = recorder.url
        self.audioRecorder = nil
        return url
    }
    
    func currentLevel() -> CGFloat {
        guard let recorder = audioRecorder else { return 0.0 }
        recorder.updateMeters()
        // Use averagePower for channel 0; range is roughly -160 (silence) to 0 dB (max)
        let dB = recorder.averagePower(forChannel: 0)
        // Map dB to 0...1 using a simple curve
        let minDb: Float = -60.0
        let clipped = max(dB, minDb)
        let level = (clipped - minDb) / (-minDb) // 0..1 linear
        // Apply slight emphasis curve for better visual dynamics
        return CGFloat(pow(Double(level), 1.5))
    }
    
    private func makeNewRecordingURL() throws -> URL {
        let fm = FileManager.default
        let docs = try fm.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let filename = "Recording_\(formatter.string(from: Date())).wav"
        return docs.appendingPathComponent(filename)
    }
}

final class AudioPlayer: NSObject, AVAudioPlayerDelegate {
    private var audioPlayer: AVAudioPlayer?
    private var completion: (() -> Void)?
    
    func play(url: URL, completion: @escaping () -> Void) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: [.duckOthers])
        try session.setActive(true)
        
        let player = try AVAudioPlayer(contentsOf: url)
        player.delegate = self
        player.prepareToPlay()
        player.play()
        self.audioPlayer = player
        self.completion = completion
    }
    
    func stop() {
        audioPlayer?.stop()
        audioPlayer = nil
        completion = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
    
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        completion?()
        completion = nil
        audioPlayer = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

final class SpeechTranscriber {
    private let recognizer: SFSpeechRecognizer? = SFSpeechRecognizer(locale: Locale(identifier: "id-ID"))
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    
    func transcribeFile(at url: URL, requiresOnDevice: Bool, completion: @escaping (Result<String, Error>) -> Void) {
        guard let recognizer = recognizer, recognizer.isAvailable else {
            completion(.failure(NSError(domain: "Speech", code: -1, userInfo: [NSLocalizedDescriptionKey: "Recognizer tidak tersedia"])))
            return
        }
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.requiresOnDeviceRecognition = requiresOnDevice
        request.shouldReportPartialResults = false
        recognizer.recognitionTask(with: request) { result, error in
            if let error = error { completion(.failure(error)); return }
            if let result = result, result.isFinal {
                completion(.success(result.bestTranscription.formattedString))
            }
        }
    }
    
    func startLiveTranscription(requiresOnDevice: Bool,
                                partialHandler: @escaping (String) -> Void,
                                finalHandler: @escaping (String) -> Void,
                                onError: @escaping (Error) -> Void) {
        do {
            try startAudioSession()
            recognitionTask?.cancel()
            recognitionTask = nil
            
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.requiresOnDeviceRecognition = requiresOnDevice
            self.recognitionRequest = request
            
            guard let recognizer = recognizer, recognizer.isAvailable else {
                throw NSError(domain: "Speech", code: -1, userInfo: [NSLocalizedDescriptionKey: "Recognizer tidak tersedia"])
            }
            
            let inputNode = audioEngine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
                request.append(buffer)
            }
            
            audioEngine.prepare()
            try audioEngine.start()
            
            recognitionTask = recognizer.recognitionTask(with: request) { result, error in
                if let error = error {
                    onError(error)
                    self.stopLiveTranscription()
                    return
                }
                if let result = result {
                    let text = result.bestTranscription.formattedString
                    if result.isFinal {
                        finalHandler(text)
                        self.stopLiveTranscription()
                    } else {
                        partialHandler(text)
                    }
                }
            }
        } catch {
            onError(error)
            stopLiveTranscription()
        }
    }
    
    func stopLiveTranscription() {
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionTask = nil
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest = nil
    }
    
    private func startAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)
    }
}

struct DataView: View {
    @State private var sugar: [HealthDataItem] = HealthDataStore.loadSugar()
    @State private var bp: [HealthDataItem] = HealthDataStore.loadBP()
    
    var body: some View {
        NavigationStack {
            List {
                Section("Gula Darah") {
                    if sugar.isEmpty { Text("Belum ada data").foregroundStyle(.secondary) }
                    ForEach(sugar) { item in
                        HStack {
                            Text(item.value).font(.body)
                            Spacer()
                            Text(Self.format(item.date)).font(.caption).foregroundStyle(.secondary)
                        }
                    }.onDelete { idx in
                        sugar.remove(atOffsets: idx)
                        HealthDataStore.saveSugar(sugar)
                    }
                }
                Section("Tekanan Darah") {
                    if bp.isEmpty { Text("Belum ada data").foregroundStyle(.secondary) }
                    ForEach(bp) { item in
                        HStack {
                            Text(item.value).font(.body)
                            Spacer()
                            Text(Self.format(item.date)).font(.caption).foregroundStyle(.secondary)
                        }
                    }.onDelete { idx in
                        bp.remove(atOffsets: idx)
                        HealthDataStore.saveBP(bp)
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if !sugar.isEmpty || !bp.isEmpty {
                        Button(role: .destructive) {
                            sugar.removeAll(); bp.removeAll();
                            HealthDataStore.clearAll()
                        } label: { Label("Hapus Semua", systemImage: "trash") }
                    }
                }
            }
            .navigationTitle("Data")
        }
        .onAppear {
            sugar = HealthDataStore.loadSugar()
            bp = HealthDataStore.loadBP()
        }
    }
    
    private static func format(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: date)
    }
}

extension Notification.Name {
    static let stopRecordingNotification = Notification.Name("stopRecordingNotification")
}

#Preview {
    ContentView()
}
