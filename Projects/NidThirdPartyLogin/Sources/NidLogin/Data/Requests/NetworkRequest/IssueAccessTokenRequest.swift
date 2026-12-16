//
//  IssueAccessTokenRequest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import NetworkKit
import NidCore

struct IssueAccessTokenRequest: Request {
    typealias Response = IssueAccessTokenResponse

    let baseUrl: URL = Constant.nidOAuthBaseURL
    let path: String = "token"
    let header: NetworkKit.HTTPHeaders
    let method: NetworkKit.HTTPMethod = .post
    let parameters: NetworkKit.Parameters

    init(
        clientId: String,
        authCode: String,
        codeVerifier: String,
        redirectURI: String,
        userAgent: String
    ) {
        self.parameters = [
            "grant_type": GrantType.authorizationCode.rawValue,
            "client_id": clientId,
            "code": authCode,
            "code_verifier": codeVerifier,
            "redirect_uri": redirectURI
        ]
        self.header = .init()
            .with(.contentType(.formUrlEncoded))
            .with(.userAgent(userAgent))
    }
}
