//
//  AppLoginStateTest.swift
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

private final class CapturingAppAuthCodeRepository: AppAuthorizationCodeRepository {
    private(set) var state: String?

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
        self.state = state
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

struct AppLoginStateTest {
    private static let urlScheme = "nidoauthsampleapp"

    private final class ResultBox {
        var result: Result<AuthorizationCodeResult, NidError>?
    }

    private static func makeSUT() -> (PerformAppLogin, CapturingAppAuthCodeRepository, ResultBox) {
        let repository = CapturingAppAuthCodeRepository()
        let box = ResultBox()
        let performAppLogin = PerformAppLogin(
            authorizationCodeRepository: repository,
            issueAccessToken: IssueAccessToken(loginResultRepository: NoopLoginResultRepository(), tokenRepository: NoopTokenRepository()),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: FixedStateGenerator()
        )
        performAppLogin.createAndExecuteAuthorizationCodeProcess(
            requestValue: LoginRequestValue(
                clientId: "clientId",
                callbackMethod: .urlScheme(urlScheme),
                appName: "appName",
                scopes: [.profile],
                nonce: nil
            ),
            callback: { box.result = $0 }
        )
        return (performAppLogin, repository, box)
    }

    private static func returnURL(state: String?) -> URL {
        var string = "\(urlScheme)://\(Constant.naverAppIncomingURLPage)?version=2&code=0&authCode=authCode"
        if let state {
            string += "&state=\(state)"
        }
        return URL(string: string)!
    }

    @Test("네이버앱 인가 요청에 state를 싣는지 확인한다.")
    func sendsState() {
        let (_, repository, _) = Self.makeSUT()

        #expect(repository.state == FixedStateGenerator.value)
    }

    @Test("복귀 URL의 state가 같으면 인가 코드를 돌려주는지 확인한다.")
    func acceptsMatchingState() throws {
        let (sut, _, box) = Self.makeSUT()

        #expect(sut.handleURL(Self.returnURL(state: FixedStateGenerator.value)))

        let result = try #require(try box.result?.get())
        #expect(result.authorizationCode == "authCode")
    }

    @Test("복귀 URL의 state가 다르면 invalidState로 실패하는지 확인한다.")
    func rejectsMismatchedState() throws {
        let (sut, _, box) = Self.makeSUT()

        #expect(sut.handleURL(Self.returnURL(state: "otherState")))

        #expect(throws: NidError.serverError(.invalidState(expected: FixedStateGenerator.value, actual: "otherState"))) {
            try box.result?.get()
        }
    }

    @Test("복귀 URL에 state가 없으면 invalidState로 실패하는지 확인한다.")
    func rejectsMissingState() throws {
        let (sut, _, box) = Self.makeSUT()

        #expect(sut.handleURL(Self.returnURL(state: nil)))

        #expect(throws: NidError.serverError(.invalidState(expected: FixedStateGenerator.value, actual: nil))) {
            try box.result?.get()
        }
    }
}
