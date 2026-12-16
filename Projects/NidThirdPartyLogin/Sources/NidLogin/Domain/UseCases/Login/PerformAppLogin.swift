//
//  PerformAppLogin.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import NetworkKit
import NidCore

package struct PerformAppLoginRequestValue {
    let clientId: String
    let urlScheme: String
    let appName: String

    package init(clientId: String, urlScheme: String, appName: String) {
        self.clientId = clientId
        self.urlScheme = urlScheme
        self.appName = appName
    }
}

private enum AppAuthCode: String {
    case canceledByUser = "2"
    case naverAppVersionInvalid = "4"
    case invalidRequest = "6"
    case unauthorizedClient = "7"
    case unsupportedResponseType = "8"
    case serverError = "9"
    case undefined = "10"

    var fullErrorCode: String {
        switch self {
        case .canceledByUser: return "canceled_by_user"
        case .naverAppVersionInvalid: return "naver_app_version_invalid"
        case .invalidRequest: return "invalid_request"
        case .unauthorizedClient: return "unauthorized_client"
        case .unsupportedResponseType: return "unsupported_response_type"
        case .serverError: return "server_error"
        case .undefined: return "undefined"
        }
    }

    var errorDescription: String? {
        switch self {
        case .canceledByUser: return nil
        case .naverAppVersionInvalid: return "네이버앱 업데이트가 필요한 요청인데 사용자가 업데이트를 취소했습니다."
        case .invalidRequest: return "파라미터가 잘못되었거나 요청문이 잘못되었습니다."
        case .unauthorizedClient: return "인증받지 않은 인증 코드(authorization code)로 요청했습니다."
        case .unsupportedResponseType: return "정의되지 않은 반환 형식으로 요청했습니다."
        case .serverError: return "네이버 인증 서버의 오류로 요청을 처리하지 못했습니다."
        case .undefined: return nil
        }
    }

    package func toNidError(detail: String?) -> NidError {
        // 웹 경로와 동일하게, 동의 거부(access_denied)도 사용자 취소로 취급한다
        if self == .canceledByUser || (self == .undefined && detail == "access_denied") {
            return NidError.clientError(.canceledByUser)
        }
        return NidError.serverError(
            .authError(
                errorCode: self.fullErrorCode,
                errorDescription: self.errorDescription ?? detail
            )
        )
    }
}

// MARK: - Implementations
final class PerformAppLogin: PerformLoginUseCase {
    typealias ProcessType = AppLoginProcess

    struct IncomingURLKeys {
        static let authCode = "authCode"
        static let state = "state"
        static let errorCode = "code"
        static let errorDescription = "error_detail"
    }

    // MARK: - Repositories
    private let authorizationCodeRepository: AppAuthorizationCodeRepository
    private let issueAccessToken: IssueAccessToken
    private let pkceGenerator: PKCEGenerator
    private let nonceGenerator: NonceGenerator
    private let stateGenerator: StateGenerator

    // MARK: - Properties

    /// 네이버앱에서 돌아온 직후 토큰 요청을 바로 쏘면 `-1005`로 실패한다. 서스펜드 중 끊긴 커넥션을 재사용하기 때문이다.
    /// 이만큼 미루고, 그래도 실패하면 같은 간격으로 1회 재시도한다. (GitHub 이슈 #6)
    private static let connectionLostAvoidanceDelay: TimeInterval = 0.3

    private var process: AppLoginProcess?
    private var authCodeCompletion: ((AppLoginProcess, Result<String, NidError>) -> Void)?
    init(
        authorizationCodeRepository: AppAuthorizationCodeRepository,
        issueAccessToken: IssueAccessToken,
        pkceGenerator: PKCEGenerator,
        nonceGenerator: NonceGenerator,
        stateGenerator: StateGenerator
    ) {
        self.authorizationCodeRepository = authorizationCodeRepository
        self.issueAccessToken = issueAccessToken
        self.pkceGenerator = pkceGenerator
        self.nonceGenerator = nonceGenerator
        self.stateGenerator = stateGenerator
    }

