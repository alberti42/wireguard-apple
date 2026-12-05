// SPDX-License-Identifier: MIT
// Copyright © 2018-2023 WireGuard LLC. All Rights Reserved.

import Foundation

public class LogViewHelper {
    /* One ring-buffer log file. On macOS the app reads two: its own, and the
     * one the system extension writes as root, which it may only read. A file
     * that does not exist yet is opened at a later fetch. */
    class Source {
        let path: String
        let readOnly: Bool
        var log: OpaquePointer?
        var cursor: UInt32 = UINT32_MAX

        init(path: String, readOnly: Bool) {
            self.path = path
            self.readOnly = readOnly
            openIfNeeded()
        }

        func openIfNeeded() {
            guard log == nil else { return }
            log = readOnly ? open_log_readonly(path) : open_log(path)
        }

        deinit {
            if let log = log {
                close_log(log)
            }
        }
    }

    let sources: [Source]
    static let formatOptions: ISO8601DateFormatter.Options = [
        .withYear, .withMonth, .withDay, .withTime,
        .withDashSeparatorInDate, .withColonSeparatorInTime, .withSpaceBetweenDateAndTime,
        .withFractionalSeconds
    ]

    struct LogEntry {
        let timestamp: String
        let message: String
        var timeNs: UInt64 = 0

        func text() -> String {
            return timestamp + " " + message
        }
    }

    class LogEntries {
        var entries: [LogEntry] = []
    }

    convenience init?(logFilePath: String?) {
        guard let logFilePath = logFilePath else { return nil }
        self.init(logFilePaths: [logFilePath], readOnlyLogFilePaths: [])
        if sources[0].log == nil { return nil }
    }

    init(logFilePaths: [String], readOnlyLogFilePaths: [String]) {
        sources = logFilePaths.map { Source(path: $0, readOnly: false) }
            + readOnlyLogFilePaths.map { Source(path: $0, readOnly: true) }
    }

    func fetchLogEntriesSinceLastFetch(completion: @escaping ([LogViewHelper.LogEntry]) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            var logEntries = LogEntries()
            for source in self.sources {
                source.openIfNeeded()
                guard let log = source.log else { continue }
                source.cursor = view_lines_from_cursor(log, source.cursor, &logEntries) { cStr, timestamp, ctx in
                    let message = cStr != nil ? String(cString: cStr!) : ""
                    let date = Date(timeIntervalSince1970: Double(timestamp) / 1000000000)
                    let dateString = ISO8601DateFormatter.string(from: date, timeZone: TimeZone.current, formatOptions: LogViewHelper.formatOptions)
                    if let logEntries = ctx?.bindMemory(to: LogEntries.self, capacity: 1) {
                        logEntries.pointee.entries.append(LogEntry(timestamp: dateString, message: message, timeNs: timestamp))
                    }
                }
            }
            let entries = self.sources.count > 1 ? logEntries.entries.sorted { $0.timeNs < $1.timeNs } : logEntries.entries
            DispatchQueue.main.async {
                completion(entries)
            }
        }
    }
}
