//
//  AppAuthCodeRequest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import NidCore
import NetworkKit

struct AppAuthCodeRequest: URLConvertible {
    struct AppAuthCodeRequestParameters {
        let version: String = Constant.naverAppLoginVersion
        let callbackScheme: String
        let callbackUniversalLink: String?
        let extOauthConsumerKey: String
        let responseType: String = "code"
        let extAppName: String
        let authType: String?
        let extSdkVersion: String
        let codeChallenge: String
        let codeChallengeMethod: String = "S256"
        let scope: String
        let nonce: String?
        let state: String

        init(
            callbackMethod: CallbackMethod,
            extOauthConsumerKey: String,
            extAppName: String,
            authType: AuthType,
            extSdkVersion: String,
            codeChallenge: String,
            scope: String,
            nonce: String?,
            state: String
        ) {
            self.callbackScheme = Constant.redirectURI(urlScheme: callbackMethod.urlScheme)
            self.callbackUniversalLink = callbackMethod.universalLink?.absoluteString
            self.extOauthConsumerKey = extOauthConsumerKey
            self.extAppName = extAppName
            self.authType = authType.value
            self.extSdkVersion = extSdkVersion
            self.codeChallenge = codeChallenge
            self.scope = scope
            self.nonce = nonce
            self.state = state
        }

        func params() -> [String: Any] {
            var params = [
                "version": version,
                "callbackScheme": callbackScheme,
                "extOauthConsumerKey": extOauthConsumerKey,
                "response_type": responseType,
                "extAppName": extAppName,
                "extSdkVersion": extSdkVersion,
                "code_challenge": codeChallenge,
                "code_challenge_method": codeChallengeMethod,
                "scope": scope,
                "state": state
            ]

            if let callbackUniversalLink {
                params["callbackUniversalLink"] = callbackUniversalLink
            }

            if let nonce {
                params["nonce"] = nonce
            }

            if let authType {
                params["authType"] = authType
            }

            return params
        }
    }

    let baseURLString: String = Constant.naverAppAuthCodeRequestURLString
    let path: [String] = []
    let parameters: [String: Any]

    init(parameters: AppAuthCodeRequestParameters) {
        self.parameters = parameters.params()
    }
}
