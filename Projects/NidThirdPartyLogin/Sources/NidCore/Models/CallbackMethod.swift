//
//  CallbackMethod.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation

package struct UniversalLink: Equatable {
    package let url: URL

    package func matches(_ incoming: URL) -> Bool {
        incoming.scheme?.lowercased() == "https"
            && incoming.host?.lowercased() == url.host?.lowercased()
            && incoming.path.lowercased() == url.path.lowercased()
    }

    package init(_ url: URL) throws(NidError) {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme?.lowercased() == "https",
              components.host?.isEmpty == false,
              components.user == nil, components.password == nil,
              components.query == nil, components.fragment == nil
        else { throw .clientError(.invalidClientConfigurationFormat) }
        self.url = url
    }
}

package enum CallbackMethod: Equatable {
    case urlScheme(String)
    case universalLink(UniversalLink, fallbackScheme: String)

    package static let bundleURLScheme: String = {
        guard let bundleIdentifier = Bundle.main.bundleIdentifier else {
            NidLogger.assertionFailure(NidError.clientError(.missingClientConfiguration))
            return ""
        }
        return "nidlogin.\(bundleIdentifier)"
    }()

    package init(urlScheme: String, universalLink: URL?) throws(NidError) {
        guard let universalLink else {
            self = .urlScheme(urlScheme)
            return
        }
        self = .universalLink(try UniversalLink(universalLink), fallbackScheme: urlScheme)
    }

    package var urlScheme: String {
        switch self {
        case .urlScheme(let scheme): scheme
        case .universalLink(_, let fallbackScheme): fallbackScheme
        }
    }

    package var universalLink: URL? {
        switch self {
        case .urlScheme: nil
        case .universalLink(let link, _): link.url
        }
    }

    package var redirectURI: String {
        switch self {
        case .urlScheme(let scheme): Constant.redirectURI(urlScheme: scheme)
        case .universalLink(let link, _): link.url.absoluteString
        }
    }

    /// 네이버앱이 Universal Link 로 복귀하지 못하면 fallback 스킴으로 떨어지므로 두 경로를 모두 받는다.
    package func accepts(_ incoming: URL) -> Bool {
        switch self {
        case .urlScheme(let scheme):
            Self.isSchemeCallback(incoming, scheme: scheme)
        case .universalLink(let link, let fallbackScheme):
            link.matches(incoming) || Self.isSchemeCallback(incoming, scheme: fallbackScheme)
        }
    }

    private static func isSchemeCallback(_ incoming: URL, scheme: String) -> Bool {
        incoming.scheme?.lowercased() == scheme.lowercased()
            && incoming.host == Constant.naverAppIncomingURLPage
    }
}
