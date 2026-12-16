//
//  DemoViewModel.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI
import NidThirdPartyLogin

/// 액션을 실행하고 그 결과·토큰 상태를 화면에 흘려보낸다.
///
/// 결과(`lastRun`)를 하나만 들고 있어서, 화면에 결과 블록이 둘 이상 뜨는 상황이
/// 자료 구조 차원에서 생기지 않는다.
@MainActor
final class DemoViewModel: ObservableObject {
    @Published private(set) var accessToken: AccessToken?
    @Published private(set) var idTokenRawValue: String?
    @Published private(set) var lastRun: ActionRun?
    @Published private(set) var lastCallback: CallbackTransport?

    enum CallbackTransport: Equatable {
        case universalLink(URL)
        case urlScheme(URL)

        init(url: URL) {
            self = url.scheme?.lowercased() == "https" ? .universalLink(url) : .urlScheme(url)
        }
    }

    func recordCallback(_ url: URL) {
        lastCallback = CallbackTransport(url: url)
    }

    private let client: NidClient

    init(client: NidClient = NidClient()) {
        self.client = client
        reloadTokens()
    }

    var isLoggedIn: Bool { accessToken != nil }

    /// SDK 에 로그인 동작 방식을 반영한다. 설정이 바뀔 때 호출한다.
    func apply(loginBehavior: LoginBehavior) {
        client.setLoginBehavior(loginBehavior)
    }

    /// 이 행에 붙일 결과. 다른 행의 결과는 그리지 않는다.
    func record(for action: SampleAction) -> ActionRun? {
        guard let lastRun, lastRun.actionID == action.id else { return nil }
        return lastRun
    }

    func run(_ action: SampleAction, options: LoginOptions) async {
        // 다른 행을 눌렀을 때만 이전 결과를 지운다.
        // 같은 행을 다시 누르면 자리를 유지한 채 값만 갈리므로 레이아웃이 튀지 않는다.
        if lastRun?.actionID != action.id {
            withAnimation(.easeOut(duration: 0.2)) { lastRun = nil }
        }

        let startedAt = Date()

        let output: ActionOutput
        do {
            output = try await perform(action, options: options)
        } catch let error as NidError {
            output = .failure(error)
        } catch {
            output = .failure(.serverError(.networkError(error)))
        }

        let run = ActionRun(
            actionID: action.id,
            output: output,
            finishedAt: Date(),
            duration: Date().timeIntervalSince(startedAt)
        )

        withAnimation(.easeOut(duration: 0.2)) { lastRun = run }
        reloadTokens()
    }

    private func perform(_ action: SampleAction, options: LoginOptions) async throws -> ActionOutput {
        switch action {
        case .login:
            try await client.login(options: options)
            return .text(nil, detail: "outcome.login.done")
        case .reprompt:
            try await client.reprompt(options: options)
            return .text(nil, detail: "outcome.reprompt.done")
        case .reauthenticate:
            try await client.reauthenticate(options: options)
            return .text(nil, detail: "outcome.reauthenticate.done")
        case .verifyAccessToken:
            let isValid = try await client.verifyAccessToken(client.accessToken?.tokenString ?? "")
            return .text(String(isValid), detail: isValid ? "outcome.verify.valid" : "outcome.verify.invalid")
        case .verifyIDToken:
            guard let idTokenRawValue = client.idTokenRawValue else {
                return .text(nil, detail: "outcome.verifyIDToken.noToken")
            }
            let report = try await IDTokenVerifier().verify(idTokenRawValue, clientID: ClientConfiguration.clientID)
            return .fields(report.fields)
        case .userProfile:
            let profile = try await client.userProfile(accessToken: client.accessToken?.tokenString ?? "")
            return .fields(
                profile.sorted { $0.key < $1.key }.map { .init(key: $0.key, value: $0.value) }
            )
        case .logout:
            client.logout()
            return .text(nil, detail: "outcome.logout.done")
        case .disconnect:
            try await client.disconnect()
            return .text(nil, detail: "outcome.disconnect.done")
        }
    }

    private func reloadTokens() {
        accessToken = client.accessToken
        idTokenRawValue = client.idTokenRawValue
    }
}

private extension IDTokenVerifier.Report {
    var fields: [ActionOutput.Field] {
        func mark(_ ok: Bool) -> String { ok ? "OK" : "FAIL" }
        return [
            .init(key: "result", value: mark(isValid)),
            .init(key: "signature", value: "\(mark(signatureValid)) · kid \(kid)"),
            .init(key: "iss", value: "\(mark(issuerMatches)) · \(issuer)"),
            .init(key: "aud", value: "\(mark(audienceMatches)) · \(audience)"),
            .init(key: "exp", value: "\(mark(!isExpired)) · \(expiresAt?.formatted() ?? "-")")
        ]
    }
}
