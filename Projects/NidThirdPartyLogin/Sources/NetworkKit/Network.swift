//
//  Network.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import Foundation

package protocol Network {
    func send<T: Request>(_ request: T, completion: @escaping (Result<Output<T.Response>, NetworkError>) -> Void)
}

package final class DefaultNetwork: Network {
    private let session: URLSessionProtocol

    package init(session: URLSessionProtocol = URLSession.shared) {
        self.session = session
    }

    package func send<T: Request>(_ request: T, completion: @escaping (Result<Output<T.Response>, NetworkError>) -> Void) {
        let mainThreadCompletion: (Result<Output<T.Response>, NetworkError>) -> Void = { result in
            DispatchQueue.main.async {
                completion(result)
            }
        }
        
        var urlRequest: URLRequest!
        do {
            urlRequest = try RequestFactory(request: request).urlRequestRepresentation()
        } catch {
            return mainThreadCompletion(.failure(error))
        }

        session.dataTask(with: urlRequest) { data, response, error in
            if let error {
                return mainThreadCompletion(.failure(.urlSessionInternalError(error: error)))
            }

            guard let data = data else {
                return mainThreadCompletion(.failure(.invalidResponse))
            }

            // 본문 없이 상태 코드로만 결과를 알리는 API가 있어 빈 응답을 빈 JSON 객체로 본다.
            let body = data.isEmpty ? Data("{}".utf8) : data

            guard let decodedData = try? JSONDecoder().decode(T.Response.self, from: body) else {
                return mainThreadCompletion(.failure(.decodingFailed(data: data, to: T.Response.self)))
            }

            let output = Output(
                response: decodedData,
                statusCode: (
                    response as? HTTPURLResponse
                )?.statusCode ?? 0
            )
            mainThreadCompletion(.success(output))
        }.resume()
    }
}
