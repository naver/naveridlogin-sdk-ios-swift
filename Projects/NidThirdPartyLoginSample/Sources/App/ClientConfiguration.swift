//
//  ClientConfiguration.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation

/// SDK 초기화에 넣을 앱 자격. 통합 앱은 이 값만 자기 것으로 바꾸면 된다.
enum ClientConfiguration {
    static let clientID = "jyvqXeaVOVmV"
    static let appName = "NidOAuth"
    static let universalLink: URL? = (Bundle.main.object(forInfoDictionaryKey: "NidUniversalLink") as? String)
        .flatMap { $0.isEmpty ? nil : URL(string: $0) }
}
