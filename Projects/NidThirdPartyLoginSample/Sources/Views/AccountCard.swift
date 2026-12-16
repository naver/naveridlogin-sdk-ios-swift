//
//  AccountCard.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI

/// 리스트 맨 위 계정 상태. 로그아웃 상태면 여기에 로그인 버튼이 들어간다.
struct AccountCard: View {
    @EnvironmentObject private var model: DemoViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 13) {
                Image(systemName: model.isLoggedIn ? "person.crop.circle.fill" : "person.crop.circle")
                    .font(.system(size: 44))
                    .foregroundColor(model.isLoggedIn ? .naverGreen : .secondary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(model.isLoggedIn ? "account.signedIn" : "account.signedOut")
                        .font(.title3.weight(.semibold))
                    expiry
                }
            }

            LoginButton()

            if let record = model.record(for: .login) {
                OutcomeView(run: record)
            }

            if let callback = model.lastCallback {
                callbackLabel(callback)
            }
        }
        .padding(.vertical, 4)
    }

    private func callbackLabel(_ callback: DemoViewModel.CallbackTransport) -> some View {
        let (key, url): (LocalizedStringKey, URL) = switch callback {
        case .universalLink(let url): ("callback.universalLink", url)
        case .urlScheme(let url):
            (AppSettings.universalLinkAtLaunch == nil ? "callback.urlScheme" : "callback.urlSchemeFallback", url)
        }
        return VStack(alignment: .leading, spacing: 2) {
            Text(key)
                .font(.footnote.weight(.semibold))
            Text(verbatim: url.absoluteString)
                .font(.system(.caption2, design: .monospaced))
                .foregroundColor(.secondary)
                .lineLimit(3)
                .textSelection(.enabled)
        }
    }

    @ViewBuilder
    private var expiry: some View {
        if let accessToken = model.accessToken {
            TimelineView(.explicit([accessToken.expiresAt])) { _ in
                if accessToken.isExpired {
                    Text("account.expired \(Text(accessToken.expiresAt, style: .time))")
                        .font(.subheadline)
                        .foregroundColor(.red)
                } else {
                    // style: .relative 를 쓰면 SwiftUI 가 알아서 갱신한다. 타이머를 직접 돌리지 않는다.
                    // 남은 시간과 만료 시각의 순서는 언어마다 달라서 포맷 문자열에 맡긴다.
                    Text("account.expiry \(Text(accessToken.expiresAt, style: .relative)) \(Text(accessToken.expiresAt, style: .time))")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
        } else {
            Text("account.noToken")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
}

private struct LoginButton: View {
    @EnvironmentObject private var model: DemoViewModel
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Button {
            Task { await model.run(.login, options: settings.loginOptions) }
        } label: {
            HStack(spacing: 8) {
                Text(verbatim: "N")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(.naverGreen)
                    .frame(width: 20, height: 20)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                Text("button.loginWithNaver")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.roundedRectangle(radius: 12))
        .tint(.naverGreen)
    }
}
