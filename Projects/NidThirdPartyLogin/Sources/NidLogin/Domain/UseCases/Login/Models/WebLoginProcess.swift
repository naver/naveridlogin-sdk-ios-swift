//
//  WebLoginProcess.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import NidCore
import UIKit

struct WebLoginProcess: AuthorizationContext {
    let clientID: String
    let urlScheme: String
    let state: String
    let authType: AuthType
    let pkce: PKCE
    let scopes: Set<NidScope>
    let nonce: LoginNonce
    weak var presentingViewController: UIViewController?

    var redirectURI: String { Constant.redirectURI(urlScheme: urlScheme) }
}
