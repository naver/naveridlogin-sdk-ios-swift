//
//  StateVerificationTest.swift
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
@testable import NidThirdPartyLogin

final class MockAuthorizationCodeRepo: WebAuthorizationCodeRepository {
    var state: String?
    var latestState: String?
    var callback: ((Result<(authCode: String, state: String), NidCore.NidError>) -> Void)?

    init() {}

    func requestAuthCode(clientId: String, urlScheme: String, state: String, codeChallenge: String, scope: String, nonce: String?, authType: NidLogin.AuthType, presentingViewController: UIViewController?, callback: @escaping (Result<(authCode: String, state: String), NidCore.NidError>) -> Void) {
        latestState = state

        // 최초 process에 대해서만 저장
        if (self.state == nil) && (self.callback == nil) {
            self.callback = callback
            self.state = state
        }
    }

    func didChangeCurrentProcess() {
        callback?(.success(("authCode", state!)))
    }
}

final class StateVerificationTest {
    private var currentState: String?
    private var previousState: String?

    @Test("웹 로그인 요청 진행중인 상태에서, 한번 더 웹 로그인했을 때 이전 로그인 요청에 대하여 state가 다른 에러가 오는지 확인")
    func stateVerificationTest() async {
        let authCodeRepo = MockAuthorizationCodeRepo()

        let webLogin = PerformWebLogin(
            authorizationCodeRepository: authCodeRepo,
            issueAccessToken: IssueAccessToken(
                loginResultRepository: MockLoginRepository(),
                tokenRepository: DefaultTokenRepository(
                    dataSource: KeychainStorage(serviceName: "Test"),
                    userStateRepository: InMemoryUserStateRepository()
                )
            ),
            stateGenerator: DefaultStateGenerator(),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator()
        )

        let requestValue = LoginRequestValue(clientId: "", callbackMethod: .urlScheme(""), appName: "", scopes: [.profile], nonce: nil)

        await withCheckedContinuation { continuation in
            webLogin.createAndExecuteProcess(
                requestValue: requestValue,
                callback: { [weak self] result in
                    self?.checkStateResult(result)
                    continuation.resume()
                }
            )
            self.previousState = authCodeRepo.state

            webLogin.createAndExecuteProcess(requestValue: requestValue, callback: { _ in })
            self.currentState = authCodeRepo.latestState

            authCodeRepo.didChangeCurrentProcess()
        }
    }

    private func checkStateResult(_ result: Result<LoginResult, NidError>) {
        switch result {
        case .success:
            #expect(Bool(false), "This test should throw an error.")
        case .failure(let error):
            #expect(error == NidError.serverError(
                .invalidState(expected: currentState!, actual: previousState!)
            ))
        }
    }
}

struct MockLoginRepository: LoginResultRepository {
    func requestAccessToken(clientId: String, authCode: String, codeVerifier: String, redirectURI: String, callback: @escaping (Result<NidCore.LoginResult, NidCore.NidError>) -> Void) {
        return
    }

    func revokeOAuthConnection(clientId: String, accessToken: String, callback: @escaping (Result<Void, NidCore.NidError>) -> Void) {
        return
    }
}
