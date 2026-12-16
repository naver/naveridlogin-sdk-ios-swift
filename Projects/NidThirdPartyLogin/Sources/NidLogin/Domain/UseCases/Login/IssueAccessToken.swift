//
//  IssueAccessToken.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import NidCore

final class IssueAccessToken {
    private let loginResultRepository: LoginResultRepository
    private let tokenRepository: TokenRepository

    init(loginResultRepository: LoginResultRepository, tokenRepository: TokenRepository) {
        self.loginResultRepository = loginResultRepository
        self.tokenRepository = tokenRepository
    }

    func execute(
        authCode: String,
        process: any AuthorizationContext,
        callback: @escaping (Result<LoginResult, NidError>) -> Void
    ) {
        loginResultRepository.requestAccessToken(
            clientId: process.clientID,
            authCode: authCode,
            codeVerifier: process.pkce.codeVerifier,
            redirectURI: process.redirectURI,
            callback: { [weak self] in
                let result = $0.flatMap(process.nonce.validating)
                self?.save(result, clientId: process.clientID)
                callback(result)
            }
        )
    }

    private func save(_ result: Result<LoginResult, NidError>, clientId: String) {
        switch result {
        case .success(let loginResult):
            do {
                try tokenRepository.updateAccessToken(forKey: clientId, loginResult.accessToken)
            } catch {
                NidLogger.log(error.localizedDescription, level: .error)
            }
        case .failure(let error):
            NidLogger.log(error.localizedDescription, level: .error)
        }
    }
}
