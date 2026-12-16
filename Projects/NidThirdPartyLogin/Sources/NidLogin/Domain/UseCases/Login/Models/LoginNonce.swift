//
//  LoginNonce.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import NidCore

struct LoginNonce {
    let value: String?

    /// 제휴앱이 넣은 값을 우선하고, 없으면 SDK가 만든다. openid를 요청하지 않았으면 보내지 않는다.
    init(scopes: Set<NidScope>, requested: String?, generator: NonceGenerator) {
        guard scopes.expectsIDToken else {
            value = nil
            return
        }

        if let requested, !requested.isEmpty {
            value = requested
        } else {
            value = generator.generate()
        }
    }

    func validating(_ loginResult: LoginResult) -> Result<LoginResult, NidError> {
        guard let value else {
            return .success(loginResult)
        }

        guard loginResult.idToken?.nonce == value else {
            return .failure(
                .serverError(.invalidNonce(expected: value, actual: loginResult.idToken?.nonce))
            )
        }

        return .success(loginResult)
    }
}
