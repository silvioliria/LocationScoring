import Foundation

/// Debug-only logging. In Release builds nothing is printed.
enum DebugLog {
    static func log(_ message: String) {
        guard AppConfig.isDebugMode else { return }
        print(message)
    }

    static func log(_ items: Any..., separator: String = " ", terminator: String = "\n") {
        guard AppConfig.isDebugMode else { return }
        print(items.map { "\($0)" }.joined(separator: separator), terminator: terminator)
    }
}