    func createAndExecuteProcess(
        requestValue: LoginRequestValue,
        callback: @escaping (Result<LoginResult, NidError>) -> Void
    ) {
        requestAuthCode(requestValue: requestValue) { [weak self] process, result in
            switch result {
            case .success(let authCode):
                self?.requestAccessToken(authCode: authCode, process: process, canRetryOnConnectionLost: true, callback: callback)
            case .failure(let error):
                callback(.failure(error))
            }
        }
    }

    func createAndExecuteAuthorizationCodeProcess(
        requestValue: LoginRequestValue,
        callback: @escaping (Result<AuthorizationCodeResult, NidError>) -> Void
    ) {
        requestAuthCode(requestValue: requestValue) { process, result in
            callback(result.map(process.authorizationCodeResult))
        }
    }

    /// 들어온 Redirect URL이 네이버앱 로그인 페이지에서 넘어온 URL인지 확인하며, 맞다면 액세스 토큰을 요청한다
    func handleURL(_ url: URL) -> Bool {
        guard isNaverAppLoginRedirectURL(url), let process else {
            return false
        }

        guard let authCode = url.extract(IncomingURLKeys.authCode) else {
            if let errorCode = url.extract(IncomingURLKeys.errorCode) {
                let appAuthCode = AppAuthCode(rawValue: errorCode) ?? .undefined
                authCodeCompletion?(process, .failure(appAuthCode.toNidError(detail: url.extract(IncomingURLKeys.errorDescription))))
            } else {
                authCodeCompletion?(process, .failure(.serverError(.invalidURLResponse(url))))
            }
            return true
        }

        let incomingState = url.extract(IncomingURLKeys.state)
        guard incomingState == process.state else {
            authCodeCompletion?(process, .failure(.serverError(.invalidState(expected: process.state, actual: incomingState))))
            return true
        }

        authCodeCompletion?(process, .success(authCode))

        return true
    }

    private func requestAccessToken(
        authCode: String,
        process: AppLoginProcess,
        canRetryOnConnectionLost: Bool,
        callback: @escaping (Result<LoginResult, NidError>) -> Void
    ) {
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.connectionLostAvoidanceDelay) { [weak self] in
            guard let self else { return }
            self.issueAccessToken.execute(
                authCode: authCode,
                process: process,
                callback: { [weak self] result in
                    guard let self else { return }

                    if canRetryOnConnectionLost, case .failure(let error) = result, Self.isConnectionLost(error) {
                        self.requestAccessToken(authCode: authCode, process: process, canRetryOnConnectionLost: false, callback: callback)
                        return
                    }

                    callback(result)
                })
        }
    }

    private static func isConnectionLost(_ error: NidError) -> Bool {
        guard case .serverError(.networkError(let underlying)) = error,
              let networkError = underlying as? NetworkError,
              case .urlSessionInternalError(let sessionError) = networkError else {
            return false
        }
        let nsError = sessionError as NSError
        return nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorNetworkConnectionLost
    }
}

extension PerformAppLogin {
    private func requestAuthCode(
        requestValue: LoginRequestValue,
        completion: @escaping (AppLoginProcess, Result<String, NidError>) -> Void
    ) {
        // 앱으로 reauthenticate하는 경우 그냥 login 수행
        let process = AppLoginProcess(
            clientID: requestValue.clientId,
            callbackMethod: requestValue.callbackMethod,
            appName: requestValue.appName,
            authType: requestValue.authType == .reauthenticate ? .default : requestValue.authType,
            pkce: pkceGenerator.generate(),
            scopes: requestValue.scopes,
            nonce: LoginNonce(scopes: requestValue.scopes, requested: requestValue.nonce, generator: nonceGenerator),
            state: stateGenerator.generate(),
            presentingViewController: requestValue.presentingViewController
        )
        self.process = process
        self.authCodeCompletion = completion

        authorizationCodeRepository.requestAuthCode(
            clientId: process.clientID,
            callbackMethod: process.callbackMethod,
            appName: process.appName,
            codeChallenge: process.pkce.codeChallenge,
            scope: process.scopes.parameterValue,
            nonce: process.nonce.value,
            state: process.state,
            authType: process.authType,
            presentingViewController: process.presentingViewController,
            callback: { completion(process, .failure($0)) }
        )
    }
}

extension PerformAppLogin {
    private func isNaverAppLoginRedirectURL(_ incomingURL: URL) -> Bool {
        process?.callbackMethod.accepts(incomingURL) == true
    }

}
