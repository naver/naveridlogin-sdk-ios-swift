//
//  AuthorizationCodeResult.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

public struct AuthorizationCodeResult {
    public let authorizationCode: String
    public let codeVerifier: String
    public let redirectURI: String
    public let nonce: String?

    package init(authorizationCode: String, codeVerifier: String, redirectURI: String, nonce: String?) {
        self.authorizationCode = authorizationCode
        self.codeVerifier = codeVerifier
        self.redirectURI = redirectURI
        self.nonce = nonce
    }
}
