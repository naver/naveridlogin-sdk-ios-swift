//
//  NidScope.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

/// 로그인에서 요청할 scope. `.openid`를 넣으면 OIDC로 동작해 응답에 id_token이 실린다.
/// 정의된 scope 외의 값이 필요하면 `.custom`을 쓴다.
public enum NidScope: Hashable {
    case openid
    case profile
    case custom(String)

    var value: String {
        switch self {
        case .openid: return "openid"
        case .profile: return "profile"
        case .custom(let value): return value
        }
    }

    public static func == (lhs: NidScope, rhs: NidScope) -> Bool {
        lhs.value == rhs.value
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(value)
    }
}

extension Set<NidScope> {
    /// .custom("openid profile") 처럼 한 케이스에 여러 scope가 들어와도 개별 scope로 다룬다.
    private var values: Set<String> {
        var result: Set<String> = []
        for scope in self {
            for value in scope.value.split(separator: " ") {
                result.insert(String(value))
            }
        }
        return result
    }

    package var parameterValue: String {
        values.sorted().joined(separator: " ")
    }

    package var expectsIDToken: Bool {
        values.contains(NidScope.openid.value)
    }
}
