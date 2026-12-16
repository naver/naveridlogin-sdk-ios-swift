//
//  DesignTokens.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI

extension Color {
    /// 네이버 그린. 다크 모드에서는 한 단계 밝혀 어두운 바탕에서도 읽히게 한다.
    static let naverGreen = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.039, green: 0.851, blue: 0.408, alpha: 1)   // #0ADB68
            : UIColor(red: 0.012, green: 0.780, blue: 0.353, alpha: 1)   // #03C75A
    })
}

enum Metric {
    /// 실행 버튼 폭. 고정해야 오른쪽 끝이 한 줄로 맞는다.
    /// 높이는 `.controlSize(.small)` 에 맡긴다 — bordered 스타일이 자체 패딩을 갖고 있어
    /// minHeight 까지 주면 두 값이 겹쳐 행이 필요 이상으로 커진다.
    static let runButtonWidth: CGFloat = 60
}

/// iOS 16 미만에서는 `NavigationView` 로 떨어진다.
struct StackNavigation<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack(root: content)
        } else {
            NavigationView(content: content)
                .navigationViewStyle(.stack)
        }
    }
}
