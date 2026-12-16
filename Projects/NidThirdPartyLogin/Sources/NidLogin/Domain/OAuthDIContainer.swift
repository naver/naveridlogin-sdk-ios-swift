//
//  OAuthDIContainer.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import NetworkKit

package final class OAuthDIContainer {
    package struct Dependencies {
        let authenticationService: WebAuthenticationService
        let network: Network
        let localStorage: PersistentStorage
        let systemInfo: SystemInfo

        package init(
            authenticationService: WebAuthenticationService,
            network: Network,
            localStorage: PersistentStorage,
            systemInfo: SystemInfo
        ) {
            self.authenticationService = authenticationService
            self.network = network
            self.localStorage = localStorage
            self.systemInfo = systemInfo
        }
    }

    private let dependencies: Dependencies
    private lazy var userStateRepository: DefaultuserStateRepository = {
        DefaultuserStateRepository(persistentStorage: UserDefaultsStorage())
    }()
    private lazy var tokenRepository: DefaultTokenRepository = {
        DefaultTokenRepository(
            dataSource: dependencies.localStorage,
            userStateRepository: makeUserStateRepository()
        )
    }()

    package init(dependencies: Dependencies) {
        self.dependencies = dependencies
    }
}

// MARK: - Use Cases
extension OAuthDIContainer {
    package func makePerformLogin() -> PerformLogin {
        PerformLogin(
            performWebLogin: makePerformWebLogin(),
            performAppLogin: makePerformAppLogin()
        )
    }

    private func makePerformWebLogin() -> PerformWebLogin {
        return PerformWebLogin(
            authorizationCodeRepository: makeAuthCodeRepository(),
            issueAccessToken: makeIssueAccessToken(),
            stateGenerator: makeStateGenerator(),
            pkceGenerator: makePKCEGenerator(),
            nonceGenerator: makeNonceGenerator()
        )
    }

    private func makePerformAppLogin() -> PerformAppLogin {
        return PerformAppLogin(
            authorizationCodeRepository: makeAppAuthCodeRepository(),
            issueAccessToken: makeIssueAccessToken(),
            pkceGenerator: makePKCEGenerator(),
            nonceGenerator: makeNonceGenerator(),
            stateGenerator: makeStateGenerator()
        )
    }

    package func makeFetchClientInfo() -> ManageClientInfo {
        return ManageClientInfo(clientInfoRepository: makeClientInfoRepository())
    }

    package func makeFetchToken() -> FetchToken {
        return FetchToken(tokenRepository: makeTokenRepository())
    }

    package func makePerformLogout() -> PerformLogout {
        return PerformLogout(tokenRepository: makeTokenRepository())
    }

    package func makeDisconnectAccount() -> DisconnectAccount {
        return DisconnectAccount(
            performLogout: makePerformLogout(),
            loginResultRepository: makeLoginResultRepository()
        )
    }

    package func makeVerifyAccessToken() -> VerifyAccessToken {
        return VerifyAccessToken(
            accessTokenVerificationRepository: makeAPIRepository()
        )
    }

    package func makeFetchUserProfile() -> FetchUserProfile {
        return FetchUserProfile(
            userProfileRepository: makeAPIRepository()
        )
    }

    package func makePerformInitialSetUp() -> PerformInitialSetUp {
        return PerformInitialSetUp(listeners: [makeTokenRepository()], userStateRepository: makeUserStateRepository())
    }
}

// MARK: - Repositories
extension OAuthDIContainer {
    private func makeClientInfoRepository() -> ClientInfoRepository {
        return DefaultClientInfoRepository()
    }

    private func makeAppAuthCodeRepository() -> AppAuthorizationCodeRepository {
        return DefaultAppAuthorizationCodeRepository(systemInfo: dependencies.systemInfo)
    }

    private func makeUserStateRepository() -> DefaultuserStateRepository {
        return self.userStateRepository
    }

    private func makeAuthCodeRepository() -> WebAuthorizationCodeRepository {
        return DefaultWebAuthorizationCodeRepository(
            authenticationService: dependencies.authenticationService,
            systemInfo: dependencies.systemInfo
        )
    }

    private func makeLoginResultRepository() -> LoginResultRepository {
        return DefaultLoginResultRepository(network: dependencies.network, systemInfo: dependencies.systemInfo)
    }

    private func makeTokenRepository() -> DefaultTokenRepository {
        return self.tokenRepository
    }

    private func makeStateGenerator() -> DefaultStateGenerator {
        return DefaultStateGenerator()
    }

    private func makeIssueAccessToken() -> IssueAccessToken {
        return IssueAccessToken(
            loginResultRepository: makeLoginResultRepository(),
            tokenRepository: makeTokenRepository()
        )
    }

    private func makeNonceGenerator() -> NonceGenerator {
        return DefaultNonceGenerator()
    }

    private func makePKCEGenerator() -> PKCEGenerator {
        return DefaultPKCEGenerator()
    }

    private func makeAPIRepository() -> DefaultOpenAPIRepository {
        return DefaultOpenAPIRepository(network: dependencies.network, systemInfo: dependencies.systemInfo)
    }
}
