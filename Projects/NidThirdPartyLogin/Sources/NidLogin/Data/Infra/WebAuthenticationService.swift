//
//  WebAuthenticationService.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import UIKit
import NidCore
import AuthenticationServices

package protocol WebAuthenticationService {
    func authenticate(
        url: URL,
        callbackURLScheme: String,
        withEphemeralSession: Bool,
        anchor: ASPresentationAnchor?,
        callback: @escaping (Result<URL, WebAuthenticationError>) -> Void)
}

package enum WebAuthenticationError: Error, CustomStringConvertible {
    case userCancelled
    case presentationAnchorNotFound
    case undefined(Error?)

    package var description: String {
        switch self {
        case .userCancelled:
            return "User cancelled the authentication process."
        case .presentationAnchorNotFound:
            return "No active window scene to present the authentication session on."
        case .undefined(let error):
            return "\(String(describing: error))"
        }
    }
}

package final class ASAuthenticationService: WebAuthenticationService {
    private var currentSession: ASWebAuthenticationSession?
    private var presentationContextProvider: ASWebAuthenticationPresentationContextProviding?

    package init() { }

    package func authenticate(
        url: URL,
        callbackURLScheme: String,
        withEphemeralSession: Bool,
        anchor: ASPresentationAnchor?,
        callback: @escaping (Result<URL, WebAuthenticationError>) -> Void) {

        guard let anchor = anchor ?? UIApplication.keyWindow() else {
            return callback(.failure(WebAuthenticationError.presentationAnchorNotFound))
        }

        self.presentationContextProvider = DefaultWebAuthenticationPresentationProvider(anchor: anchor)

        self.currentSession = ASWebAuthenticationSession(
            url: url,
            callbackURLScheme: callbackURLScheme
        ) { (url, error) in
            if let error {
                if case ASWebAuthenticationSessionError.canceledLogin = error {
                    callback(.failure(WebAuthenticationError.userCancelled))
                } else {
                    callback(.failure(WebAuthenticationError.undefined(error)))
                }
                return
            }

            guard let url = url else {
                callback(.failure(WebAuthenticationError.undefined(nil)))
                return
            }

            callback(.success(url))
        }

        currentSession?.presentationContextProvider = presentationContextProvider
        currentSession?.prefersEphemeralWebBrowserSession = withEphemeralSession
        currentSession?.start()
    }
}

final class DefaultWebAuthenticationPresentationProvider: NSObject, ASWebAuthenticationPresentationContextProviding {

    // MARK: - Properties

    private let anchor: ASPresentationAnchor

    // MARK: - Initialization

    init(anchor: ASPresentationAnchor) {
        self.anchor = anchor
    }

    // MARK: - ASWebAuthenticationPresentationContextProviding

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        return anchor
    }
}
