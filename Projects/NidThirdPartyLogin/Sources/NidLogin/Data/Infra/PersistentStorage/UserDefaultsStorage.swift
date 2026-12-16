//
//  UserDefaultsStorage.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation

final class UserDefaultsStorage: PersistentStorage {
    let defaults: UserDefaults

    init() {
        self.defaults = UserDefaults.standard
    }

    func set<T>(_ value: T, forKey key: String) throws where T: StorableItem {
        defaults[key] = value
    }

    func load<T>(key: String) throws -> T? where T: StorableItem {
        return defaults[key]
    }

    func remove(key: String) throws {
        defaults.removeObject(forKey: key)
    }
}

extension UserDefaults {
    subscript<T: StorableItem>(key: String) -> T? {
        get { value(forKey: key) as? T }
        set { set(newValue, forKey: key) }
    }
}
