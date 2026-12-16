//
//  DefaultNonceGenerator.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import NidCore

protocol NonceGenerator {
    func generate() -> String
}

struct DefaultNonceGenerator: NonceGenerator {
    private struct Constant {
        static let nonceByteLength: Int = 32
    }

    func generate() -> String {
        return Data
            .generateRandomBytes(length: Constant.nonceByteLength)
            .base64URLEncodedString()
    }
}
