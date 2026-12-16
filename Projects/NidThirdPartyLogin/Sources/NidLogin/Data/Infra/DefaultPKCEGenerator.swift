//
//  DefaultPKCEGenerator.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import CryptoKit
import NidCore

struct PKCE {
    let codeVerifier: String
    let codeChallenge: String
    let method: String = "S256"
}

protocol PKCEGenerator {
    func generate() -> PKCE
}

struct DefaultPKCEGenerator: PKCEGenerator {
    private struct Constant {
        // 32바이트 → base64url 43자. RFC 7636 §4.1 code_verifier 최소 길이
        static let verifierByteLength: Int = 32
    }

    init() {}

    func generate() -> PKCE {
        let codeVerifier = Data
            .generateRandomBytes(length: Constant.verifierByteLength)
            .base64URLEncodedString()
        return PKCE(
            codeVerifier: codeVerifier,
            codeChallenge: codeChallenge(for: codeVerifier)
        )
    }

    func codeChallenge(for codeVerifier: String) -> String {
        let digest = SHA256.hash(data: Data(codeVerifier.utf8))
        return Data(digest).base64URLEncodedString()
    }
}
