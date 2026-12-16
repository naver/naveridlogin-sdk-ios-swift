//
//  IDTokenTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import Testing
@testable import NidCore

struct IDTokenTest {
    private func base64URL(_ data: Data) -> String {
        return data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func makeJWT(payload: [String: Any]) -> String {
        let header = base64URL(try! JSONSerialization.data(withJSONObject: ["alg": "RS256", "typ": "JWT"]))
        let body = base64URL(try! JSONSerialization.data(withJSONObject: payload))
        return "\(header).\(body).signature-not-verified"
    }

    @Test
    func parseClaims() throws {
        let rawValue = makeJWT(payload: [
            "iss": "https://nid.naver.com",
            "sub": "abcdefg1234",
            "aud": "client-id",
            "exp": 1700000600,
            "iat": 1700000000,
            "nonce": "random-nonce"
        ])

        let idToken = try #require(IDToken(rawValue: rawValue))
        #expect(idToken.rawValue == rawValue)
        #expect(idToken.claims["iss"] as? String == "https://nid.naver.com")
        #expect(idToken.claims["sub"] as? String == "abcdefg1234")
        #expect(idToken.claims["aud"] as? String == "client-id")
        #expect(idToken.claims["exp"] as? Int == 1_700_000_600)
        #expect(idToken.claims["iat"] as? Int == 1_700_000_000)
        #expect(idToken.claims["nonce"] as? String == "random-nonce")
    }

    @Test
    func parseKnownVector() throws {
        // payload: {"sub":"1234567890","name":"John Doe","iat":1516239022}
        let rawValue = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9"
            + ".eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ"
            + ".SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c"

        let idToken = try #require(IDToken(rawValue: rawValue))
        #expect(idToken.claims["sub"] as? String == "1234567890")
        #expect(idToken.claims["name"] as? String == "John Doe")
        #expect(idToken.claims["iat"] as? Int == 1_516_239_022)
    }

    @Test
    func expiration() throws {
        let expired = try #require(IDToken(rawValue: makeJWT(payload: ["exp": 1_700_000_600])))
        #expect(expired.expiresAt == Date(timeIntervalSince1970: 1_700_000_600))
        #expect(expired.isExpired)

        let futureExp = Date().timeIntervalSince1970 + 1000
        let notExpired = try #require(IDToken(rawValue: makeJWT(payload: ["exp": futureExp])))
        #expect(!notExpired.isExpired)

        let noExp = try #require(IDToken(rawValue: makeJWT(payload: ["sub": "abcdefg1234"])))
        #expect(noExp.expiresAt == nil)
        #expect(noExp.isExpired)
    }

    @Test(arguments: [
        "",
        "only-one-segment",
        "two.segments",
        "a.b.c.d",
        "..",
        "header.!!!invalid-base64!!!.signature",
        "header.aGVsbG8.signature"
    ])
    func invalidFormatReturnsNil(rawValue: String) {
        #expect(IDToken(rawValue: rawValue) == nil)
    }

    @Test
    func nonObjectPayloadReturnsNil() {
        let arrayPayload = base64URL(try! JSONSerialization.data(withJSONObject: ["a", "b"]))
        #expect(IDToken(rawValue: "header.\(arrayPayload).signature") == nil)
    }
}
