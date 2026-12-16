//
//  LoginRepositoryTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Testing
@testable import NidCore
@testable import NidLogin
@testable import NetworkKit
import Foundation

struct UnsupportedResponse: MockResponseProtocol {
    var data: Data

    init(value: String) {
        self.data = value.data(using: .utf8)!
    }
}

extension IssueAccessTokenResponse: @retroactive Encodable {
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if let successResponse = successResponse {
            try container.encodeIfPresent(successResponse.accessToken, forKey: .accessToken)
            try container.encodeIfPresent(successResponse.tokenType, forKey: .tokenType)
            try container.encodeIfPresent(successResponse.expiresIn, forKey: .expiresIn)
        }

        if let failureResponse = failureResponse {
            try container.encodeIfPresent(failureResponse.errorCode, forKey: .errorCode)
            try container.encodeIfPresent(failureResponse.description, forKey: .description)
        }
    }
}

struct RevokeTokenErrorResponse: MockResponseProtocol {
    var data: Data

    init(errorCode: String, description: String) {
        self.data = """
        {
            "error": "\(errorCode)",
            "error_description": "\(description)"
        }
        """.data(using: .utf8)!
    }
}

struct IssueTokenSuccessResponse: MockResponseProtocol {
    var data: Data

    init(accessToken: String, expiresIn: Int, refreshToken: String) {
        self.data = """
        {
            "access_token": "\(accessToken)",
            "token_type": "bearer",
            "expires_in": \(expiresIn),
            "refresh_token": "\(refreshToken)"
        }
        """.data(using: .utf8)!
    }
}

struct ErrorResponse: MockResponseProtocol {
    var data: Data

    init(errorCode: String, description: String? = nil) {
        let failureResponse = CommonTokenFailureResponse(errorCode: errorCode, description: description)
        self.data = try! JSONEncoder().encode(IssueAccessTokenResponse(failureResponse: failureResponse))
    }
}

struct LoginRepositoryTest {
    @Test func requestAccessTokenFailureTest() async throws {
        let urlSession = MockURLSession(
            response: ErrorResponse(
                errorCode: "404"
            )
        )

        urlSession.networkResult = .shouldReturn404FailureStatusCode
        let repo = DefaultLoginResultRepository(
            network: DefaultNetwork(
                session: urlSession
            ),
            systemInfo: SystemInfo()
        )

        await withCheckedContinuation { continuation in
            repo.requestAccessToken(
                clientId: "abcde",
                authCode: "rerererer",
                codeVerifier: "verifier",
                redirectURI: "urlscheme://oauth2redirect",
                callback: { result in
                    switch result {
                    case .success:
                        #expect(Bool(false))
                        continuation.resume()
                    case .failure(let error):
                        let expectedError = NidError.serverError(.authError(errorCode: "404", errorDescription: nil))
                        #expect(error == expectedError)
                        continuation.resume()
                    }
                }
            )
        }
    }

    @Test("응답에 refresh_token이 남아 있어도 무시하고 액세스 토큰만 반환하는지 확인한다.")
    func requestAccessTokenIgnoresRefreshToken() async throws {
        let urlSession = MockURLSession(
            response: IssueTokenSuccessResponse(accessToken: "mockAccessToken", expiresIn: 3600, refreshToken: "mockRefreshToken")
        )
        urlSession.networkResult = .shouldReturnSuccesStatusCode
        let repo = DefaultLoginResultRepository(
            network: DefaultNetwork(
                session: urlSession
            ),
            systemInfo: SystemInfo()
        )

        let loginResult: LoginResult? = await withCheckedContinuation { continuation in
            repo.requestAccessToken(
                clientId: "abcd",
                authCode: "mockAuthCode",
                codeVerifier: "verifier",
                redirectURI: "urlscheme://oauth2redirect",
                callback: { result in
                    continuation.resume(returning: try? result.get())
                }
            )
        }

        let accessToken = try #require(loginResult?.accessToken)
        #expect(accessToken.tokenString == "mockAccessToken")
    }

    @Test("본문 없는 200 응답을 성공으로 처리하는지 확인한다.")
    func revokeOAuthConnectionSuccess() async throws {
        let urlSession = MockURLSession(response: ResponseData())
        urlSession.networkResult = .shouldReturnSuccesStatusCode
        let repo = DefaultLoginResultRepository(
            network: DefaultNetwork(
                session: urlSession
            ),
            systemInfo: SystemInfo()
        )

        await withCheckedContinuation { continuation in
            repo.revokeOAuthConnection(clientId: "abcd", accessToken: "abcAX23/+=", callback: { result in
                if case .failure = result {
                    #expect(Bool(false))
                }
                continuation.resume()
            })
        }
    }

    @Test("실패 응답의 error/error_description을 그대로 담는지 확인한다.")
    func revokeOAuthConnectionUsesServerErrorMessage() async throws {
        let urlSession = MockURLSession(
            response: RevokeTokenErrorResponse(errorCode: "invalid_request", description: "Missing required parameter.")
        )
        urlSession.networkResult = .shouldReturn(statusCode: 400)
        let repo = DefaultLoginResultRepository(
            network: DefaultNetwork(
                session: urlSession
            ),
            systemInfo: SystemInfo()
        )

        await withCheckedContinuation { continuation in
            repo.revokeOAuthConnection(clientId: "abcd", accessToken: "at", callback: { result in
                switch result {
                case .success:
                    #expect(Bool(false))
                case .failure(let error):
                    #expect(error == .serverError(.authError(
                        errorCode: "invalid_request",
                        errorDescription: "Missing required parameter."
                    )))
                }
                continuation.resume()
            })
        }
    }

    @Test("실패 응답에 본문이 없으면 invalidResponseFormat으로 처리하는지 확인한다.")
    func revokeOAuthConnectionWithoutErrorBody() async throws {
        let urlSession = MockURLSession(response: ResponseData())
        urlSession.networkResult = .shouldReturn(statusCode: 503)
        let repo = DefaultLoginResultRepository(
            network: DefaultNetwork(
                session: urlSession
            ),
            systemInfo: SystemInfo()
        )

        await withCheckedContinuation { continuation in
            repo.revokeOAuthConnection(clientId: "abcd", accessToken: "at", callback: { result in
                switch result {
                case .success:
                    #expect(Bool(false))
                case .failure(let error):
                    #expect(error == .serverError(.invalidResponseFormat))
                }
                continuation.resume()
            })
        }
    }
}
