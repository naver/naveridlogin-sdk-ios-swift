//
//  LoginRequestValue.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import NidCore
import UIKit

package enum AuthType {
    case `default`
    case reauthenticate
    case reprompt

    var value: String? {
        switch self {
        case .default: return nil
        case .reprompt: return "reprompt"
        case .reauthenticate: return "reauthenticate"
        }
    }

    var promptValue: String? {
        switch self {
        case .default: return nil
        case .reprompt: return "consent"
        case .reauthenticate: return "login"
        }
    }
}

package struct LoginRequestValue {
    let clientId: String
    let callbackMethod: CallbackMethod
    let appName: String
    let authType: AuthType
    let scopes: Set<NidScope>
    let nonce: String?
    weak var presentingViewController: UIViewController?

    package init(
        clientId: String,
        callbackMethod: CallbackMethod,
        appName: String,
        authType: AuthType = .default,
        scopes: Set<NidScope>,
        nonce: String?,
        presentingViewController: UIViewController? = nil
    ) {
        self.clientId = clientId
        self.callbackMethod = callbackMethod
        self.appName = appName
        self.authType = authType
        self.scopes = scopes
        self.nonce = nonce
        self.presentingViewController = presentingViewController
    }
}
