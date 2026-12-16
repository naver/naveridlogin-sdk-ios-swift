//
//  PKCEGeneratorTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import Testing
@testable import NidLogin

struct PKCEGeneratorTest {
    let generator = DefaultPKCEGenerator()

    // RFC 7636 부록 B 테스트 벡터
    @Test
    func rfc7636AppendixBTestVector() {
        let codeVerifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
        let expectedChallenge = "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"

        #expect(generator.codeChallenge(for: codeVerifier) == expectedChallenge)
    }

    @Test
    func codeVerifierLengthAndCharacterSet() {
        let unreserved = CharacterSet(
            charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
        )

        for _ in 0..<100 {
            let pkce = generator.generate()
            #expect((43...128).contains(pkce.codeVerifier.count))
            #expect(pkce.codeVerifier.unicodeScalars.allSatisfy { unreserved.contains($0) })
        }
    }

    @Test
    func codeChallengeMatchesVerifier() {
        for _ in 0..<100 {
            let pkce = generator.generate()
            #expect(pkce.codeChallenge == generator.codeChallenge(for: pkce.codeVerifier))
            #expect(pkce.method == "S256")
        }
    }

    @Test
    func codeChallengeIsBase64URLWithoutPadding() {
        let pkce = generator.generate()
        #expect(!pkce.codeChallenge.contains("+"))
        #expect(!pkce.codeChallenge.contains("/"))
        #expect(!pkce.codeChallenge.contains("="))
        #expect(pkce.codeChallenge.count == 43)
    }

    @Test
    func generatedVerifiersAreUnique() {
        let verifiers = (0..<100).map { _ in generator.generate().codeVerifier }
        #expect(Set(verifiers).count == verifiers.count)
    }
}
