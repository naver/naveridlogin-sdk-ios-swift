//
//  AppLoginOIDCTest.swift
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

private final class CapturingAppAuthCodeRepository: AppAuthorizationCodeRepository {
    private(set) var scope: String?
    private(set) var nonce: String?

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
        self.scope = scope
        self.nonce = nonce
    }
}

private struct FixedNonceGenerator: NonceGenerator {
    let nonce: String
    func generate() -> String { nonce }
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

struct AppLoginOIDCTest {
    private static let urlScheme = "nidoauthsampleapp"
    private static let sentNonce = "sent-nonce"

    private static func makeUseCase(
        idToken: String?
    ) -> (useCase: PerformAppLogin, repository: CapturingAppAuthCodeRepository) {
        let repository = CapturingAppAuthCodeRepository()
        let useCase = PerformAppLogin(
            authorizationCodeRepository: repository,
            issueAccessToken: IssueAccessToken(loginResultRepository: StubLoginResultRepository(idToken: idToken), tokenRepository: StubTokenRepository()),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: FixedNonceGenerator(nonce: sentNonce),
            stateGenerator: FixedStateGenerator()
        )
        return (useCase, repository)
    }

    private static func requestValue(scopes: Set<NidScope>) -> LoginRequestValue {
        LoginRequestValue(
            clientId: "clientId",
            callbackMethod: .urlScheme(urlScheme),
            appName: "appName",
            scopes: scopes,
            nonce: nil
        )
    }

    @Test("openid scope면 앱스킴 요청에 scope와 nonce를 함께 싣는지 확인한다.")
    func openIDScopePassesScopeAndNonce() {
        let (useCase, repository) = Self.makeUseCase(idToken: nil)

        useCase.createAndExecuteProcess(
            requestValue: Self.requestValue(scopes: [.openid]),
            callback: { _ in }
        )

        #expect(repository.scope == "openid")
        #expect(repository.nonce == Self.sentNonce)
    }

    @Test("openid scope가 없으면 nonce를 싣지 않는지 확인한다.")
    func nonceIsOmittedWithoutOpenIDScope() {
        let (useCase, repository) = Self.makeUseCase(idToken: nil)

        useCase.createAndExecuteProcess(
            requestValue: Self.requestValue(scopes: [.profile]),
            callback: { _ in }
        )

        #expect(repository.scope == "profile")
        #expect(repository.nonce == nil)
    }

    @Test("복귀 후 받은 id_token의 nonce가 다르면 invalidNonce로 실패하는지 확인한다.")
    func mismatchedNonceFailsAfterReturningFromNaverApp() async {
        let (useCase, _) = Self.makeUseCase(idToken: makeIDToken(nonce: "other-nonce"))

        let error: NidError? = await withCheckedContinuation { continuation in
            _ = useCase.createAndExecuteProcess(
                requestValue: Self.requestValue(scopes: [.openid]),
                callback: { result in
                    guard case .failure(let error) = result else {
                        return continuation.resume(returning: nil)
                    }
                    continuation.resume(returning: error)
                }
            )
            _ = useCase.handleURL(
                URL(string: "\(Self.urlScheme)://\(Constant.naverAppIncomingURLPage)?authCode=authCode&state=\(FixedStateGenerator.value)")!
            )
        }

        #expect(error == .serverError(.invalidNonce(expected: Self.sentNonce, actual: "other-nonce")))
    }
}
