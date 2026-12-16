//
//  FetchToken.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import NidCore

package final class FetchToken {
    private let tokenRepository: TokenRepository

    package init(tokenRepository: TokenRepository) {
        self.tokenRepository = tokenRepository
    }

    package func accessToken(clientId: String) -> AccessToken? {
        return tokenRepository.accessToken(for: clientId)
    }
}
