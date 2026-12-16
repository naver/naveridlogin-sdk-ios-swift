//
//  PerformWebLogin.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import NidCore

// MARK: - Implementations
final class PerformWebLogin: PerformLoginUseCase {
    typealias ProcessType = WebLoginProcess

    // MARK: - Repositories
    private let authorizationCodeRepository: WebAuthorizationCodeRepository
    private let issueAccessToken: IssueAccessToken
    private let stateGenerator: StateGenerator
    private let pkceGenerator: PKCEGenerator
    private let nonceGenerator: NonceGenerator

    // MARK: - Properties
    private var process: ProcessType?

    init(
        authorizationCodeRepository: WebAuthorizationCodeRepository,
        issueAccessToken: IssueAccessToken,
        stateGenerator: StateGenerator,
        pkceGenerator: PKCEGenerator,
        nonceGenerator: NonceGenerator
    ) {
        self.authorizationCodeRepository = authorizationCodeRepository
        self.issueAccessToken = issueAccessToken
        self.stateGenerator = stateGenerator
        self.pkceGenerator = pkceGenerator
        self.nonceGenerator = nonceGenerator
    }

    func createAndExecuteProcess(
        requestValue: LoginRequestValue,
        callback: @escaping (Result<LoginResult, NidError>) -> Void
    ) {
        requestAuthCode(requestValue: requestValue) { [weak self] process, result in
            switch result {
            case .success(let authCode):
                self?.issueAccessToken.execute(authCode: authCode, process: process, callback: callback)
            case .failure(let error):
                callback(.failure(error))
            }
        }
    }

    func createAndExecuteAuthorizationCodeProcess(
        requestValue: LoginRequestValue,
        callback: @escaping (Result<AuthorizationCodeResult, NidError>) -> Void
    ) {
        requestAuthCode(requestValue: requestValue) { process, result in
            callback(result.map(process.authorizationCodeResult))
        }
    }
}

extension PerformWebLogin {
    private func requestAuthCode(
        requestValue: LoginRequestValue,
        completion: @escaping (ProcessType, Result<String, NidError>) -> Void
    ) {
        let process = WebLoginProcess(
            clientID: requestValue.clientId,
            urlScheme: requestValue.callbackMethod.urlScheme, // Web 로그인은 universal link로 열기 미지원
            state: stateGenerator.generate(),
            authType: requestValue.authType,
            pkce: pkceGenerator.generate(),
            scopes: requestValue.scopes,
            nonce: LoginNonce(scopes: requestValue.scopes, requested: requestValue.nonce, generator: nonceGenerator),
            presentingViewController: requestValue.presentingViewController
        )
        self.process = process

        authorizationCodeRepository.requestAuthCode(
            clientId: process.clientID,
            urlScheme: process.urlScheme,
            state: process.state,
            codeChallenge: process.pkce.codeChallenge,
            scope: process.scopes.parameterValue,
            nonce: process.nonce.value,
            authType: process.authType,
            presentingViewController: process.presentingViewController,
            callback: { [weak self] result in
                switch result {
                case .success((let authCode, _)):
                    // 콜백 state 대조는 리포지토리가 마쳤다. 여기서는 새 로그인에 밀린 요청인지만 본다.
                    guard let currentProcess = self?.process else { return }
                    guard currentProcess.state == process.state else {
                        completion(process, .failure(
                            .serverError(.invalidState(expected: currentProcess.state, actual: process.state))
                        ))
                        return
                    }
                    completion(process, .success(authCode))
                case .failure(let error):
                    completion(process, .failure(error))
                }
            }
        )
    }

}
