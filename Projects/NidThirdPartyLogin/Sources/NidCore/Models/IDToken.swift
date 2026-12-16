//
//  IDToken.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation

/// OIDC ID Token (JWT). payload의 claim만 파싱하며 서명 검증은 수신 측의 몫이다.
public struct IDToken {
    public let rawValue: String
    public let claims: [String: Any]

    public var nonce: String? {
        claims["nonce"] as? String
    }

    public var expiresAt: Date? {
        (claims["exp"] as? TimeInterval).map(Date.init(timeIntervalSince1970:))
    }

    // OIDC Core §2에서 exp는 필수 claim이라 없으면 만료로 간주한다
    public var isExpired: Bool {
        guard let expiresAt else { return true }
        return expiresAt < Date()
    }

    package init?(rawValue: String) {
        let segments = rawValue.components(separatedBy: ".")
        guard segments.count == 3,
              let payloadData = Data(base64URLEncoded: segments[1]),
              let claims = (try? JSONSerialization.jsonObject(with: payloadData)) as? [String: Any]
        else {
            return nil
        }
        self.rawValue = rawValue
        self.claims = claims
    }
}
