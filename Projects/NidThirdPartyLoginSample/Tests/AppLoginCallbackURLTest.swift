//
//  AppLoginCallbackURLTest.swift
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

struct AppLoginCallbackURLTest {
    private static let universalLink = URL(string: "https://www.naver.com/sdk/callback")!
    private static let urlScheme = "nidoauthsampleapp"

    private final class ResultBox {
        var result: Result<AuthorizationCodeResult, NidError>?
    }

    private static func makeSUT(callbackMethod: CallbackMethod) -> (PerformAppLogin, ResultBox) {
        let box = ResultBox()
        let performAppLogin = PerformAppLogin(
            authorizationCodeRepository: NoopAppAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: NoopLoginResultRepository(), tokenRepository: NoopTokenRepository()),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: FixedStateGenerator()
        )
        performAppLogin.createAndExecuteAuthorizationCodeProcess(
            requestValue: LoginRequestValue(
                clientId: "clientId",
                callbackMethod: callbackMethod,
                appName: "appName",
                scopes: [.profile],
                nonce: nil
            ),
            callback: { box.result = $0 }
        )
        return (performAppLogin, box)
    }

    private static func makeUniversalLinkSUT() throws -> (PerformAppLogin, ResultBox) {
        makeSUT(callbackMethod: try CallbackMethod(urlScheme: urlScheme, universalLink: universalLink))
    }

    @Test("Universal Link로 돌아온 콜백을 받아 redirect_uri에 Universal Link를 쓴다.", arguments: [
        "https://www.naver.com/sdk/callback?version=2&code=0&authCode=authCode&state=\(FixedStateGenerator.value)",
        "https://WWW.NAVER.COM/SDK/Callback?version=2&code=0&authCode=authCode&state=\(FixedStateGenerator.value)"
    ])
    func universalLinkCallback(urlString: String) throws {
        let (sut, box) = try Self.makeUniversalLinkSUT()

        let handled = sut.handleURL(try #require(URL(string: urlString)))

        #expect(handled)
        let result = try #require(try box.result?.get())
        #expect(result.authorizationCode == "authCode")
        #expect(result.redirectURI == Self.universalLink.absoluteString)
    }

    @Test("스킴으로 폴백해 돌아와도 redirect_uri는 인가 요청에 쓴 Universal Link다.")
    func schemeFallbackKeepsUniversalLinkRedirectURI() throws {
        let (sut, box) = try Self.makeUniversalLinkSUT()

        let handled = sut.handleURL(
            try #require(URL(string: "\(Self.urlScheme)://\(Constant.naverAppIncomingURLPage)?version=2&code=0&authCode=authCode&state=\(FixedStateGenerator.value)"))
        )

        #expect(handled)
        let result = try #require(try box.result?.get())
        #expect(result.redirectURI == Self.universalLink.absoluteString)
    }

    @Test("등록한 Universal Link와 다른 URL은 받지 않는다.", arguments: [
        "https://evil.example.com/sdk/callback?authCode=authCode&state=\(FixedStateGenerator.value)",
        "https://www.naver.com/other/callback?authCode=authCode&state=\(FixedStateGenerator.value)",
        "http://www.naver.com/sdk/callback?authCode=authCode&state=\(FixedStateGenerator.value)",
        "otherapp://thirdPartyLoginResult?authCode=authCode&state=\(FixedStateGenerator.value)",
        "\(urlScheme)://otherPage?authCode=authCode&state=\(FixedStateGenerator.value)"
    ])
    func rejectsForeignURL(urlString: String) throws {
        let (sut, box) = try Self.makeUniversalLinkSUT()

        let handled = sut.handleURL(try #require(URL(string: urlString)))

        #expect(handled == false)
        #expect(box.result == nil)
    }

    @Test("Universal Link를 안 쓰면 https로 들어온 콜백을 받지 않는다.")
    func ignoresUniversalLinkWhenNotConfigured() throws {
        let (sut, box) = Self.makeSUT(callbackMethod: .urlScheme(Self.urlScheme))

        let handled = sut.handleURL(
            try #require(URL(string: "https://www.naver.com/sdk/callback?version=2&code=0&authCode=authCode&state=\(FixedStateGenerator.value)"))
        )

        #expect(handled == false)
        #expect(box.result == nil)
    }

    @Test("로그인 진행 중이 아니면 복귀 URL을 받지 않는다.")
    func ignoresCallbackWithoutProcess() throws {
        let performAppLogin = PerformAppLogin(
            authorizationCodeRepository: NoopAppAuthCodeRepository(),
            issueAccessToken: IssueAccessToken(loginResultRepository: NoopLoginResultRepository(), tokenRepository: NoopTokenRepository()),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: FixedStateGenerator()
        )

        let handled = performAppLogin.handleURL(
            try #require(URL(string: "https://www.naver.com/sdk/callback?version=2&code=0&authCode=authCode&state=\(FixedStateGenerator.value)"))
        )

        #expect(handled == false)
    }
}
