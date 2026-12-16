//
//  RevokeTokenResponse.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

struct RevokeTokenResponse: Decodable, Sendable {
    let failureResponse: CommonTokenFailureResponse?

    init(from decoder: Decoder) throws {
        failureResponse = try? CommonTokenFailureResponse(from: decoder)
    }
}
