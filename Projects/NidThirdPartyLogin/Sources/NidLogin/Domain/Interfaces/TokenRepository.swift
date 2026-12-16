//
//  TokenRepository.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import NidCore

package protocol TokenRepository {
    func accessToken(for: String) -> AccessToken?
    func updateAccessToken(forKey: String, _ accessToken: AccessToken) throws
    func removeToken(forKey: String) throws
}
