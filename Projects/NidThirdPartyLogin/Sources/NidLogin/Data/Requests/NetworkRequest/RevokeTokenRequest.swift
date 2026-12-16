//
//  RevokeTokenRequest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//
import Foundation
import NetworkKit
import NidCore

struct RevokeTokenRequest: Request {
    typealias Response = RevokeTokenResponse

    let baseUrl: URL = Constant.nidOAuthBaseURL
    let path: String = "revoke"
    let header: NetworkKit.HTTPHeaders
    let method: NetworkKit.HTTPMethod = .post
    let parameters: NetworkKit.Parameters

    init(clientId: String, token: String, userAgent: String) {
        self.parameters = [
            "client_id": clientId,
            "token": token,
            "token_type_hint": "access_token"
        ]

        self.header = .init()
            .with(.contentType(.formUrlEncoded))
            .with(.userAgent(userAgent))
    }
}
