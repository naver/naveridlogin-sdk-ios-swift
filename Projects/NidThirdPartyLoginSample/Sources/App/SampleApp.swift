//
//  SampleApp.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI
import NidThirdPartyLogin

@main
struct SampleApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var model = DemoViewModel()

    init() {
        NidOAuth.shared.initialize(
            appName: ClientConfiguration.appName,
            clientId: ClientConfiguration.clientID,
            universalLink: AppSettings.universalLinkAtLaunch
        )
    }

    var body: some Scene {
        WindowGroup {
            DemoView()
                .environmentObject(settings)
                .environmentObject(model)
                .environment(\.locale, settings.appLocale.locale)
                .task { model.apply(loginBehavior: settings.loginBehavior) }
                .onOpenURL { url in
                    model.recordCallback(url)
                    _ = NidOAuth.shared.handleURL(url)
                }
        }
    }
}
