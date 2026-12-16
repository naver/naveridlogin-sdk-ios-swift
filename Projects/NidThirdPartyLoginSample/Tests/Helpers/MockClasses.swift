//
//  MockClasses.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
@testable import NidLogin

final class InMemoryUserStateRepository: UserStateRepository {
    private let storage = MemoryStorage()

    func isFirstLaunch() -> Bool {
        let flag: Bool? = try? storage.load(key: "isInstalledBeforeFlag")
        return flag == nil
    }

    func setIsNotFirstLaunch() {
        try? storage.set(true, forKey: "isInstalledBeforeFlag")
    }

    func didRemoveLegacyRefreshToken() -> Bool {
        let flag: Bool? = try? storage.load(key: "didRemoveLegacyRefreshTokenFlag")
        return flag != nil
    }

    func setDidRemoveLegacyRefreshToken() {
        try? storage.set(true, forKey: "didRemoveLegacyRefreshTokenFlag")
    }
}

struct FixedStateGenerator: StateGenerator {
    static let value = "stateValue"

    func generate() -> String { Self.value }
}
