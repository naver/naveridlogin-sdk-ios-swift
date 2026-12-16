//
//  IDTokenFixture.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation

func makeIDToken(nonce: String?) -> String {
    func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    var payload: [String: Any] = ["iss": "https://nid.naver.com", "sub": "user", "exp": 1_700_000_600]
    if let nonce {
        payload["nonce"] = nonce
    }

    let header = base64URL(try! JSONSerialization.data(withJSONObject: ["alg": "RS256", "typ": "JWT"]))
    return "\(header).\(base64URL(try! JSONSerialization.data(withJSONObject: payload))).signature-not-verified"
}
