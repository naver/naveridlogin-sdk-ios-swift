//
//  AppAuthCodeRequestTest.swift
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

struct AppAuthCodeRequestTest {
    private static func queryItems(scope: String, nonce: String?) throws -> [URLQueryItem] {
        try queryItems(universalLink: nil, scope: scope, nonce: nonce)
    }

    private static func queryItems(universalLink: URL?, scope: String, nonce: String?) throws -> [URLQueryItem] {
        let request = AppAuthCodeRequest(
            parameters: .init(
                callbackMethod: try CallbackMethod(urlScheme: "myapp", universalLink: universalLink),
                extOauthConsumerKey: "abcd",
                extAppName: "TestApp",
                authType: .default,
                extSdkVersion: "5.2.0",
                codeChallenge: "challengeValue",
                scope: scope,
                nonce: nonce,
                state: "stateValue"
            )
        )

        let url = try #require(URLGenerator.generateURL(request))
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        return try #require(components.queryItems)
    }

    @Test("네이버앱 로그인 요청 URL에 state가 포함되는지 확인한다.")
    func stateTest() throws {
        let queryItems = try Self.queryItems(scope: "profile", nonce: nil)

        #expect(queryItems.contains { $0.name == "state" && $0.value == "stateValue" })
    }

    @Test("네이버앱 로그인 요청 URL에 SDK 버전이 포함되는지 확인한다.")
    func extSdkVersionTest() throws {
        let queryItems = try Self.queryItems(scope: "profile", nonce: nil)

        #expect(queryItems.contains { $0.name == "extSdkVersion" && $0.value == "5.2.0" })
    }

    @Test("네이버앱 로그인 요청 URL에 PKCE 파라미터가 포함되는지 확인한다.")
    func pkceParametersTest() throws {
        let queryItems = try Self.queryItems(scope: "profile", nonce: nil)

        #expect(queryItems.contains { $0.name == "code_challenge" && $0.value == "challengeValue" })
        #expect(queryItems.contains { $0.name == "code_challenge_method" && $0.value == "S256" })
    }

    @Test("OIDC 요청에 scope와 nonce가 함께 실리는지 확인한다.")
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

    @Test("callbackScheme 에는 스킴에 authorize 경로를 붙인 redirect URI 를 실는다.")
    func callbackSchemeCarriesRedirectURITest() throws {
        let queryItems = try Self.queryItems(scope: "profile", nonce: nil)

        #expect(queryItems.contains { $0.name == "callbackScheme" && $0.value == "myapp://oauth2redirect" })
    }

    @Test("Universal Link 를 설정하면 callbackUniversalLink 가 스킴과 함께 실린다.")
    func universalLinkIncludedTest() throws {
        let queryItems = try Self.queryItems(
            universalLink: URL(string: "https://www.naver.com/sdk/callback"),
            scope: "profile",
            nonce: nil
        )

        #expect(queryItems.contains { $0.name == "callbackScheme" && $0.value == "myapp://oauth2redirect" })
        #expect(queryItems.contains { $0.name == "callbackUniversalLink" && $0.value == "https://www.naver.com/sdk/callback" })
    }

    @Test("Universal Link 가 없으면 callbackUniversalLink 파라미터가 빠진다.")
    func universalLinkOmittedTest() throws {
        let queryItems = try Self.queryItems(scope: "profile", nonce: nil)

        #expect(queryItems.contains { $0.name == "callbackUniversalLink" } == false)
    }
}
