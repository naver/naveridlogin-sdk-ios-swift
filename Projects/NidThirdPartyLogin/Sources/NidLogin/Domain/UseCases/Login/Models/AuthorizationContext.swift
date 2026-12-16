//
//  AuthorizationContext.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import NidCore

protocol AuthorizationContext: LoginProcess {
    var clientID: String { get }
    var pkce: PKCE { get }
    var nonce: LoginNonce { get }
    var redirectURI: String { get }
}

extension AuthorizationContext {
    func authorizationCodeResult(for authorizationCode: String) -> AuthorizationCodeResult {
        AuthorizationCodeResult(
            authorizationCode: authorizationCode,
            codeVerifier: pkce.codeVerifier,
            redirectURI: redirectURI,
            nonce: nonce.value
        )
    }
}
