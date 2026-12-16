//
//  ActionRow.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI

/// 카탈로그의 액션 하나를 그리는 행.
/// 평소에는 44pt 한 줄이고, 결과가 있을 때만 그만큼 늘어난다.
struct ActionRow: View {
    let action: SampleAction
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var model: DemoViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Text(action.title)
                Spacer(minLength: 8)
                RunButton(action: action)
            }

            if settings.showsAPIPath {
                TraceLabel(trace: action.trace)
            }

            if let run = model.record(for: action) {
                OutcomeView(run: run)
            }
        }
        // 버튼 높이는 bordered 기본값에 맡기고, 세로 여백을 줄여 메뉴 한 줄을 44pt 안팎으로 맞춘다.
        // (List 기본값은 상하 11pt 라 같은 내용이 훨씬 커진다.)
        .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
    }
}

/// 라벨은 언제나 "실행"이다. 무엇을 하는지는 왼쪽 이름이 말한다.
private struct RunButton: View {
    let action: SampleAction
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var model: DemoViewModel

    var body: some View {
        Button {
            Task { await model.run(action, options: settings.loginOptions) }
        } label: {
            Text("button.run")
                .frame(minWidth: Metric.runButtonWidth)
        }
        .buttonStyle(.bordered)
        .tint(action.isDestructive ? .red : .naverGreen)
        .accessibilityLabel(Text(action.title))
        .accessibilityHint(Text("a11y.runHint"))
    }
}

/// 서버 호출이면 메서드와 주소를, 로컬 동작이면 무슨 일이 일어나는지 적는다.
/// 설정에서 켤 때만 보인다.
struct TraceLabel: View {
    let trace: SampleAction.Trace

    var body: some View {
        switch trace {
        case .endpoint(let method, let url):
            Text(verbatim: "\(method) \(url)")
                .font(.system(.caption2, design: .monospaced))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        case .local(let description):
            Text(description)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}
