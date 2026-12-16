//
//  IDTokenVerifier.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation
import Security

/// 네이버 JWKS 로 ID Token 서명을 검증하고 iss·aud·exp 를 대조한다.
/// SDK 는 nonce 만 대조하므로, 서명 검증이 어떻게 되는지 샘플에서 보여주기 위한 것이다.
struct IDTokenVerifier {
    static let jwksURL = URL(string: "https://nid.naver.com/oauth2/jwks")!
    static let issuer = "https://nid.naver.com"

    struct Report {
        let kid: String
        let signatureValid: Bool
        let issuer: String
        let issuerMatches: Bool
        let audience: String
        let audienceMatches: Bool
        let expiresAt: Date?
        let isExpired: Bool

        var isValid: Bool { signatureValid && issuerMatches && audienceMatches && !isExpired }
    }

    enum VerifyError: LocalizedError {
        case malformedToken
        case unsupportedAlgorithm(String)
        case keyNotFound(kid: String)
        case invalidKey

        var errorDescription: String? {
            switch self {
            case .malformedToken: "ID Token 형식이 JWT 가 아닙니다."
            case .unsupportedAlgorithm(let alg): "지원하지 않는 서명 알고리즘: \(alg)"
            case .keyNotFound(let kid): "JWKS 에 kid \(kid) 가 없습니다."
            case .invalidKey: "JWK 를 공개키로 변환하지 못했습니다."
            }
        }
    }

    private struct JWKS: Decodable {
        let keys: [JWK]
    }

    private struct JWK: Decodable {
        let kid: String
        let kty: String
        let n: String
        let e: String
    }

    func verify(_ rawValue: String, clientID: String) async throws -> Report {
        let parts = rawValue.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3,
              let headerData = Data(base64URL: parts[0]),
              let payloadData = Data(base64URL: parts[1]),
              let signature = Data(base64URL: parts[2]),
              let header = try JSONSerialization.jsonObject(with: headerData) as? [String: Any],
              let payload = try JSONSerialization.jsonObject(with: payloadData) as? [String: Any],
              let kid = header["kid"] as? String
        else { throw VerifyError.malformedToken }

        let alg = header["alg"] as? String ?? ""
        guard alg == "RS256" else { throw VerifyError.unsupportedAlgorithm(alg) }

        let (data, _) = try await URLSession.shared.data(from: Self.jwksURL)
        let jwks = try JSONDecoder().decode(JWKS.self, from: data)
        guard let jwk = jwks.keys.first(where: { $0.kid == kid && $0.kty == "RSA" }) else {
            throw VerifyError.keyNotFound(kid: kid)
        }
        guard let modulus = Data(base64URL: jwk.n),
              let exponent = Data(base64URL: jwk.e),
              let publicKey = Self.rsaPublicKey(modulus: modulus, exponent: exponent)
        else { throw VerifyError.invalidKey }

        let signedMessage = Data("\(parts[0]).\(parts[1])".utf8)
        let signatureValid = SecKeyVerifySignature(
            publicKey, .rsaSignatureMessagePKCS1v15SHA256,
            signedMessage as CFData, signature as CFData, nil
        )

        let issuer = payload["iss"] as? String ?? ""
        let audiences = (payload["aud"] as? [String]) ?? (payload["aud"] as? String).map { [$0] } ?? []
        let expiresAt = (payload["exp"] as? TimeInterval).map(Date.init(timeIntervalSince1970:))

        return Report(
            kid: kid,
            signatureValid: signatureValid,
            issuer: issuer,
            issuerMatches: issuer == Self.issuer,
            audience: audiences.joined(separator: ", "),
            audienceMatches: audiences.contains(clientID),
            expiresAt: expiresAt,
            isExpired: expiresAt.map { $0 <= Date() } ?? true
        )
    }

    // SecKeyCreateWithData 는 RSA 공개키를 PKCS#1 DER(SEQUENCE { INTEGER n, INTEGER e }) 로 받는다.
    private static func rsaPublicKey(modulus: Data, exponent: Data) -> SecKey? {
        let body = derInteger(modulus) + derInteger(exponent)
        let der = Data([0x30]) + derLength(body.count) + body
        let attributes: [CFString: Any] = [
            kSecAttrKeyType: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass: kSecAttrKeyClassPublic,
            kSecAttrKeySizeInBits: modulus.count * 8
        ]
        return SecKeyCreateWithData(der as CFData, attributes as CFDictionary, nil)
    }

    private static func derInteger(_ value: Data) -> Data {
        var bytes = Data(value.drop { $0 == 0 })
        if let first = bytes.first, first & 0x80 != 0 { bytes.insert(0x00, at: 0) }
        return Data([0x02]) + derLength(bytes.count) + bytes
    }

    private static func derLength(_ length: Int) -> Data {
        guard length >= 0x80 else { return Data([UInt8(length)]) }
        var value = length
        var bytes: [UInt8] = []
        while value > 0 {
            bytes.insert(UInt8(value & 0xff), at: 0)
            value >>= 8
        }
        return Data([0x80 | UInt8(bytes.count)]) + bytes
    }
}

private extension Data {
    init?<S: StringProtocol>(base64URL text: S) {
        var base64 = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
        self.init(base64Encoded: base64)
    }
}
