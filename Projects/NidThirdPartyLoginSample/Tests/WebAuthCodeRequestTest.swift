//
//  WebAuthCodeRequestTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Testing
import Foundation
@testable import NidCore
@testable import NidLogin
@testable import NetworkKit

struct WebAuthCodeRequestTest {
    private static func queryItems(scope: String, nonce: String?, authType: AuthType = .default) throws -> [URLQueryItem] {
        let request = WebAuthCodeRequest(
            parameters: .init(
                clientId: "abcd",
                urlScheme: "myapp",
                state: "randomstate",
                codeChallenge: "challengeValue",
                scope: scope,
                nonce: nonce,
                locale: "ko",
                oauthOS: "iOS",
                authType: authType,
                moduleVersion: "5.2.0"
            )
        )

        let url = try #require(URLGenerator.generateURL(request))
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        return try #require(components.queryItems)
    }

    @Test("웹 인가코드 요청 URL에 PKCE 파라미터가 포함되는지 확인한다.")
    func pkceParametersTest() throws {
        let queryItems = try Self.queryItems(scope: "profile", nonce: nil)

        #expect(queryItems.contains { $0.name == "code_challenge" && $0.value == "challengeValue" })
        #expect(queryItems.contains { $0.name == "code_challenge_method" && $0.value == "S256" })
    }

    @Test("OIDC 인가 요청에 scope와 nonce가 함께 실리는지 확인한다.")
    func oidcParametersTest() throws {
        let queryItems = try Self.queryItems(scope: "openid profile", nonce: "nonceValue")

        #expect(queryItems.contains { $0.name == "scope" && $0.value == "openid profile" })
        #expect(queryItems.contains { $0.name == "nonce" && $0.value == "nonceValue" })
    }

    @Test("nonce가 없으면 파라미터에서 빠지는지 확인한다.")
    func nonceOmittedWhenNotGivenTest() throws {
        let queryItems = try Self.queryItems(scope: "profile", nonce: nil)

        #expect(queryItems.contains { $0.name == "scope" && $0.value == "profile" })
        #expect(queryItems.contains { $0.name == "nonce" } == false)
    }

    @Test("authType이 OIDC prompt 파라미터로 바뀌는지 확인한다.", arguments: [
        (AuthType.reprompt, "consent"),
        (AuthType.reauthenticate, "login")
    ])
    func authTypeMappedToPromptTest(authType: AuthType, prompt: String) throws {
        let queryItems = try Self.queryItems(scope: "openid", nonce: nil, authType: authType)

        #expect(queryItems.contains { $0.name == "prompt" && $0.value == prompt })
        #expect(queryItems.contains { $0.name == "auth_type" } == false)
    }

    @Test("기본 authType이면 prompt가 빠지는지 확인한다.")
    func promptOmittedForDefaultAuthTypeTest() throws {
        let queryItems = try Self.queryItems(scope: "openid", nonce: nil)

        #expect(queryItems.contains { $0.name == "prompt" } == false)
    }
}

struct NidScopeTest {
    @Test("scope가 정렬된 공백 구분 문자열로 조립되는지 확인한다.")
    func scopesAreJoined() {
        #expect(Set<NidScope>([.profile]).parameterValue == "profile")
        #expect(Set<NidScope>([.profile, .openid]).parameterValue == "openid profile")
        #expect(Set<NidScope>([.openid, .custom("email"), .profile]).parameterValue == "email openid profile")
    }

    @Test("같은 값을 가리키는 scope가 하나로 합쳐지는지 확인한다.")
    func scopesWithSameValueAreDeduplicated() {
        #expect(Set<NidScope>([.profile, .custom("profile"), .openid]).parameterValue == "openid profile")
    }

    @Test("openid가 있을 때만 id_token을 기대하는지 확인한다.")
    func expectsIDTokenOnlyWithOpenID() {
        #expect(Set<NidScope>([.openid]).expectsIDToken)
        #expect(Set<NidScope>([.custom("openid")]).expectsIDToken)
        #expect(Set<NidScope>([.profile]).expectsIDToken == false)
    }

    @Test("한 custom에 여러 scope가 들어와도 개별 scope로 다루는지 확인한다.")
    func customScopeWithMultipleValuesIsSplit() {
        #expect(Set<NidScope>([.custom("openid profile")]).expectsIDToken)
        #expect(Set<NidScope>([.custom("openid profile")]).parameterValue == "openid profile")
        #expect(Set<NidScope>([.custom("openid profile"), .profile]).parameterValue == "openid profile")
        #expect(Set<NidScope>([.custom("")]).parameterValue == "")
    }
}
