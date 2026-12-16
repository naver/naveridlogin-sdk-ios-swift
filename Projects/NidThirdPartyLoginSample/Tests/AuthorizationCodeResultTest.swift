//
//  AuthorizationCodeResultTest.swift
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

private struct EchoingWebAuthCodeRepository: WebAuthorizationCodeRepository {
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
        callback(.success((authCode: "authCode", state: state)))
    }
}

private struct SilentAppAuthCodeRepository: AppAuthorizationCodeRepository {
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
    ) {}
}

private final class CountingLoginResultRepository: LoginResultRepository {
    private(set) var callCount = 0

    func requestAccessToken(
        clientId: String,
        authCode: String,
        codeVerifier: String,
        redirectURI: String,
        callback: @escaping (Result<LoginResult, NidError>) -> Void
    ) {
        callCount += 1
    }

    func revokeOAuthConnection(
        clientId: String,
        accessToken: String,
        callback: @escaping (Result<Void, NidError>) -> Void
    ) {}
}

private final class RecordingTokenRepository: TokenRepository {
    private(set) var savedCount = 0

    func accessToken(for: String) -> AccessToken? { nil }
    func updateAccessToken(forKey: String, _ accessToken: AccessToken) throws { savedCount += 1 }
    func removeToken(forKey: String) throws {}
}

private let urlScheme = "nidoauthsampleapp"

private func requestValue(scopes: Set<NidScope>) -> LoginRequestValue {
    LoginRequestValue(
        clientId: "clientId",
        callbackMethod: .urlScheme(urlScheme),
        appName: "appName",
        scopes: scopes,
        nonce: nil
    )
}

struct WebAuthorizationCodeResultTest {
    private static func login(
        scopes: Set<NidScope>
    ) -> (result: Result<AuthorizationCodeResult, NidError>, loginResultRepository: CountingLoginResultRepository) {
        let loginResultRepository = CountingLoginResultRepository()
        let performWebLogin = PerformWebLogin(
            authorizationCodeRepository: EchoingWebAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: loginResultRepository, tokenRepository: RecordingTokenRepository()),
            stateGenerator: FixedStateGenerator(),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator()
        )

        var captured: Result<AuthorizationCodeResult, NidError>!
        _ = performWebLogin.createAndExecuteAuthorizationCodeProcess(
            requestValue: requestValue(scopes: scopes),
            callback: { captured = $0 }
        )
        return (captured, loginResultRepository)
    }

    @Test("웹 로그인이 토큰 교환 없이 인가 코드를 반환하는지 확인한다.")
    func returnsAuthorizationCodeWithoutTokenExchange() throws {
        let (result, loginResultRepository) = Self.login(scopes: [.profile])

        let codeResult = try result.get()
        #expect(codeResult.authorizationCode == "authCode")
        #expect(codeResult.redirectURI == "\(urlScheme)://oauth2redirect")
        #expect(codeResult.codeVerifier.isEmpty == false)
        #expect(codeResult.nonce == nil)
        #expect(loginResultRepository.callCount == 0)
    }

    @Test("openid scope면 인가 코드와 함께 nonce도 반환하는지 확인한다.")
    func returnsNonceWithOpenIDScope() throws {
        let (result, _) = Self.login(scopes: [.openid])

        #expect(try result.get().nonce?.isEmpty == false)
    }
}

struct AppAuthorizationCodeResultTest {
    @Test("앱 로그인이 토큰 교환·저장 없이 인가 코드를 반환하는지 확인한다.")
    func returnsAuthorizationCodeWithoutTokenExchange() async throws {
        let loginResultRepository = CountingLoginResultRepository()
        let tokenRepository = RecordingTokenRepository()
        let performAppLogin = PerformAppLogin(
            authorizationCodeRepository: SilentAppAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: loginResultRepository, tokenRepository: tokenRepository),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: FixedStateGenerator()
        )

        let result: Result<AuthorizationCodeResult, NidError> = await withCheckedContinuation { continuation in
            _ = performAppLogin.createAndExecuteAuthorizationCodeProcess(
                requestValue: requestValue(scopes: [.openid]),
                callback: { continuation.resume(returning: $0) }
            )
            _ = performAppLogin.handleURL(
                URL(string: "\(urlScheme)://\(Constant.naverAppIncomingURLPage)?authCode=authCode&state=\(FixedStateGenerator.value)")!
            )
        }

        let codeResult = try result.get()
        #expect(codeResult.authorizationCode == "authCode")
        #expect(codeResult.redirectURI == "\(urlScheme)://oauth2redirect")
        #expect(codeResult.nonce?.isEmpty == false)
        #expect(loginResultRepository.callCount == 0)
        #expect(tokenRepository.savedCount == 0)
    }
}
