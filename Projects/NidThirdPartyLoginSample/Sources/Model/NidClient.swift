//
//  NidClient.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import NidThirdPartyLogin

struct LoginOptions {
    let scopes: Set<NidScope>
    let nonce: String?
}

/// 콜백 기반 SDK(`NidOAuth.shared`)를 async 로 감싼다.
@MainActor
final class NidClient {
    nonisolated init() {}

    private var oauth: NidOAuth { .shared }

    /// 마지막 로그인이 남긴 ID Token 원문. SDK 는 저장하지 않으므로 여기서 들고 있는다.
    private(set) var idTokenRawValue: String?

    var accessToken: AccessToken? { oauth.accessToken }

    func setLoginBehavior(_ behavior: LoginBehavior) {
        oauth.setLoginBehavior(behavior)
    }

    func login(options: LoginOptions) async throws {
        try await authorize(options) { oauth.requestLogin(scopes: $0, nonce: $1, callback: $2) }
    }

    func reprompt(options: LoginOptions) async throws {
        try await authorize(options) { oauth.repromptPermissions(scopes: $0, nonce: $1, callback: $2) }
    }

    func reauthenticate(options: LoginOptions) async throws {
        try await authorize(options) { oauth.reauthenticate(scopes: $0, nonce: $1, callback: $2) }
    }

    /// 세 인가 API 가 scopes·nonce·콜백만 받아서 continuation 변환을 한곳에 모은다.
    private func authorize(
        _ options: LoginOptions,
        using request: (Set<NidScope>, String?, @escaping NidOAuth.LoginResultCompletion) -> Void
    ) async throws {
        let result: LoginResult = try await withCheckedThrowingContinuation { continuation in
            request(options.scopes, options.nonce) { continuation.resume(with: $0) }
        }
        idTokenRawValue = result.idToken?.rawValue
    }

    func verifyAccessToken(_ token: String) async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            oauth.verifyAccessToken(token) { continuation.resume(with: $0) }
        }
    }

    func userProfile(accessToken token: String) async throws -> [String: String] {
        try await withCheckedThrowingContinuation { continuation in
            oauth.getUserProfile(accessToken: token) { continuation.resume(with: $0) }
        }
    }

    func logout() {
        oauth.logout()
        idTokenRawValue = nil
    }

    func disconnect() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            oauth.disconnect { continuation.resume(with: $0) }
        }
        idTokenRawValue = nil
    }
}
