//
//  WebLoginOIDCTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import Testing
import UIKit
@testable import NidCore
@testable import NidLogin

private final class CapturingWebAuthCodeRepository: WebAuthorizationCodeRepository {
    private(set) var scope: String?
    private(set) var nonce: String?

    func requestAuthCode(
        clientId: String,
        urlScheme: String,
        state: String,
        codeChallenge: String,
        scope: String,
        nonce: String?,
        authType: AuthType,
        presentingViewController: UIViewController?,
        callback: @escaping (Result<(authCode: String, state: String), NidError>) -> Void
    ) {
        self.scope = scope
        self.nonce = nonce
    }
}

private struct NoopLoginResultRepository: LoginResultRepository {
    func requestAccessToken(
        clientId: String,
        authCode: String,
        codeVerifier: String,
        redirectURI: String,
        callback: @escaping (Result<LoginResult, NidError>) -> Void
    ) {}

    func revokeOAuthConnection(
        clientId: String,
        accessToken: String,
        callback: @escaping (Result<Void, NidError>) -> Void
    ) {}
}

private struct NoopTokenRepository: TokenRepository {
    func accessToken(for: String) -> AccessToken? { nil }
    func updateAccessToken(forKey: String, _ accessToken: AccessToken) throws {}
    func removeToken(forKey: String) throws {}
}

struct WebLoginOIDCTest {
    private static func login(
        scopes: Set<NidScope>,
        nonce: String? = nil
    ) -> CapturingWebAuthCodeRepository {
        let repository = CapturingWebAuthCodeRepository()
        let performWebLogin = PerformWebLogin(
            authorizationCodeRepository: repository,
            issueAccessToken: IssueAccessToken(loginResultRepository: NoopLoginResultRepository(), tokenRepository: NoopTokenRepository()),
            stateGenerator: DefaultStateGenerator(),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator()
        )

        performWebLogin.createAndExecuteProcess(
            requestValue: LoginRequestValue(
                clientId: "clientId",
                callbackMethod: .urlScheme("urlscheme"),
                appName: "appName",
                scopes: scopes,
                nonce: nonce
            ),
            callback: { _ in }
        )

        return repository
    }

    @Test("openid scope가 있으면 nonce를 만들어 인가 요청에 싣는지 확인한다.")
    func openIDScopeGeneratesAndPassesNonce() throws {
        let repository = Self.login(scopes: [.openid])

        let nonce = try #require(repository.nonce)
        #expect(repository.scope == "openid")
        #expect(Data(base64URLEncoded: nonce)?.count == 32)
    }

    @Test("openid scope가 없으면 nonce를 만들지 않는지 확인한다.")
    func nonceIsNotGeneratedWithoutOpenIDScope() {
        let repository = Self.login(scopes: [.profile])

        #expect(repository.nonce == nil)
        #expect(repository.scope == "profile")
    }

    @Test("제휴앱이 넣은 nonce를 그대로 쓰는지 확인한다.")
    func injectedNonceIsUsed() {
        let repository = Self.login(scopes: [.openid], nonce: "app-nonce")

        #expect(repository.nonce == "app-nonce")
    }

    @Test("넣은 nonce가 비어 있으면 SDK가 생성하는지 확인한다.")
    func emptyInjectedNonceFallsBackToGenerated() throws {
        let repository = Self.login(scopes: [.openid], nonce: "")

        let nonce = try #require(repository.nonce)
        #expect(nonce.isEmpty == false)
        #expect(Data(base64URLEncoded: nonce)?.count == 32)
    }

    @Test("openid scope가 없으면 넣은 nonce를 무시하는지 확인한다.")
    func injectedNonceIsIgnoredWithoutOpenIDScope() {
        let repository = Self.login(scopes: [.profile], nonce: "app-nonce")

        #expect(repository.nonce == nil)
    }
}
