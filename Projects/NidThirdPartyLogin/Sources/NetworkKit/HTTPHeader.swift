//
//  HTTPHeader.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

package struct HTTPHeader: Equatable, Hashable {
    package let key: String
    package let value: String

    package init(key: String, value: String) {
        self.key = key
        self.value = value
    }

    package func hash(into hasher: inout Hasher) {
        hasher.combine(key)
    }

    package static func == (lhs: HTTPHeader, rhs: HTTPHeader) -> Bool {
        return lhs.key == rhs.key
    }
}

extension HTTPHeader: CustomStringConvertible {
    package var description: String {
        "\(key): \(value)"
    }
}

extension HTTPHeader {
    package static func contentType(_ value: String) -> HTTPHeader {
        return HTTPHeader(key: "Content-Type", value: value)
    }

    package static func contentType(_ contentType: ContentType) -> HTTPHeader {
        return HTTPHeader(key: "Content-Type", value: contentType.rawValue)
    }

    package static func userAgent(_ value: String) -> HTTPHeader {
        return HTTPHeader(key: "User-Agent", value: value)
    }

    package static func authorization(type: TokenType, _ value: String) -> HTTPHeader {
        return HTTPHeader(key: "Authorization", value: "\(type.rawValue) \(value)")
    }
}
