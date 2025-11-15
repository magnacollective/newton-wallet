//
//  UpdateManager.swift
//  NewtonWallet
//
//  Handles checking for app updates from GitHub releases
//

import Foundation
import SwiftUI

class UpdateManager: ObservableObject {
    @Published var isCheckingForUpdates = false
    @Published var updateAvailable = false
    @Published var latestVersion = ""
    @Published var currentVersion = ""
    @Published var downloadURL = ""
    @Published var releaseNotes = ""
    @Published var showUpdateAlert = false
    @Published var errorMessage = ""

    private let githubRepo = "magnacollective/newton-wallet"
    private let checkInterval: TimeInterval = 86400 // 24 hours

    init() {
        self.currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    // MARK: - Public Methods

    /// Check for updates from GitHub releases
    func checkForUpdates(manual: Bool = false) {
        guard !isCheckingForUpdates else { return }

        isCheckingForUpdates = true
        errorMessage = ""

        let urlString = "https://api.github.com/repos/\(githubRepo)/releases/latest"
        guard let url = URL(string: urlString) else {
            handleError("Invalid GitHub URL")
            return
        }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                self?.isCheckingForUpdates = false

                if let error = error {
                    self?.handleError("Network error: \(error.localizedDescription)")
                    return
                }

                guard let data = data else {
                    self?.handleError("No data received")
                    return
                }

                self?.parseReleaseData(data, manual: manual)
            }
        }.resume()
    }

    /// Open download page in browser
    func downloadUpdate() {
        if let url = URL(string: downloadURL) {
            NSWorkspace.shared.open(url)
        }
    }

    /// Open releases page
    func openReleasesPage() {
        if let url = URL(string: "https://github.com/\(githubRepo)/releases") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Private Methods

    private func parseReleaseData(_ data: Data, manual: Bool) {
        do {
            let decoder = JSONDecoder()
            let release = try decoder.decode(GitHubRelease.self, from: data)

            latestVersion = release.tagName.replacingOccurrences(of: "v", with: "")
            releaseNotes = release.body

            // Find DMG asset
            if let dmgAsset = release.assets.first(where: { $0.name.hasSuffix(".dmg") }) {
                downloadURL = dmgAsset.browserDownloadURL
            } else {
                downloadURL = release.htmlURL
            }

            // Compare versions
            if isNewerVersion(latestVersion, than: currentVersion) {
                updateAvailable = true
                showUpdateAlert = true
                saveLastCheckDate()
            } else if manual {
                // Show "up to date" message only for manual checks
                errorMessage = "You're running the latest version!"
            }

        } catch {
            handleError("Failed to parse update info: \(error.localizedDescription)")
        }
    }

    private func isNewerVersion(_ new: String, than current: String) -> Bool {
        let newParts = new.split(separator: ".").compactMap { Int($0) }
        let currentParts = current.split(separator: ".").compactMap { Int($0) }

        for i in 0..<max(newParts.count, currentParts.count) {
            let newPart = i < newParts.count ? newParts[i] : 0
            let currentPart = i < currentParts.count ? currentParts[i] : 0

            if newPart > currentPart {
                return true
            } else if newPart < currentPart {
                return false
            }
        }

        return false
    }

    private func handleError(_ message: String) {
        errorMessage = message
        print("UpdateManager error: \(message)")
    }

    private func saveLastCheckDate() {
        UserDefaults.standard.set(Date(), forKey: "lastUpdateCheck")
    }

    private func shouldCheckForUpdates() -> Bool {
        guard let lastCheck = UserDefaults.standard.object(forKey: "lastUpdateCheck") as? Date else {
            return true
        }
        return Date().timeIntervalSince(lastCheck) > checkInterval
    }
}

// MARK: - GitHub API Models

struct GitHubRelease: Codable {
    let tagName: String
    let name: String
    let body: String
    let htmlURL: String
    let assets: [GitHubAsset]
    let publishedAt: String

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case name
        case body
        case htmlURL = "html_url"
        case assets
        case publishedAt = "published_at"
    }
}

struct GitHubAsset: Codable {
    let name: String
    let browserDownloadURL: String
    let size: Int

    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadURL = "browser_download_url"
        case size
    }
}
