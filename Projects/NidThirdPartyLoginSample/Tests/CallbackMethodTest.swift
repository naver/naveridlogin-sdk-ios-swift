//
//  CallbackMethodTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Testing
import Foundation
@testable import NidCore
@testable import NidLogin

struct CallbackMethodTest {
    private static let universalLink = URL(string: "https://www.naver.com/sdk/callback")!

    @Test("URL Scheme 만 설정하면 redirect_uri 는 스킴에 authorize 경로를 붙인 값이다.")
    func urlSchemeOnly() throws {
        let method = try CallbackMethod(urlScheme: "myapp", universalLink: nil)

        #expect(method.urlScheme == "myapp")
        #expect(method.universalLink == nil)
        #expect(method.redirectURI == "myapp://oauth2redirect")
    }

    @Test("Universal Link 를 설정하면 스킴은 폴백으로 남고 redirect_uri 는 Universal Link 다.")
    func universalLinkWithFallback() throws {
        let method = try CallbackMethod(urlScheme: "myapp", universalLink: Self.universalLink)

        #expect(method == .universalLink(try UniversalLink(Self.universalLink), fallbackScheme: "myapp"))
        #expect(method.urlScheme == "myapp")
        #expect(method.redirectURI == "https://www.naver.com/sdk/callback")
    }

    @Test("https·host·path 형식이 아닌 Universal Link 는 거부한다.", arguments: [
        "http://www.naver.com/sdk/callback",
        "https://user:pw@www.naver.com/sdk/callback",
        "https://www.naver.com/sdk/callback?next=evil",
        "https://www.naver.com/sdk/callback#frag",
        "myapp://callback"
    ])
    func rejectsMalformedUniversalLink(urlString: String) throws {
        let url = try #require(URL(string: urlString))

        #expect(throws: NidError.self) {
            try UniversalLink(url)
        }
        #expect(throws: NidError.self) {
            try CallbackMethod(urlScheme: "myapp", universalLink: url)
        }
    }

    @Test("Universal Link 를 쓰면 Universal Link 복귀와 스킴 폴백 복귀를 모두 받는다.", arguments: [
        "https://www.naver.com/sdk/callback?authCode=code",
        "https://WWW.NAVER.COM/SDK/Callback?authCode=code",
        "myapp://thirdPartyLoginResult?authCode=code"
    ])
    func acceptsReturnURL(urlString: String) throws {
        let method = try CallbackMethod(urlScheme: "myapp", universalLink: Self.universalLink)

        #expect(method.accepts(try #require(URL(string: urlString))))
    }

    @Test("복귀 경로가 아닌 URL 은 걸러낸다.", arguments: [
        "https://www.naver.com/other/callback?authCode=code",
        "https://evil.com/sdk/callback?authCode=code",
        "myapp://otherPage?authCode=code",
        "otherapp://thirdPartyLoginResult?authCode=code"
    ])
    func rejectsUnrelatedURL(urlString: String) throws {
        let method = try CallbackMethod(urlScheme: "myapp", universalLink: Self.universalLink)

        #expect(method.accepts(try #require(URL(string: urlString))) == false)
    }

    @Test("Universal Link 를 안 쓰면 스킴 복귀만 받는다.")
    func acceptsSchemeOnly() throws {
        let method = try CallbackMethod(urlScheme: "myapp", universalLink: nil)

        #expect(method.accepts(try #require(URL(string: "myapp://thirdPartyLoginResult?authCode=code"))))
        #expect(method.accepts(try #require(URL(string: "https://www.naver.com/sdk/callback?authCode=code"))) == false)
    }

    @Test("앱 로그인 프로세스의 토큰 교환 redirect_uri 는 복귀 경로와 같다.")
    func appLoginProcessRedirectURI() throws {
        let method = try CallbackMethod(urlScheme: "myapp", universalLink: Self.universalLink)
        let process = AppLoginProcess(
            clientID: "clientId",
            callbackMethod: method,
            appName: "app",
            authType: .default,
            pkce: DefaultPKCEGenerator().generate(),
            scopes: [.profile],
            nonce: LoginNonce(scopes: [.profile], requested: nil, generator: DefaultNonceGenerator()),
            state: "stateValue",
            presentingViewController: nil
        )

        #expect(process.redirectURI == "https://www.naver.com/sdk/callback")
        #expect(process.urlScheme == "myapp")
    }
}
