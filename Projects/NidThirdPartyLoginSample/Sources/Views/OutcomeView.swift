//
//  OutcomeView.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI
import NidThirdPartyLogin

/// 액션 하나의 출력. 부른 행 바로 아래에 붙는다.
struct OutcomeView: View {
    let run: ActionRun

    /// 시각도 앱 안에서 고른 언어를 따라야 한다.
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider()

            HStack(spacing: 5) {
                Image(systemName: run.output.isFailure ? "xmark.circle.fill" : "checkmark.circle.fill")
                    .font(.caption2)
                Text(verbatim: header)
                    .font(.system(.caption2, design: .monospaced))
            }
            .foregroundColor(run.output.isFailure ? .red : .naverGreen)

            content
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private var content: some View {
        switch run.output {
        case .text(let value, let detail):
            if let value {
                Text(value)
                    .font(.system(.subheadline, design: .monospaced))
                    .fontWeight(.semibold)
                    .textSelection(.enabled)
            }
            if let detail {
                Text(detail)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

        case .fields(let fields):
            VStack(spacing: 4) {
                ForEach(fields) { field in
                    KeyValueRow(key: field.key, value: field.value)
                }
            }
            CopyButton(titleKey: "button.copyJSON", value: jsonText(from: fields))
                .padding(.top, 2)

        case .failure(let error):
            Text(error.casePath)
                .font(.system(.caption, design: .monospaced))
                .fontWeight(.semibold)
                .foregroundColor(.red)
                .textSelection(.enabled)
            Text(verbatim: error.errorDescription ?? "")
                .font(.caption)
                .foregroundColor(.red)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }

    /// 성공·실패는 아이콘이 말하므로 여기에는 숫자만 남긴다.
    private var header: String {
        let time = run.finishedAt.formatted(
            .dateTime.hour().minute().second().locale(locale)
        )
        let milliseconds = Int((run.duration * 1000).rounded())
        return "\(milliseconds)ms · \(time)"
    }

    private func jsonText(from fields: [ActionOutput.Field]) -> String {
        let object = fields.reduce(into: [String: String]()) { $0[$1.key] = $1.value }
        guard let data = try? JSONSerialization.data(
            withJSONObject: object,
            options: [.prettyPrinted, .sortedKeys]
        ) else {
            return "{}"
        }
        return String(decoding: data, as: UTF8.self)
    }
}
