//
//  WebAuthCodeRequest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import NidCore
import NetworkKit

struct WebAuthCodeRequest: URLConvertible {
    struct AuthCodeRequestParameters {
        let clientId: String
        let responseType: String = "code"
        let redirectURI: String
        let state: String
        let codeChallenge: String
        let codeChallengeMethod: String = "S256"
        let scope: String
        let nonce: String?
        let locale: String
        let oauthOS: String
        let version: String
        let prompt: String?

        init(
            clientId: String,
            urlScheme: String,
            state: String,
            codeChallenge: String,
            scope: String,
            nonce: String?,
            locale: String,
            oauthOS: String,
            authType: AuthType,
            moduleVersion: String
        ) {
            self.clientId = clientId
            self.redirectURI = Constant.redirectURI(urlScheme: urlScheme)
            self.state = state
            self.codeChallenge = codeChallenge
            self.scope = scope
            self.nonce = nonce
            self.locale = locale
            self.oauthOS = oauthOS
            self.prompt = authType.promptValue
            self.version = "ios-\(moduleVersion)"
        }

        func params() -> [String: Any] {
            var params = [
                "client_id": clientId,
                "response_type": responseType,
                "redirect_uri": redirectURI,
                "state": state,
                "code_challenge": codeChallenge,
                "code_challenge_method": codeChallengeMethod,
                "scope": scope,
                "locale": locale,
                "oauth_os": oauthOS,
                "version": version
            ]

            if let nonce {
                params["nonce"] = nonce
            }

            if let prompt {
                params["prompt"] = prompt
            }

            return params
        }
    }

    let baseURLString: String = Constant.nidOAuthBaseURL.absoluteString
    let path: [String] = [Constant.nidOAuthAuthorizePath]
    let parameters: [String: Any]

    init(parameters: AuthCodeRequestParameters) {
        self.parameters = parameters.params()
    }
}
