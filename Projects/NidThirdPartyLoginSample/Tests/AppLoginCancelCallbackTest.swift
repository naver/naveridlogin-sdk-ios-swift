//
//  AppLoginCancelCallbackTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Testing
import Foundation
import UIKit
@testable import NidCore
@testable import NidLogin

private struct NoopAppAuthCodeRepository: AppAuthorizationCodeRepository {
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

struct AppLoginCancelCallbackTest {
    private static let urlScheme = "nidoauthsampleapp"

    @Test("네이버앱에서 뒤로가기로 복귀한 code=2를 canceledByUser로 돌려주는지 확인한다.")
    func cancelCodeMapsToCanceledByUser() async {
        let performAppLogin = PerformAppLogin(
            authorizationCodeRepository: NoopAppAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: NoopLoginResultRepository(), tokenRepository: NoopTokenRepository()),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: DefaultStateGenerator()
        )

        let error: NidError? = await withCheckedContinuation { continuation in
            _ = performAppLogin.createAndExecuteProcess(
                requestValue: LoginRequestValue(
                    clientId: "clientId",
                    callbackMethod: .urlScheme(Self.urlScheme),
                    appName: "appName",
                    scopes: [.profile],
                    nonce: nil
                ),
                callback: { result in
                    guard case .failure(let error) = result else {
                        return continuation.resume(returning: nil)
                    }
                    continuation.resume(returning: error)
                }
            )
            _ = performAppLogin.handleURL(
                URL(string: "\(Self.urlScheme)://\(Constant.naverAppIncomingURLPage)?version=2&code=2")!
            )
        }

        #expect(error == NidError.clientError(.canceledByUser))
    }

    @Test("동의 거부(code=10, error_detail=access_denied)를 웹 경로와 동일하게 canceledByUser로 돌려주는지 확인한다.")
    func accessDeniedMapsToCanceledByUser() async {
        let performAppLogin = PerformAppLogin(
            authorizationCodeRepository: NoopAppAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: NoopLoginResultRepository(), tokenRepository: NoopTokenRepository()),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: DefaultStateGenerator()
        )

        let error: NidError? = await withCheckedContinuation { continuation in
            _ = performAppLogin.createAndExecuteProcess(
                requestValue: LoginRequestValue(
                    clientId: "clientId",
                    callbackMethod: .urlScheme(Self.urlScheme),
                    appName: "appName",
                    scopes: [.profile],
                    nonce: nil
                ),
                callback: { result in
                    guard case .failure(let error) = result else {
                        return continuation.resume(returning: nil)
                    }
                    continuation.resume(returning: error)
                }
            )
            _ = performAppLogin.handleURL(
                URL(string: "\(Self.urlScheme)://\(Constant.naverAppIncomingURLPage)?version=2&code=10&error_detail=access_denied")!
            )
        }

        #expect(error == NidError.clientError(.canceledByUser))
    }

    @Test("매핑에 없는 code=10은 error_detail 원문을 담아 undefined 오류로 돌려주는지 확인한다.")
    func unknownCodeCarriesErrorDetail() async {
        let performAppLogin = PerformAppLogin(
            authorizationCodeRepository: NoopAppAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: NoopLoginResultRepository(), tokenRepository: NoopTokenRepository()),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: DefaultStateGenerator()
        )

        let error: NidError? = await withCheckedContinuation { continuation in
            _ = performAppLogin.createAndExecuteProcess(
                requestValue: LoginRequestValue(
                    clientId: "clientId",
                    callbackMethod: .urlScheme(Self.urlScheme),
                    appName: "appName",
                    scopes: [.profile],
                    nonce: nil
                ),
                callback: { result in
                    guard case .failure(let error) = result else {
                        return continuation.resume(returning: nil)
                    }
                    continuation.resume(returning: error)
                }
            )
            _ = performAppLogin.handleURL(
                URL(string: "\(Self.urlScheme)://\(Constant.naverAppIncomingURLPage)?version=2&code=10&error_detail=temporarily_unavailable")!
            )
        }

        #expect(error == NidError.serverError(.authError(errorCode: "undefined", errorDescription: "temporarily_unavailable")))
    }
}
