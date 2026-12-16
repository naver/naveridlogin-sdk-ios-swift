//
//  StoredValueSection.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI

/// 키체인에서 바로 읽는 값들. 부를 것이 없어 실행 버튼도 없다.
struct StoredValueSection: View {
    @EnvironmentObject private var model: DemoViewModel
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Section {
            if let accessToken = model.accessToken {
                // DisclosureGroup 의 기본 화살표는 방향이 헷갈려서 직접 그린다.
                // 접혀 있으면 아래(펼칠 수 있음), 펼치면 위(접을 수 있음).
                Button {
                    withAnimation(.easeOut(duration: 0.2)) { settings.tokenExpanded.toggle() }
                } label: {
                    HStack {
                        Text("token.title")
                            .font(.body.weight(.semibold))
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .font(.footnote.weight(.semibold))
                            .foregroundColor(.secondary)
                            .rotationEffect(.degrees(settings.tokenExpanded ? 180 : 0))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if settings.tokenExpanded {
                    TokenRow(label: "token.access", value: accessToken.tokenString)
                    if let idTokenRawValue = model.idTokenRawValue {
                        TokenRow(label: "token.idToken", value: idTokenRawValue)
                        IDTokenClaimsView(rawValue: idTokenRawValue)
                    }
                }
            } else {
                // 펼칠 것이 없으면 펼침 화살표도 두지 않는다.
                HStack {
                    Text("token.title")
                        .font(.body.weight(.semibold))
                    Spacer()
                    Text("token.none")
                        .foregroundColor(.secondary)
                }
            }
        } header: {
            Text("section.storedValue")
        }
    }
}

private struct TokenRow: View {
    let label: LocalizedStringKey
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(label)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                CopyButton(titleKey: "button.copy", value: value)
            }

            Text(verbatim: value)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 3)
    }
}

/// ID Token payload 를 표시용으로만 디코딩한다. 검증은 토큰을 받아 쓰는 서버의 몫이다.
private struct IDTokenClaimsView: View {
    let rawValue: String

    var body: some View {
        if claims.isEmpty == false {
            VStack(spacing: 4) {
                ForEach(claims, id: \.key) { claim in
                    KeyValueRow(key: claim.key, value: claim.value)
                }
            }
            .padding(.vertical, 3)
        }
    }

    /// 주요 claim 을 앞에, 나머지는 이름순으로.
    private var claims: [(key: String, value: String)] {
        let segments = rawValue.components(separatedBy: ".")
        guard segments.count == 3, let payload = decodeBase64URL(segments[1]),
              let object = (try? JSONSerialization.jsonObject(with: payload)) as? [String: Any] else {
            return []
        }

        let leading = ["iss", "sub", "aud", "iat", "exp", "nonce"]
        let rest = object.keys.filter { leading.contains($0) == false }.sorted()
        return (leading + rest).compactMap { key in
            object[key].map { (key, format(key: key, value: $0)) }
        }
    }

    private func format(key: String, value: Any) -> String {
        if key == "iat" || key == "exp", let interval = value as? TimeInterval {
            return Date(timeIntervalSince1970: interval).formatted(date: .omitted, time: .standard)
        }
        return String(describing: value)
    }

    private func decodeBase64URL(_ text: String) -> Data? {
        var base64 = text
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        base64.append(String(repeating: "=", count: (4 - base64.count % 4) % 4))
        return Data(base64Encoded: base64)
    }
}
