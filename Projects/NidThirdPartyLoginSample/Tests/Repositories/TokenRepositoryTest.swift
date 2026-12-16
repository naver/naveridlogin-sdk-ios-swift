//
//  TokenRepositoryTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Testing
@testable import NidLogin
@testable import NidCore
import Foundation
import UIKit

@Suite(.serialized)
class TokenRepositoryTest {
    let tokenRepository = DefaultTokenRepository(
        dataSource: KeychainStorage(serviceName: "nidthirdpartylogin.keychainstorage"),
        userStateRepository: InMemoryUserStateRepository()
    )

    let clientIdKey = "clientIdKey"

    init() throws {
        try tokenRepository.removeToken(forKey: clientIdKey)
    }

    deinit {
        try? tokenRepository.removeToken(forKey: clientIdKey)
    }

    @Test("최초로 액세스 토큰을 저장하고 이후 불러왔을 때 잘 가져와지는지 확인")
    func accessTokenRetrival() throws {
        try #require(tokenRepository.accessToken(for: clientIdKey) == nil)

        let accessToken = AccessToken(expiresIn: 100, tokenString: "mockAccessTokenString1")
        try tokenRepository.updateAccessToken(forKey: clientIdKey, accessToken)

        #expect(tokenRepository.accessToken(for: clientIdKey) != nil && tokenRepository.accessToken(for: clientIdKey)!.tokenString == accessToken.tokenString)
    }


    @Test("액세스 토큰 삭제가 잘 작동하는지 확인. 저장된 AT가 없을 때도 에러를 던지지 않는지 확인")
    func accessTokenDeletion() throws {
        let accessToken = AccessToken(expiresIn: 100, tokenString: "mockAccessTokenString1")
        try tokenRepository.updateAccessToken(forKey: clientIdKey, accessToken)

        try #require(tokenRepository.accessToken(for: clientIdKey) != nil)
        try tokenRepository.removeToken(forKey: clientIdKey)

        #expect(tokenRepository.accessToken(for: clientIdKey) == nil)
        try tokenRepository.removeToken(forKey: clientIdKey)
    }
}

fileprivate struct MockLoginResultRepository: LoginResultRepository {
    func requestAccessToken(clientId: String, authCode: String, codeVerifier: String, redirectURI: String, callback: @escaping (Result<NidCore.LoginResult, NidError>) -> Void) {
        let at = AccessToken(
            expiresAt: .init(),
            tokenString: UUID().uuidString
        )

        callback(.success(LoginResult(accessToken: at, idToken: nil)))
    }

    func revokeOAuthConnection(clientId: String, accessToken: String, callback: @escaping (Result<Void, NidError>) -> Void) {

    }
}

struct MockAppAuthCodeRepo: AppAuthorizationCodeRepository {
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
        return
    }
}

struct MockWebAuthCodeRepo: WebAuthorizationCodeRepository {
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
        callback(.success(("mockAuthCode", state)))
    }
}

extension TokenRepositoryTest {
    private static let mockClientId = "mockClientID"
    private static let mockUrlScheme = "mockurlscheme"

    private func makeTokenRepository() -> DefaultTokenRepository {
        DefaultTokenRepository(
            dataSource: KeychainStorage(serviceName: "nidthirdpartylogin.keychainstorage"),
            userStateRepository: InMemoryUserStateRepository()
        )
    }

    @Test("앱 로그인으로 발급받은 AT를 이후에 가져왔을 때 동일한지 확인한다. 인가 코드로 받은 AT가 키체인에 잘 저장되는지 확인하기 위함.")
    func issueAccessTokenWithAppAndCheckCurrentAccessToken() async throws {
        let tokenRepository = makeTokenRepository()
        let fetchTokenUseCase = FetchToken(tokenRepository: tokenRepository)
        let appLoginUseCase = PerformAppLogin(
            authorizationCodeRepository: MockAppAuthCodeRepo(),
            issueAccessToken: IssueAccessToken(loginResultRepository: MockLoginResultRepository(), tokenRepository: tokenRepository),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator(),
            stateGenerator: FixedStateGenerator()
        )

        defer { tokenRepository.removeToken(forKey: Self.mockClientId) }

        let incomingURL = URL(
            string: "\(Self.mockUrlScheme)://\(Constant.naverAppIncomingURLPage)?authCode=mockAuthCode&state=\(FixedStateGenerator.value)"
        )!

        let tokenStringFromCallback: String? = await withCheckedContinuation { continuation in
            _ = appLoginUseCase.createAndExecuteProcess(
                requestValue: .init(
                    clientId: Self.mockClientId,
                    callbackMethod: .urlScheme(Self.mockUrlScheme),
                    appName: "MyMockAppName",
                    scopes: [.profile],
                    nonce: nil
                ),
                callback: { continuation.resume(returning: (try? $0.get())?.accessToken.tokenString) }
            )

            _ = appLoginUseCase.handleURL(incomingURL)
        }

        let tokenStringFromCallbackValue = try #require(tokenStringFromCallback)
        let tokenFromStorage = try #require(fetchTokenUseCase.accessToken(clientId: Self.mockClientId))
        #expect(tokenStringFromCallbackValue == tokenFromStorage.tokenString)
    }

    @Test("웹 로그인으로 발급받은 AT를 이후에 가져왔을 때 동일한지 확인한다. 인가 코드로 받은 AT가 키체인에 잘 저장되는지 확인하기 위함.")
    func issueAccessTokenWithWebAndCheckCurrentAccessToken() async throws {
        let tokenRepository = makeTokenRepository()
        let fetchTokenUseCase = FetchToken(tokenRepository: tokenRepository)
        let webLoginUseCase = PerformWebLogin(
            authorizationCodeRepository: MockWebAuthCodeRepo(),
            issueAccessToken: IssueAccessToken(loginResultRepository: MockLoginResultRepository(), tokenRepository: tokenRepository),
            stateGenerator: FixedStateGenerator(),
            pkceGenerator: DefaultPKCEGenerator(),
            nonceGenerator: DefaultNonceGenerator()
        )

        defer { tokenRepository.removeToken(forKey: Self.mockClientId) }

        let tokenStringFromCallback: String? = await withCheckedContinuation { continuation in
            _ = webLoginUseCase.createAndExecuteProcess(
                requestValue: .init(
                    clientId: Self.mockClientId,
                    callbackMethod: .urlScheme(Self.mockUrlScheme),
                    appName: "mockAppName",
                    scopes: [.profile],
                    nonce: nil
                ),
                callback: { continuation.resume(returning: (try? $0.get())?.accessToken.tokenString) }
            )
        }

        let tokenStringFromCallbackValue = try #require(tokenStringFromCallback)
        let tokenFromStorage = try #require(fetchTokenUseCase.accessToken(clientId: Self.mockClientId))
        #expect(tokenStringFromCallbackValue == tokenFromStorage.tokenString)
    }
}
