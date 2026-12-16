//
//  ClientInfoRepository.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import NidCore
package struct ClientInfo {
    package let clientId: String
    package let callbackMethod: CallbackMethod
    package let appName: String

    package init(
        clientId: String,
        callbackMethod: CallbackMethod,
        appName: String
    ) {
        self.clientId = clientId
        self.callbackMethod = callbackMethod
        self.appName = appName
    }
}

package protocol ClientInfoRepository {
    func load() throws -> ClientInfo
    func save(_ clientInfo: ClientInfo)
}
