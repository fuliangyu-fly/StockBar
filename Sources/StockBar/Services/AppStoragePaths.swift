import Foundation

enum AppStoragePaths {
    static var baseDirectory: URL {
        if let installed = installedDataDirectory(), ensureDirectory(installed) {
            return installed
        }
        return applicationSupportDirectory
    }

    static var reportsDirectory: URL {
        let url = baseDirectory.appendingPathComponent("Reports", isDirectory: true)
        _ = ensureDirectory(url)
        return url
    }

    static var researchDirectory: URL {
        let url = baseDirectory.appendingPathComponent("Research", isDirectory: true)
        _ = ensureDirectory(url)
        return url
    }

    static var applicationSupportDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let url = appSupport.appendingPathComponent("StockBar", isDirectory: true)
        _ = ensureDirectory(url)
        return url
    }

    private static func installedDataDirectory() -> URL? {
        guard let bundleURL = Bundle.main.bundleURL as URL? else { return nil }
        let parent = bundleURL.deletingLastPathComponent()
        let sourcePath = sourceRootDirectory()?.standardizedFileURL.path
        let parentPath = parent.standardizedFileURL.path
        guard !FileManager.default.fileExists(atPath: parent.appendingPathComponent("Package.swift").path) else { return nil }
        guard parentPath != sourcePath else { return nil }
        guard !parentPath.contains("/.build/") else { return nil }
        return parent.appendingPathComponent("StockBarData", isDirectory: true)
    }

    private static func sourceRootDirectory() -> URL? {
        if let packageRoot = Bundle.module.bundleURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .standardizedFileURL as URL?,
           FileManager.default.fileExists(atPath: packageRoot.appendingPathComponent("Package.swift").path) {
            return packageRoot
        }
        return nil
    }

    private static func ensureDirectory(_ url: URL) -> Bool {
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return true
        } catch {
            return false
        }
    }
}
