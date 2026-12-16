//
//  PerformLogin.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import NidCore

package final class PerformLogin {
    // MARK: - Models
    package enum LoginChannel {
        case naverApp
        case inAppBrowser
    }

    // MARK: - UseCases
    private let performWebLogin: PerformWebLogin
    private let performAppLogin: PerformAppLogin

    // MARK: - Properties
    // MARK: - Initializers
    init(performWebLogin: PerformWebLogin, performAppLogin: PerformAppLogin) {
        self.performWebLogin = performWebLogin
        self.performAppLogin = performAppLogin
    }

    // MARK: - Methods
    package func execute(
        using loginChannel: LoginChannel,
        requestValue: LoginRequestValue,
        callback: @escaping (Result<LoginResult, NidError>) -> Void
    ) {
        useCase(for: loginChannel).createAndExecuteProcess(
            requestValue: requestValue,
            callback: callback
        )
    }

    package func executeForAuthorizationCode(
        using loginChannel: LoginChannel,
        requestValue: LoginRequestValue,
        callback: @escaping (Result<AuthorizationCodeResult, NidError>) -> Void
    ) {
        useCase(for: loginChannel).createAndExecuteAuthorizationCodeProcess(
            requestValue: requestValue,
            callback: callback
        )
    }

    private func useCase(for loginChannel: LoginChannel) -> any PerformLoginUseCase {
        switch loginChannel {
        case .inAppBrowser: return performWebLogin
        case .naverApp: return performAppLogin
        }
    }

    package func handleURL(_ url: URL) -> Bool {
        performAppLogin.handleURL(url)
    }
}
