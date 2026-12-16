//
//  SharedRows.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI

/// 왼쪽 키, 오른쪽 모노스페이스 값. 저장된 값·호출 결과가 같은 모양을 쓴다.
struct KeyValueRow: View {
    let key: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(verbatim: key)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer(minLength: 8)
            Text(verbatim: value)
                .font(.system(.caption, design: .monospaced))
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
    }
}

/// 페이스트보드로 복사하는 초록 텍스트 버튼.
struct CopyButton: View {
    let titleKey: LocalizedStringKey
    let value: String

    var body: some View {
        Button {
            UIPasteboard.general.string = value
        } label: {
            Text(titleKey)
                .font(.subheadline.weight(.medium))
        }
        .buttonStyle(.borderless)
        .tint(.naverGreen)
    }
}
