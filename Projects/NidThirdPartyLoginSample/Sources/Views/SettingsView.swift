//
//  SettingsView.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI
import NidThirdPartyLogin

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var model: DemoViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showsRestartNotice = false

    var body: some View {
        StackNavigation {
            Form {
                Section {
                    Toggle("settings.showAPIPath", isOn: $settings.showsAPIPath)
                } header: {
                    Text("settings.behavior")
                } footer: {
                    Text("footer.showAPIPath")
                }

                Section {
                    Picker("settings.loginBehavior", selection: $settings.loginBehavior) {
                        ForEach(LoginBehavior.allCases, id: \.self) { behavior in
                            Text(behavior.label).tag(behavior)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: settings.loginBehavior) { model.apply(loginBehavior: $0) }
                } header: {
                    Text("settings.loginBehavior")
                } footer: {
                    Text("footer.loginBehavior")
                }

                Section {
                    Toggle("settings.scopeProfile", isOn: $settings.includesProfileScope)
                    Toggle("settings.scopeOpenID", isOn: $settings.includesOpenIDScope)
                    TextField("settings.scopeCustomPlaceholder", text: $settings.customScope)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .font(.system(.subheadline, design: .monospaced))
                } header: {
                    Text("settings.scope")
                } footer: {
                    Text("footer.scope")
                }

                Section {
                    TextField("settings.noncePlaceholder", text: $settings.nonceText)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .font(.system(.subheadline, design: .monospaced))
                } header: {
                    Text("settings.nonce")
                } footer: {
                    Text("footer.nonce")
                }

                Section {
                    Picker("settings.language", selection: $settings.appLocale) {
                        ForEach(AppLocale.allCases) { locale in
                            Text(locale.label).tag(locale)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("settings.language")
                } footer: {
                    Text("footer.language")
                }

                if ClientConfiguration.universalLink != nil {
                    Section {
                        Toggle("settings.usesUniversalLink", isOn: $settings.usesUniversalLink)
                            .onChange(of: settings.usesUniversalLink) { _ in showsRestartNotice = true }
                        LabeledRow(
                            label: "settings.universalLinkApplied",
                            value: AppSettings.universalLinkAtLaunch?.absoluteString ?? "-",
                            isMonospaced: true
                        )
                    } header: {
                        Text("settings.universalLink")
                    } footer: {
                        Text("footer.universalLink")
                    }
                }

                Section("settings.client") {
                    LabeledRow(label: "settings.clientID", value: ClientConfiguration.clientID, isMonospaced: true)
                    LabeledRow(label: "settings.appName", value: ClientConfiguration.appName)
                }

                Section("settings.about") {
                    LabeledRow(label: "settings.sdkVersion", value: NidSDKVersion.current)
                    LabeledRow(
                        label: "settings.bundleID",
                        value: Bundle.main.bundleIdentifier ?? "-",
                        isMonospaced: true
                    )
                }
            }
            .navigationTitle(Text("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("button.done") { dismiss() }
                        .tint(.naverGreen)
                }
            }
            .alert("alert.restartRequired", isPresented: $showsRestartNotice) {
                Button("button.confirm", role: .cancel) {}
            } message: {
                Text("alert.restartRequiredMessage")
            }
        }
    }
}

private struct LabeledRow: View {
    let label: LocalizedStringKey
    let value: String
    var isMonospaced: Bool = false

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
            Spacer(minLength: 12)
            Text(verbatim: value)
                .font(isMonospaced ? .system(.subheadline, design: .monospaced) : .body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
    }
}

extension LoginBehavior {
    /// 세그먼트에 들어갈 짧은 이름. rawValue 는 영어 고정이라 따로 둔다.
    var label: LocalizedStringKey {
        switch self {
        case .app: return "behavior.app"
        case .inAppBrowser: return "behavior.inAppBrowser"
        case .appPreferredWithInAppBrowserFallback: return "behavior.appPreferred"
        }
    }
}
