//
//  AppLocale.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI

/// 앱 안에서 고르는 표시 언어. 설정 앱으로 나가지 않는다.
enum AppLocale: String, CaseIterable, Identifiable {
    case system
    case korean = "ko"
    case english = "en"

    var id: String { rawValue }

    var locale: Locale {
        switch self {
        case .system: return Locale.autoupdatingCurrent
        case .korean, .english: return Locale(identifier: rawValue)
        }
    }

    /// 언어 이름은 그 언어로 적는다. 무엇을 고르는지가 바로 읽힌다.
    /// `.system` 만 표시 언어를 따라가야 하므로 키로 둔다.
    var label: LocalizedStringKey {
        switch self {
        case .system: return "locale.system"
        case .korean: return "한국어"
        case .english: return "English"
        }
    }
}
