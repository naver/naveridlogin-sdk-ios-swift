//
//  ActionOutput.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI
import NidThirdPartyLogin

/// 액션 하나가 남기는 출력. 화면에는 항상 최대 하나만 그린다.
enum ActionOutput {
    /// 값과 안내 문구. 둘 다 옵셔널이라 "값만", "문구만", "값+문구" 를 모두 담는다.
    /// 문구는 앱 내 언어 전환을 따라야 하므로 키로 담는다.
    case text(String?, detail: LocalizedStringKey?)
    case fields([Field])
    case failure(NidError)

    struct Field: Identifiable, Equatable {
        let key: String
        let value: String
        var id: String { key }
    }

    var isFailure: Bool {
        if case .failure = self { return true }
        return false
    }
}

struct ActionRun: Identifiable {
    let id = UUID()
    let actionID: SampleAction.ID
    let output: ActionOutput
    let finishedAt: Date
    let duration: TimeInterval
}

extension NidError {
    /// `NidError.clientError.canceledByUser` 처럼 케이스 경로만 뽑는다.
    /// SDK 가 짧은 이름을 노출하지 않아 여기서 만든다.
    var casePath: String {
        func head(_ value: Any) -> String {
            let text = String(describing: value)
            return text.split(separator: "(").first.map(String.init) ?? text
        }

        switch self {
        case .clientError(let detail): return "NidError.clientError.\(head(detail))"
        case .serverError(let detail): return "NidError.serverError.\(head(detail))"
        }
    }
}
