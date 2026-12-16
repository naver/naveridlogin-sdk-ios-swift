//
//  AppLoginVersionInvalidTest.swift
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

struct AppLoginVersionInvalidTest {
    private static let urlScheme = "nidoauthsampleapp"

    private static func incomingURL(code: String) -> URL {
        URL(string: "\(urlScheme)://\(Constant.naverAppIncomingURLPage)?version=2&code=\(code)")!
    }

    private func login(incomingCode: String) async -> NidError? {
        let performAppLogin = PerformAppLogin(
            authorizationCodeRepository: NoopAppAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: NoopLoginResultRepository(), tokenRepository: NoopTokenRepository()),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: DefaultStateGenerator()
        )

        return await withCheckedContinuation { continuation in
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
            _ = performAppLogin.handleURL(Self.incomingURL(code: incomingCode))
        }
    }

    @Test("업데이트 알럿을 취소해 회신된 code=4를 네이버앱 버전 오류로 돌려주는지 확인한다.")
    func versionInvalidCodeMapsToVersionError() async {
        let error = await login(incomingCode: "4")

        #expect(error == NidError.serverError(.authError(
            errorCode: "naver_app_version_invalid",
            errorDescription: "네이버앱 업데이트가 필요한 요청인데 사용자가 업데이트를 취소했습니다."
        )))
    }

    @Test("다른 오류 코드는 기존대로 서버 오류로 돌려주는지 확인한다.")
    func otherCodeKeepsServerError() async {
        let error = await login(incomingCode: "9")

        #expect(error == NidError.serverError(.authError(
            errorCode: "server_error",
            errorDescription: "네이버 인증 서버의 오류로 요청을 처리하지 못했습니다."
        )))
    }
}
