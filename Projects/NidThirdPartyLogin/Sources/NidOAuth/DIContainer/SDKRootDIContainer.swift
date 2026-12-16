//
//  SDKRootDIContainer.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import UIKit
internal import NidLogin
internal import NetworkKit

final class SDKRootDIContainer {
    lazy var webAuthenticationService: WebAuthenticationService = {
        return ASAuthenticationService()
    }()

    lazy var network: Network = {
        return DefaultNetwork()
    }()

    lazy var localStorage: PersistentStorage = {
        return DefaultStorage(
            primaryStorage: KeychainStorage(serviceName: Constant.keychainServiceName),
            secondaryStorage: MemoryStorage()
        )
    }()

    lazy var systemInfo: SystemInfo = {
        return SystemInfo()
    }()

    func makeOAuthDIContainer() -> OAuthDIContainer {
        let dependencies = OAuthDIContainer.Dependencies(
            authenticationService: webAuthenticationService,
            network: network,
            localStorage: localStorage,
            systemInfo: systemInfo
        )
        return OAuthDIContainer(dependencies: dependencies)
    }
}
