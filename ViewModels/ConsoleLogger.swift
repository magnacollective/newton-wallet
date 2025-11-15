//
//  ConsoleLogger.swift
//  NewtonWallet
//
//  Centralized logging system for debugging without Xcode
//

import Foundation
import SwiftUI

class ConsoleLogger: ObservableObject {
    @Published var logs: [LogEntry] = []
    @Published var isEnabled = true

    private let maxLogs = 1000 // Keep last 1000 logs
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()

    struct LogEntry: Identifiable {
        let id = UUID()
        let timestamp: Date
        let level: LogLevel
        let message: String
        let source: String

        enum LogLevel: String, CaseIterable {
            case debug = "DEBUG"
            case info = "INFO"
            case warning = "WARNING"
            case error = "ERROR"
            case success = "SUCCESS"

            var icon: String {
                switch self {
                case .debug: return "ant.fill"
                case .info: return "info.circle.fill"
                case .warning: return "exclamationmark.triangle.fill"
                case .error: return "xmark.circle.fill"
                case .success: return "checkmark.circle.fill"
                }
            }

            var color: Color {
                switch self {
                case .debug: return .gray
                case .info: return .blue
                case .warning: return .orange
                case .error: return .red
                case .success: return .green
                }
            }
        }
    }

    // MARK: - Public Methods

    func log(_ message: String, level: LogEntry.LogLevel = .info, source: String = "") {
        guard isEnabled else { return }

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            let entry = LogEntry(
                timestamp: Date(),
                level: level,
                message: message,
                source: source
            )

            self.logs.append(entry)

            // Trim logs if exceeded max
            if self.logs.count > self.maxLogs {
                self.logs.removeFirst(self.logs.count - self.maxLogs)
            }

            // Also print to console for Xcode debugging
            let timestamp = self.dateFormatter.string(from: entry.timestamp)
            let sourcePrefix = source.isEmpty ? "" : "[\(source)] "
            print("[\(timestamp)] [\(level.rawValue)] \(sourcePrefix)\(message)")
        }
    }

    func debug(_ message: String, source: String = "") {
        log(message, level: .debug, source: source)
    }

    func info(_ message: String, source: String = "") {
        log(message, level: .info, source: source)
    }

    func warning(_ message: String, source: String = "") {
        log(message, level: .warning, source: source)
    }

    func error(_ message: String, source: String = "") {
        log(message, level: .error, source: source)
    }

    func success(_ message: String, source: String = "") {
        log(message, level: .success, source: source)
    }

    func clear() {
        DispatchQueue.main.async { [weak self] in
            self?.logs.removeAll()
            self?.log("Console cleared", level: .info, source: "Console")
        }
    }

    func exportLogs() -> String {
        logs.map { entry in
            let timestamp = dateFormatter.string(from: entry.timestamp)
            let sourcePrefix = entry.source.isEmpty ? "" : "[\(entry.source)] "
            return "[\(timestamp)] [\(entry.level.rawValue)] \(sourcePrefix)\(entry.message)"
        }.joined(separator: "\n")
    }

    func saveLogs() {
        let logsText = exportLogs()
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "newton-wallet-logs-\(Int(Date().timeIntervalSince1970)).txt"

        panel.begin { response in
            if response == .OK, let url = panel.url {
                try? logsText.write(to: url, atomically: true, encoding: .utf8)
            }
        }
    }
}
