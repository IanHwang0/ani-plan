import Foundation

/// "Open at login" starts on: the first time ani-plan runs from an Applications folder, it adds
/// itself to the login items once. After that the user's choice stands, whether made in ani-plan
/// or in System Settings. A copy run from Downloads, from a build folder or from a translocated
/// path is left alone, so test copies never add themselves.
public enum LoginItemDefault {
    public static let appliedKey = "openAtLoginDefaultApplied"

    public static func shouldApply(alreadyApplied: Bool, bundlePath: String, homeDirectory: String) -> Bool {
        guard !alreadyApplied, bundlePath.hasSuffix(".app") else { return false }
        let home = homeDirectory.hasSuffix("/") ? String(homeDirectory.dropLast()) : homeDirectory
        return bundlePath.hasPrefix("/Applications/") || bundlePath.hasPrefix(home + "/Applications/")
    }
}
