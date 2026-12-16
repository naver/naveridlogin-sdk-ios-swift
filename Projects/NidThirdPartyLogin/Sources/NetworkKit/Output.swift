//
//  Output.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

package struct Output<T: Decodable & Sendable>: Sendable {
    package let response: T
    package let statusCode: Int
}
