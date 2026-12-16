//
//  MemoryStorage.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//
import Foundation

package final class MemoryStorage: PersistentStorage {
    var storage: [String: Data] = [:]

    package init() {}

    package func set<T: StorableItem>(_ value: T, forKey key: String) throws {
        storage[key] = try value.toData()
    }

    package func load<T: StorableItem>(key: String) throws -> T? {
        guard let data = storage[key] else { return nil }
        return try T.fromData(data)
    }

    package func remove(key: String) throws {
        storage.removeValue(forKey: key)
    }
}
