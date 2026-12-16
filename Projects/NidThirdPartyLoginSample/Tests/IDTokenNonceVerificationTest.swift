//
//  IDTokenNonceVerificationTest.swift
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

private struct FixedNonceGenerator: NonceGenerator {
    let nonce: String
    func generate() -> String { nonce }
}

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

private struct StubLoginResultRepository: LoginResultRepository {
    let idToken: String?

    func requestAccessToken(
        clientId: String,
        authCode: String,
        codeVerifier: String,
        redirectURI: String,
        callback: @escaping (Result<LoginResult, NidError>) -> Void
    ) {
        callback(.success(IssueAccessTokenSuccessResponse(
            accessToken: "at",
            tokenType: "bearer",
            expiresIn: 3600,
            idToken: idToken
        ).toDomain()))
    }

    func revokeOAuthConnection(
        clientId: String,
        accessToken: String,
        callback: @escaping (Result<Void, NidError>) -> Void
    ) {}
}

private struct StubTokenRepository: TokenRepository {
    func accessToken(for: String) -> AccessToken? { nil }
    func updateAccessToken(forKey: String, _ accessToken: AccessToken) throws {}
    func removeToken(forKey: String) throws {}
}

struct IDTokenNonceVerificationTest {
    private static let sentNonce = "sent-nonce"

    private static func login(scopes: Set<NidScope>, idToken: String?) -> Result<LoginResult, NidError> {
        let performWebLogin = PerformWebLogin(
            authorizationCodeRepository: EchoingWebAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: StubLoginResultRepository(idToken: idToken), tokenRepository: StubTokenRepository()),
            stateGenerator: DefaultStateGenerator(),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: FixedNonceGenerator(nonce: sentNonce)
        )

        var captured: Result<LoginResult, NidError>!
        _ = performWebLogin.createAndExecuteProcess(
            requestValue: LoginRequestValue(
                clientId: "clientId",
                callbackMethod: .urlScheme("urlscheme"),
                appName: "appName",
                scopes: scopes,
                nonce: nil
            ),
            callback: { captured = $0 }
        )
        return captured
    }

    @Test("id_token 응답이 IDToken으로 파싱돼 LoginResult에 담기는지 확인한다.")
    func idTokenIsParsedIntoLoginResult() throws {
        let result = Self.login(scopes: [.openid], idToken: makeIDToken(nonce: Self.sentNonce))

        let loginResult = try result.get()
        #expect(loginResult.idToken?.claims["sub"] as? String == "user")
        #expect(loginResult.idToken?.nonce == Self.sentNonce)
    }

    @Test("nonce가 다르면 invalidNonce로 실패하는지 확인한다.")
    func mismatchedNonceFails() {
        let result = Self.login(scopes: [.openid], idToken: makeIDToken(nonce: "other-nonce"))

        #expect(result.nidError == .serverError(.invalidNonce(expected: Self.sentNonce, actual: "other-nonce")))
    }

    @Test("nonce 클레임이 없으면 invalidNonce로 실패하는지 확인한다.")
    func missingNonceClaimFails() {
        let result = Self.login(scopes: [.openid], idToken: makeIDToken(nonce: nil))

        #expect(result.nidError == .serverError(.invalidNonce(expected: Self.sentNonce, actual: nil)))
    }

    /// openid를 요청해 nonce를 보냈는데 id_token이 없으면 대조할 대상이 없으므로 실패로 본다.
    @Test("openid를 요청했는데 id_token이 없으면 실패하는지 확인한다.")
    func missingIDTokenFails() {
        let result = Self.login(scopes: [.openid], idToken: nil)

        #expect(result.nidError == .serverError(.invalidNonce(expected: Self.sentNonce, actual: nil)))
    }

    @Test("openid를 요청하지 않았으면 id_token 검증을 건너뛰는지 확인한다.")
    func verificationIsSkippedWithoutOpenIDScope() throws {
        let result = Self.login(scopes: [.profile], idToken: nil)

        #expect(try result.get().idToken == nil)
    }
}

private extension Result where Success == LoginResult, Failure == NidError {
    var nidError: NidError? {
        guard case .failure(let error) = self else { return nil }
        return error
    }
}
