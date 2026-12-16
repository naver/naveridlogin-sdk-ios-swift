//
//  AppSettings.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI
import NidThirdPartyLogin

/// 설정 화면에서 고르는 값들. 고를 때마다 UserDefaults 에 그대로 영속한다.
@MainActor
final class AppSettings: ObservableObject {
    @Stored("showsAPIPath") var showsAPIPath = false
    @Stored("tokenExpanded") var tokenExpanded = true
    @Stored("appLocale") var appLocale: AppLocale = .system
    @Stored("loginBehavior") var loginBehavior: LoginBehavior = .appPreferredWithInAppBrowserFallback
    @Stored("scopeProfile") var includesProfileScope = true
    @Stored("scopeOpenID") var includesOpenIDScope = true
    @Stored("customScope") var customScope = ""
    @Stored("nonceText") var nonceText = ""
    @Stored("usesUniversalLink") var usesUniversalLink = true

    var universalLink: URL? {
        usesUniversalLink ? ClientConfiguration.universalLink : nil
    }

    static let universalLinkAtLaunch: URL? = {
        guard UserDefaults.standard.object(forKey: "usesUniversalLink") as? Bool ?? true else { return nil }
        return ClientConfiguration.universalLink
    }()

    /// 고른 scope·nonce 로 로그인 옵션을 만든다. 아무것도 안 고르면 SDK 기본값과 같은 profile 만 보낸다.
    var loginOptions: LoginOptions {
        var scopes: Set<NidScope> = []
        if includesProfileScope { scopes.insert(.profile) }
        if includesOpenIDScope { scopes.insert(.openid) }
        customScope.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.isEmpty == false }
            .forEach { scopes.insert(.custom($0)) }
        if scopes.isEmpty { scopes = [.profile] }

        let nonce = nonceText.trimmingCharacters(in: .whitespaces)
        return LoginOptions(scopes: scopes, nonce: nonce.isEmpty ? nil : nonce)
    }
}
