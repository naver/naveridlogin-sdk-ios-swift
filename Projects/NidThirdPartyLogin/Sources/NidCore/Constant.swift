//
//  Constant.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation

package struct Constant {
    package static let naverAppThirdLoginScheme = "naversearchthirdlogin"
    package static let naverAppLoginVersion = "14"
    package static var naverAppAuthCodeRequestURLString = "\(Constant.naverAppThirdLoginScheme)://thirdPartyLogin"
    package static let naverAppIncomingURLPage = "thirdPartyLoginResult"
    package static let nidOAuthBaseURL = URL(string: "https://nid.naver.com/oauth2/")!
    package static let nidOpenAPIBaseURL = URL(string: "https://openapi.naver.com/v1/nid/")!
    package static let nidOAuthAuthorizePath = "authorize"
    package static let keychainServiceName = "\(String(describing: Bundle.main.bundleIdentifier)).nidthirdpartylogin.keychainservice"

    package static func redirectURI(urlScheme: String) -> String {
        "\(urlScheme)://oauth2redirect"
    }
}
