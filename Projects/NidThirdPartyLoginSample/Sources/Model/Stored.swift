//
//  Stored.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Combine
import Foundation

/// UserDefaults 에 읽고 쓰는 프로퍼티. 값이 바뀌면 소속 ObservableObject 의 갱신을 알린다.
/// `@Stored("key") var flag = false` 처럼 써서 저장·로드 코드를 매 프로퍼티마다 반복하지 않는다.
@propertyWrapper
struct Stored<Value> {
    private let key: String
    private let defaultValue: Value
    private let read: (UserDefaults, String, Value) -> Value
    private let write: (UserDefaults, String, Value) -> Void
    private let defaults = UserDefaults.standard

    static subscript<Owner: ObservableObject>(
        _enclosingInstance owner: Owner,
        wrapped wrappedKeyPath: ReferenceWritableKeyPath<Owner, Value>,
        storage storageKeyPath: ReferenceWritableKeyPath<Owner, Stored<Value>>
    ) -> Value where Owner.ObjectWillChangePublisher == ObservableObjectPublisher {
        get {
            let box = owner[keyPath: storageKeyPath]
            return box.read(box.defaults, box.key, box.defaultValue)
        }
        set {
            owner.objectWillChange.send()
            let box = owner[keyPath: storageKeyPath]
            box.write(box.defaults, box.key, newValue)
        }
    }

    // 실제 저장·로드는 위 subscript(소속 ObservableObject 기준)가 담당한다.
    // 이 접근자는 프로퍼티 래퍼 문법을 성립시키기 위한 형식상의 것이다.
    var wrappedValue: Value {
        get { defaultValue }
        set { }
    }
}

extension Stored where Value == Bool {
    init(wrappedValue: Value, _ key: String) {
        self.key = key
        self.defaultValue = wrappedValue
        self.read = { $0.object(forKey: $1) as? Bool ?? $2 }
        self.write = { $0.set($2, forKey: $1) }
    }
}

extension Stored where Value == String {
    init(wrappedValue: Value, _ key: String) {
        self.key = key
        self.defaultValue = wrappedValue
        self.read = { $0.string(forKey: $1) ?? $2 }
        self.write = { $0.set($2, forKey: $1) }
    }
}

extension Stored where Value: RawRepresentable, Value.RawValue == String {
    init(wrappedValue: Value, _ key: String) {
        self.key = key
        self.defaultValue = wrappedValue
        self.read = { $0.string(forKey: $1).flatMap(Value.init(rawValue:)) ?? $2 }
        self.write = { $0.set($2.rawValue, forKey: $1) }
    }
}
