//
//  LoginResult.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation

public struct LoginResult {
    public let accessToken: AccessToken
    public let idToken: IDToken?

    package init(accessToken: AccessToken, idToken: IDToken?) {
        self.accessToken = accessToken
        self.idToken = idToken
    }
}
