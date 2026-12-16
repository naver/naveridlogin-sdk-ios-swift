//
//  LoginProcessPKCETest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import UIKit
import Testing
@testable import NidCore
@testable import NidLogin

private struct FixedPKCEGenerator: PKCEGenerator {
    let pkce: PKCE
    func generate() -> PKCE { pkce }
}

private final class NoopAppAuthCodeRepository: AppAuthorizationCodeRepository {
    private(set) var codeChallenge: String?

    func requestAuthCode(
        clientId: String,
        callbackMethod: CallbackMethod,
        appName: String,
        codeChallenge: String,
        scope: String,
        nonce: String?,
        state: String,
        authType: AuthType,
        presentingViewController: UIViewController?,
        callback: @escaping (NidError) -> Void
    ) {
        self.codeChallenge = codeChallenge
    }
}

private final class NoopWebAuthCodeRepository: WebAuthorizationCodeRepository {
    private(set) var codeChallenge: String?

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
        self.codeChallenge = codeChallenge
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

struct LoginProcessPKCETest {
    private static let pkce = PKCE(codeVerifier: "generatedVerifier", codeChallenge: "generatedChallenge")
    private static let requestValue = LoginRequestValue(
        clientId: "clientId",
        callbackMethod: .urlScheme("urlscheme"),
        appName: "appName",
        scopes: [.profile],
                    nonce: nil
    )

    @Test("웹 로그인 시작 시 생성한 code_challenge가 인가 요청에 실리는지 확인")
    func webLoginProcessHoldsGeneratedPKCE() {
        let authCodeRepository = NoopWebAuthCodeRepository()
        let performWebLogin = PerformWebLogin(
            authorizationCodeRepository: authCodeRepository,
            issueAccessToken: IssueAccessToken(loginResultRepository: NoopLoginResultRepository(), tokenRepository: NoopTokenRepository()),
            stateGenerator: DefaultStateGenerator(),
            pkceGenerator: FixedPKCEGenerator(pkce: Self.pkce),
            nonceGenerator: DefaultNonceGenerator()
        )

        performWebLogin.createAndExecuteProcess(requestValue: Self.requestValue, callback: { _ in })

        #expect(authCodeRepository.codeChallenge == Self.pkce.codeChallenge)
    }

    @Test("앱 로그인 시작 시 생성한 code_challenge가 인가 요청에 실리는지 확인")
    func appLoginProcessHoldsGeneratedPKCE() {
        let authCodeRepository = NoopAppAuthCodeRepository()
        let performAppLogin = PerformAppLogin(
            authorizationCodeRepository: authCodeRepository,
            issueAccessToken: IssueAccessToken(loginResultRepository: NoopLoginResultRepository(), tokenRepository: NoopTokenRepository()),
            pkceGenerator: FixedPKCEGenerator(pkce: Self.pkce),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: DefaultStateGenerator()
        )

        performAppLogin.createAndExecuteProcess(requestValue: Self.requestValue, callback: { _ in })

        #expect(authCodeRepository.codeChallenge == Self.pkce.codeChallenge)
    }
}
