//
//  SampleAction.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI

/// 화면에 노출할 SDK 호출 하나. 여기에는 "무엇을 보여줄지"만 두고,
/// 실제 실행은 client 를 가진 `DemoViewModel` 이 맡는다.
enum SampleAction: String, CaseIterable, Identifiable {
    case login
    case reprompt
    case reauthenticate
    case verifyAccessToken
    case verifyIDToken
    case userProfile
    case logout
    case disconnect

    var id: String { rawValue }

    /// 행 아래에 적는 “실제로 무엇을 부르는가”.
    enum Trace {
        case endpoint(method: String, url: String)
        case local(LocalizedStringKey)
    }

    enum Section: String, CaseIterable, Identifiable {
        case authentication
        case apiCall
        case session

        var id: String { rawValue }

        var title: LocalizedStringKey {
            switch self {
            case .authentication: "section.authentication"
            case .apiCall: "section.apiCall"
            case .session: "section.session"
            }
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .login: "action.login"
        case .reprompt: "action.reprompt"
        case .reauthenticate: "action.reauthenticate"
        case .verifyAccessToken: "action.verifyAccessToken"
        case .verifyIDToken: "action.verifyIDToken"
        case .userProfile: "action.userProfile"
        case .logout: "action.logout"
        case .disconnect: "action.disconnect"
        }
    }

    var trace: Trace {
        switch self {
        case .login: .endpoint(method: "POST", url: "nid.naver.com/oauth2/token")
        case .reprompt: .local("trace.reprompt")
        case .reauthenticate: .local("trace.reauthenticate")
        case .verifyAccessToken: .endpoint(method: "GET", url: "openapi.naver.com/v1/nid/verify")
        case .verifyIDToken: .endpoint(method: "GET", url: "nid.naver.com/oauth2/jwks")
        case .userProfile: .endpoint(method: "GET", url: "openapi.naver.com/v1/nid/me")
        case .logout: .local("trace.logout")
        case .disconnect: .endpoint(method: "POST", url: "nid.naver.com/oauth2.0/revoke")
        }
    }

    var section: Section {
        switch self {
        case .login, .reprompt, .reauthenticate: .authentication
        case .verifyAccessToken, .verifyIDToken, .userProfile: .apiCall
        case .logout, .disconnect: .session
        }
    }

    /// 되돌릴 수 없는 동작. 버튼을 빨강으로 그린다.
    var isDestructive: Bool {
        switch self {
        case .disconnect: true
        default: false
        }
    }

    /// 리스트에 그리는 항목들. `login` 은 계정 카드에서 부르므로 리스트에서 뺀다.
    static func actions(in section: Section) -> [SampleAction] {
        allCases.filter { $0.section == section && $0 != .login }
    }
}
