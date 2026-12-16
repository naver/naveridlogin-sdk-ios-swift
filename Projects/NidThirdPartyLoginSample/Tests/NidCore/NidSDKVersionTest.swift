//
//  NidSDKVersionTest.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Testing
import Foundation
@testable import NidCore

struct NidSDKVersionTest {

    @Test("SDK 버전의 숫자 부분과 NidCore 번들 버전이 일치하는지 확인한다.")
    func bundleVersionMatchesConstant() throws {
        let bundle = Bundle(for: NidLogger.self)
        let bundleVersion = try #require(bundle.infoDictionary?["CFBundleShortVersionString"] as? String)

        let expectedVersion = NidSDKVersion.current.components(separatedBy: "-")[0]

        #expect(
            bundleVersion == expectedVersion,
            "번들 버전(\(bundleVersion))이 SDK 버전의 숫자 부분(\(expectedVersion))과 다릅니다. tuist clean manifests projectDescriptionHelpers && tuist generate 실행이 필요합니다."
        )
    }
}
