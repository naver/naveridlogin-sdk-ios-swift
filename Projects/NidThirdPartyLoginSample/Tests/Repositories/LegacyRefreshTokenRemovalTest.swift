//
//  LegacyRefreshTokenRemovalTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Testing
@testable import NidLogin
@testable import NidCore
import Foundation

struct LegacyRefreshTokenRemovalTest {
    private static let clientId = "legacyClientId"
    private static let legacyRefreshTokenKey = "\(clientId).nidRefreshTokenKey"
    private static let accessTokenKey = "\(clientId).nidAccessTokenKey"

    private func makeStorageWithLegacyRefreshToken() throws -> MemoryStorage {
        let storage = MemoryStorage()
        try storage.set(true, forKey: Self.legacyRefreshTokenKey)
        try storage.set(
            AccessToken(expiresIn: 100, tokenString: "mockAccessTokenString"),
            forKey: Self.accessTokenKey
        )
        return storage
    }

    @Test("업그레이드 기기에 남은 이전 버전의 RefreshToken 항목을 지우면서 AT는 건드리지 않는지 확인")
    func removesLegacyRefreshTokenOnUpgrade() throws {
        let storage = try makeStorageWithLegacyRefreshToken()
        let repository = DefaultTokenRepository(
            dataSource: storage,
            userStateRepository: InMemoryUserStateRepository()
        )
        repository.setIsFirstLaunch(to: false)

        #expect(repository.accessToken(for: Self.clientId)?.tokenString == "mockAccessTokenString")
        #expect(storage.storage[Self.legacyRefreshTokenKey] == nil)
    }

    @Test("첫 실행 정리에서 이전 버전의 RefreshToken 항목도 함께 지워지는지 확인")
    func removesLegacyRefreshTokenOnFirstLaunch() throws {
        let storage = try makeStorageWithLegacyRefreshToken()
        let userStateRepository = InMemoryUserStateRepository()
        let repository = DefaultTokenRepository(
            dataSource: storage,
            userStateRepository: userStateRepository
)

        #expect(repository.accessToken(for: Self.clientId) == nil)
        #expect(storage.storage[Self.legacyRefreshTokenKey] == nil)
        #expect(userStateRepository.didRemoveLegacyRefreshToken())
    }

    @Test("한 번 지운 뒤에는 다음 실행에서 다시 삭제를 시도하지 않는지 확인")
    func removesLegacyRefreshTokenOnlyOnce() throws {
        let storage = try makeStorageWithLegacyRefreshToken()
        let userStateRepository = InMemoryUserStateRepository()

        let firstLaunch = DefaultTokenRepository(dataSource: storage, userStateRepository: userStateRepository)
        firstLaunch.setIsFirstLaunch(to: false)
        _ = firstLaunch.accessToken(for: Self.clientId)
        try #require(storage.storage[Self.legacyRefreshTokenKey] == nil)

        try storage.set(true, forKey: Self.legacyRefreshTokenKey)
        let secondLaunch = DefaultTokenRepository(dataSource: storage, userStateRepository: userStateRepository)
        secondLaunch.setIsFirstLaunch(to: false)
        _ = secondLaunch.accessToken(for: Self.clientId)

        #expect(storage.storage[Self.legacyRefreshTokenKey] != nil)
    }

    @Test("삭제에 실패하면 기록을 남기지 않아 다음 실행에서 다시 시도하는지 확인")
    func retriesWhenRemovalFails() throws {
        let keychainStorage = FakeKeychainStorage()
        keychainStorage.currentState = .notWorking
        let userStateRepository = InMemoryUserStateRepository()

        let repository = DefaultTokenRepository(dataSource: keychainStorage, userStateRepository: userStateRepository)
        repository.setIsFirstLaunch(to: false)
        _ = repository.accessToken(for: Self.clientId)

        #expect(userStateRepository.didRemoveLegacyRefreshToken() == false)
    }
}
