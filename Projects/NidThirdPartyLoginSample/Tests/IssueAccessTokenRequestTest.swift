//
//  IssueAccessTokenRequestTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import Testing
import UIKit
@testable import NetworkKit
@testable import NidCore
@testable import NidLogin

private struct FixedPKCEGenerator: PKCEGenerator {
    let pkce: PKCE
    func generate() -> PKCE { pkce }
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

private struct StubTokenRepository: TokenRepository {
    func accessToken(for: String) -> AccessToken? { nil }
    func updateAccessToken(forKey: String, _ accessToken: AccessToken) throws {}
    func removeToken(forKey: String) throws {}
}

private final class CapturingLoginResultRepository: LoginResultRepository {
    private(set) var parameters: NetworkKit.Parameters?

    func requestAccessToken(
        clientId: String,
        authCode: String,
        codeVerifier: String,
        redirectURI: String,
        callback: @escaping (Result<LoginResult, NidError>) -> Void
    ) {
        parameters = IssueAccessTokenRequest(
            clientId: clientId,
            authCode: authCode,
            codeVerifier: codeVerifier,
            redirectURI: redirectURI,
            userAgent: "userAgent"
        ).parameters
        callback(.success(LoginResult(accessToken: AccessToken(expiresIn: 3600, tokenString: "at"), idToken: nil)))
    }

    func revokeOAuthConnection(
        clientId: String,
        accessToken: String,
        callback: @escaping (Result<Void, NidError>) -> Void
    ) {}
}

struct IssueAccessTokenRequestTest {
    private static let pkce = PKCE(codeVerifier: "generatedVerifier", codeChallenge: "generatedChallenge")
    private static let urlScheme = "nidoauthsampleapp"
    private static let requestValue = LoginRequestValue(
        clientId: "clientId",
        callbackMethod: .urlScheme(urlScheme),
        appName: "appName",
        scopes: [.profile],
                    nonce: nil
    )

    @Test("토큰 요청 파라미터가 서버가 받는 다섯 개로 한정되는지 확인")
    func parametersAreLimitedToWhatTokenEndpointAccepts() {
        let request = IssueAccessTokenRequest(
            clientId: "clientId",
            authCode: "authCode",
            codeVerifier: "codeVerifier",
            redirectURI: "nidoauthsampleapp://oauth2redirect",
            userAgent: "userAgent"
        )

        #expect(request.parameters["grant_type"] as? String == "authorization_code")
        #expect(request.parameters["client_id"] as? String == "clientId")
        #expect(request.parameters["code"] as? String == "authCode")
        #expect(request.parameters["code_verifier"] as? String == "codeVerifier")
        #expect(request.parameters["redirect_uri"] as? String == "nidoauthsampleapp://oauth2redirect")
        #expect(request.parameters.count == 5)
    }

    @Test("웹 로그인이 인가 요청과 같은 redirect_uri를 전달하는지 확인")
    func webLoginPassesAuthorizeRedirectURI() {
        let loginResultRepository = CapturingLoginResultRepository()
        let performWebLogin = PerformWebLogin(
            authorizationCodeRepository: EchoingWebAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: loginResultRepository, tokenRepository: StubTokenRepository()),
            stateGenerator: FixedStateGenerator(),
            pkceGenerator: FixedPKCEGenerator(pkce: Self.pkce),
            nonceGenerator: DefaultNonceGenerator()
        )

        _ = performWebLogin.createAndExecuteProcess(requestValue: Self.requestValue, callback: { _ in })

        #expect(loginResultRepository.parameters?["code_verifier"] as? String == Self.pkce.codeVerifier)
        #expect(loginResultRepository.parameters?["redirect_uri"] as? String == "\(Self.urlScheme)://oauth2redirect")
    }

    /// 네이버앱이 인가 요청에 `redirect_uri` 로 콜백 스킴에 authorize 경로를 붙인 값을 싣기 때문에 토큰 교환도 같은 값을 보낸다.
    @Test("앱 로그인이 콜백 스킴에 authorize 경로를 붙여 redirect_uri로 전달하는지 확인")
    func appLoginPassesSchemeRedirectURI() async {
        let loginResultRepository = CapturingLoginResultRepository()
        let performAppLogin = PerformAppLogin(
            authorizationCodeRepository: SilentAppAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: loginResultRepository, tokenRepository: StubTokenRepository()),
            pkceGenerator: FixedPKCEGenerator(pkce: Self.pkce),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: FixedStateGenerator()
        )

        await withCheckedContinuation { continuation in
            _ = performAppLogin.createAndExecuteProcess(
                requestValue: Self.requestValue,
                callback: { _ in continuation.resume() }
            )
            _ = performAppLogin.handleURL(
                URL(string: "\(Self.urlScheme)://\(Constant.naverAppIncomingURLPage)?authCode=authCode&state=\(FixedStateGenerator.value)")!
            )
        }

        #expect(loginResultRepository.parameters?["code_verifier"] as? String == Self.pkce.codeVerifier)
        #expect(loginResultRepository.parameters?["redirect_uri"] as? String == "\(Self.urlScheme)://oauth2redirect")
    }
}
