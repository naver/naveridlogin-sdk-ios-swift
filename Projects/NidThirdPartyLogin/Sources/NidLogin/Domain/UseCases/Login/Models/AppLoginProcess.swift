//
//  AppLoginProcess.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import NidCore
import UIKit

struct AppLoginProcess: AuthorizationContext {
    let clientID: String
    let callbackMethod: CallbackMethod
    let appName: String
    let authType: AuthType
    let pkce: PKCE
    let scopes: Set<NidScope>
    let nonce: LoginNonce
    let state: String
    weak var presentingViewController: UIViewController?

    var urlScheme: String { callbackMethod.urlScheme }

    var redirectURI: String { callbackMethod.redirectURI }
}
