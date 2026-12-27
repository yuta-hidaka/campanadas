import Foundation

public func localized(_ key: String) -> String {
  Bundle.module.localizedString(forKey: key, value: nil, table: nil)
}
