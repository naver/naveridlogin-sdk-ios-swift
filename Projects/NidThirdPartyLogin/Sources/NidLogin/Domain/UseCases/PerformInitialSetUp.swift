//
//  PerformInitialSetUp.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import NidCore

package protocol FirstLaunchListener {
    func setIsFirstLaunch(to: Bool)
}

package protocol UserStateRepository {
    func isFirstLaunch() -> Bool
    func setIsNotFirstLaunch()
    func didRemoveLegacyRefreshToken() -> Bool
    func setDidRemoveLegacyRefreshToken()
}

package final class PerformInitialSetUp {
    private let listeners: [FirstLaunchListener]
    private let userStateRepository: UserStateRepository

    package init(listeners: [FirstLaunchListener], userStateRepository: UserStateRepository) {
        self.listeners = listeners
        self.userStateRepository = userStateRepository
    }

    // userStateRepo를 통해서 앱 설치 후 first launch인지 확인하고, notify를 수행한다.
    // 이후 first launch가 아닌 상태로 업데이트한다.
    package func prepare() {
        let isFirstLaunch = userStateRepository.isFirstLaunch()

        listeners
            .forEach { listener in
                listener.setIsFirstLaunch(to: isFirstLaunch)
            }

        if isFirstLaunch {
            userStateRepository.setIsNotFirstLaunch()
        }
    }
}
