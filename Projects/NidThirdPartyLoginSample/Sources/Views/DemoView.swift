//
//  DemoView.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import SwiftUI

/// 샘플앱의 유일한 화면. 설정 시트 말고는 이동할 곳이 없다.
struct DemoView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var model: DemoViewModel
    @State private var isShowingSettings = false

    var body: some View {
        StackNavigation {
            ScrollViewReader { proxy in
                List {
                    Section {
                        AccountCard()
                    }

                    StoredValueSection()

                    ForEach(SampleAction.Section.allCases) { section in
                        Section {
                            ForEach(SampleAction.actions(in: section)) { action in
                                ActionRow(action: action)
                                    .id(action.id)
                            }
                        } header: {
                            Text(section.title)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                // List 는 행을 최소 44pt 로 잡는다. 실행 버튼이 29pt 라 그 여백이 그대로 남아
                // 메뉴가 필요 이상으로 커진다. 하한을 낮춰 내용 높이대로 그리게 한다.
                .environment(\.defaultMinListRowHeight, 34)
                // 부른 행이 화면 밖이면 결과를 못 본다. 결과가 오면 그 행으로 옮긴다.
                .onChange(of: model.lastRun?.actionID) { id in
                    guard let id else { return }
                    withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo(id, anchor: .center) }
                }
            }
            .navigationTitle(Text("app.title"))  // Text 로 넘겨야 앱 안에서 고른 언어를 따른다
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        isShowingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .tint(.naverGreen)
                    .accessibilityLabel(Text("settings.title"))
                }
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView()
                    .environmentObject(settings)
                    .environmentObject(model)
            }
        }
    }
}

