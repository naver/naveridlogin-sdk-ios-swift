//
//  DefaultLoginResultRepository.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import NetworkKit
import NidCore

final class DefaultLoginResultRepository: LoginResultRepository {
    private let network: Network
    private let systemInfo: SystemInfo

    init(network: Network, systemInfo: SystemInfo) {
        self.network = network
        self.systemInfo = systemInfo
    }

    func requestAccessToken(
        clientId: String,
        authCode: String,
        codeVerifier: String,
        redirectURI: String,
        callback: @escaping (Result<LoginResult, NidError>) -> Void
    ) {
        let request = IssueAccessTokenRequest(
            clientId: clientId,
            authCode: authCode,
            codeVerifier: codeVerifier,
            redirectURI: redirectURI,
            userAgent: systemInfo.userAgent()
        )

        network.send(request, completion: { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let output):
                do {
                    let successResponse = try self.toSuccessResponse(response: output.response)
                    callback(.success(successResponse.toDomain()))
                } catch let error as NidError {
                       callback(.failure(error))
                } catch {
                    callback(.failure(.serverError(.networkError(error))))
                }
            case .failure(let error):
                callback(.failure(.serverError(.networkError(error))))
            }
        })
    }

    func revokeOAuthConnection(
        clientId: String,
        accessToken: String,
        callback: @escaping (Result<Void, NidError>) -> Void
    ) {
        let request = RevokeTokenRequest(
            clientId: clientId,
            token: accessToken,
            userAgent: systemInfo.userAgent()
        )

        network.send(request, completion: { result in
            switch result {
            case .success(let output):
                guard output.statusCode != 200 else {
                    callback(.success(()))
                    return
                }

                guard let failureResponse = output.response.failureResponse else {
                    NidLogger.log("Token revocation failed with status code \(output.statusCode)", level: .error)
                    callback(.failure(.serverError(.invalidResponseFormat)))
                    return
                }

                callback(.failure(.serverError(.authError(
                    errorCode: failureResponse.errorCode,
                    errorDescription: failureResponse.description
                ))))
            case .failure(let error):
                callback(.failure(.serverError(.networkError(error))))
            }
        })
    }
}

extension DefaultLoginResultRepository {
    private func toSuccessResponse<S: ResultResponse>(response: S) throws(NidError) -> S.Success {
        if let failureResponse = response.failureResponse, response.successResponse == nil {
            throw NidError.serverError(.authError(
                errorCode: failureResponse.errorCode,
                errorDescription: failureResponse.description
            ))
        }

        if let successResponse = response.successResponse, response.failureResponse == nil {
            return successResponse
        }

        throw .serverError(.invalidResponseFormat)
    }
}
