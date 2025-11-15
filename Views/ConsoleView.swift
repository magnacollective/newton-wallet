//
//  ConsoleView.swift
//  NewtonWallet
//
//  Debug console for viewing logs without Xcode
//

import SwiftUI

struct ConsoleView: View {
    @EnvironmentObject var consoleLogger: ConsoleLogger
    @State private var filterLevel: ConsoleLogger.LogEntry.LogLevel? = nil
    @State private var searchText = ""
    @State private var autoScroll = true

    var filteredLogs: [ConsoleLogger.LogEntry] {
        var filtered = consoleLogger.logs

        // Filter by level
        if let level = filterLevel {
            filtered = filtered.filter { $0.level == level }
        }

        // Filter by search text
        if !searchText.isEmpty {
            filtered = filtered.filter {
                $0.message.localizedCaseInsensitiveContains(searchText) ||
                $0.source.localizedCaseInsensitiveContains(searchText)
            }
        }

        return filtered
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView

            Divider()

            // Filter bar
            filterBar

            Divider()

            // Logs list
            if filteredLogs.isEmpty {
                emptyState
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            ForEach(filteredLogs) { entry in
                                LogRow(entry: entry)
                                    .id(entry.id)
                                Divider()
                            }
                        }
                    }
                    .onChange(of: consoleLogger.logs.count) { _, _ in
                        if autoScroll, let lastLog = filteredLogs.last {
                            withAnimation {
                                proxy.scrollTo(lastLog.id, anchor: .bottom)
                            }
                        }
                    }
                }
            }

            // Footer
            footerView
        }
        .background(Color(nsColor: .textBackgroundColor))
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                .resizable()
                .scaledToFit()
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text("CONSOLE")
                    .font(NewtonTypography.display(NewtonTypography.title3, weight: .black))
                    .foregroundStyle(NewtonColors.primaryGradient)
                    .tracking(1)

                Text("\(filteredLogs.count) logs")
                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .regular))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Auto-scroll toggle
            Toggle(isOn: $autoScroll) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.down.to.line")
                    Text("Auto-scroll")
                }
                .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .medium))
            }
            .toggleStyle(.switch)

            // Clear button
            Button {
                consoleLogger.clear()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "trash.fill")
                    Text("Clear")
                }
                .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(NewtonColors.danger, in: RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)

            // Export button
            Button {
                consoleLogger.saveLogs()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "square.and.arrow.up.fill")
                    Text("Export")
                }
                .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(NewtonColors.primary, in: RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(.ultraThinMaterial)
    }

    // MARK: - Filter Bar

    private var filterBar: some View {
        HStack(spacing: 12) {
            // Search field
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)

                TextField("Search logs...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .regular))

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
            .frame(width: 250)

            // Level filter buttons
            HStack(spacing: 6) {
                ForEach(ConsoleLogger.LogEntry.LogLevel.allCases, id: \.self) { level in
                    Button {
                        if filterLevel == level {
                            filterLevel = nil
                        } else {
                            filterLevel = level
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: level.icon)
                            Text(level.rawValue)
                        }
                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .semibold))
                        .foregroundStyle(filterLevel == level ? .white : level.color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            filterLevel == level ? level.color : level.color.opacity(0.1),
                            in: RoundedRectangle(cornerRadius: 4)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "text.alignleft")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)

            Text(searchText.isEmpty && filterLevel == nil ? "No logs yet" : "No matching logs")
                .font(NewtonTypography.custom(NewtonTypography.headline, weight: .semibold))
                .foregroundStyle(.secondary)

            if !searchText.isEmpty || filterLevel != nil {
                Button("Clear Filters") {
                    searchText = ""
                    filterLevel = nil
                }
                .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Footer

    private var footerView: some View {
        HStack {
            HStack(spacing: 6) {
                Circle()
                    .fill(consoleLogger.isEnabled ? Color.green : Color.gray)
                    .frame(width: 8, height: 8)

                Text(consoleLogger.isEnabled ? "Logging enabled" : "Logging disabled")
                    .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .regular))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("Total: \(consoleLogger.logs.count) logs")
                .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .regular))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Log Row

struct LogRow: View {
    let entry: ConsoleLogger.LogEntry

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Timestamp
            Text(dateFormatter.string(from: entry.timestamp))
                .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .regular))
                .foregroundStyle(.secondary)
                .frame(width: 80, alignment: .leading)

            // Level icon
            Image(systemName: entry.level.icon)
                .font(.caption)
                .foregroundStyle(entry.level.color)
                .frame(width: 16)

            // Level badge
            Text(entry.level.rawValue)
                .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .bold))
                .foregroundStyle(entry.level.color)
                .frame(width: 70, alignment: .leading)

            // Source
            if !entry.source.isEmpty {
                Text("[\(entry.source)]")
                    .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 100, alignment: .leading)
            }

            // Message
            Text(entry.message)
                .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .regular))
                .foregroundStyle(.primary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
        .background(
            entry.level == .error ? entry.level.color.opacity(0.05) :
            entry.level == .warning ? entry.level.color.opacity(0.03) :
            Color.clear
        )
    }
}
