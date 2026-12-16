//
//  NidOAuth.swift
//
//  Naver ID Login SDK for iOS Swift
//  Copyright (c) 2025-present NAVER Corp.
//  Apache-2.0
//

import UIKit
internal import NidLogin
@_exported import NidCore

public class NidOAuth {
    // MARK: - Model
    private struct Config {
        let clientID: String
        let appName: String
        let callbackMethod: CallbackMethod
    }

    /// 로그인 결과를 반환하는 콜백입니다.
    /// 성공하는 경우 `LoginResult`가  반환되며, 실패하는 경우 `NidError`가 반환됩니다.
    ///
    public typealias LoginResultCompletion = (Result<LoginResult, NidError>) -> Void

    // MARK: - Properties
    /// `NidOAuth`의 싱글톤 인스턴스를 반환합니다.
    ///
    public static let shared: NidOAuth = NidOAuth()

    private lazy var config: Config = {
        return loadConfig()
    }()

    /// 현재 설정된 로그인 방식을 반환합니다.
    /// 기본값은 `.appPreferredWithInAppBrowserFallback` 입니다.
    ///
    private(set) var behavior: LoginBehavior = .appPreferredWithInAppBrowserFallback
    private var isReady: Bool = false

    // MARK: - UseCases
    private let performInitialSetUp: PerformInitialSetUp
    private let performLogin: PerformLogin
    private let manageClientInfo: ManageClientInfo
    private let fetchToken: FetchToken
    private let performLogout: PerformLogout
    private let disconnectAccount: DisconnectAccount
    private let verifyAccessToken: VerifyAccessToken
    private let fetchUserProfile: FetchUserProfile

    // MARK: - Initializer
    private init() {
        let dependencies: OAuthDIContainer
        dependencies = SDKRootDIContainer().makeOAuthDIContainer()
        self.performLogin = dependencies.makePerformLogin()
        self.manageClientInfo = dependencies.makeFetchClientInfo()
        self.fetchToken = dependencies.makeFetchToken()
        self.performLogout = dependencies.makePerformLogout()
        self.disconnectAccount = dependencies.makeDisconnectAccount()
        self.verifyAccessToken = dependencies.makeVerifyAccessToken()
        self.fetchUserProfile = dependencies.makeFetchUserProfile()
        self.performInitialSetUp = dependencies.makePerformInitialSetUp()
    }

    private func loadConfig() -> Config {
        guard isReady else {
            NidLogger.fatalError(NidError.clientError(.initalizeNotCalled))
        }

        let clientInfo = manageClientInfo.load()
        return Config(
            clientID: clientInfo.clientId,
            appName: clientInfo.appName,
            callbackMethod: clientInfo.callbackMethod
        )
    }

    // MARK: - Public Interfaces
    /// 현재 AccessToken을 반환합니다.
    ///
    public var accessToken: AccessToken? {
        return fetchToken.accessToken(clientId: config.clientID)
    }

    /// 로그인 방식을 설정합니다.
    ///  - Parameters:
    ///   - behavior: 지정할 로그인 방식
    ///
    public func setLoginBehavior(_ behavior: LoginBehavior) {
        self.behavior = behavior
    }

    /// NidOAuth를 초기화합니다.
    /// `NidOAuth`를 사용하기 전에, `AppDelegate`의 `didfinishlaunchingWithOptions`에서 호출해야 합니다.
    /// - Parameters:
    ///     - appName: 네이버 로그인 화면에 표시되는 앱 이름
    ///     - clientId: 개발자센터에서 발급한 Client ID
    ///     - universalLink: 네이버앱에서 복귀할 때 우선 사용하는 Universal Link
    /// - Note: `universalLink`는 https 호스트·경로만 허용. 쿼리·프래그먼트 불가.
    ///   미지정 시, 형식이 어긋날 때, 열 수 없을 때는 `urlScheme`으로 복귀.
    ///
    public func initialize(
        appName: String,
        clientId: String,
        universalLink: URL? = nil
    ) {
        do {
            let callbackMethod = try CallbackMethod(urlScheme: CallbackMethod.bundleURLScheme, universalLink: universalLink)
            initialize(appName: appName, clientId: clientId, callbackMethod: callbackMethod)
        } catch {
            // universalLink 가 없을 때와 같은 경로로 떨어진다. 로그인 자체는 urlScheme 으로 성립한다.
            NidLogger.assertionFailure(error)
            initialize(appName: appName, clientId: clientId, callbackMethod: .urlScheme(CallbackMethod.bundleURLScheme))
        }
    }

    private func initialize(
        appName: String,
        clientId: String,
        callbackMethod: CallbackMethod
    ) {
        guard !isReady else {
            return NidLogger.log(NidError.clientError(.multipleInitalizationAttempt))
        }

        performInitialSetUp.prepare()
        manageClientInfo.save(
            clientInfo: .init(
                clientId: clientId,
                callbackMethod: callbackMethod,
                appName: appName
            )
        )
        self.isReady = true
    }

    /// 네이버로 로그인 요청을 수행합니다.
    /// - Parameters:
    ///     - viewController: 로그인 화면을 표시할 뷰컨트롤러. 넘기지 않으면 앱의 활성 윈도우에 표시
    ///     - scopes: 요청할 scope. `.openid`를 포함하면 OIDC로 동작하며 `LoginResult`에 `IDToken` 포함
    ///     - nonce: ID Token에 실을 nonce. 넘기지 않으면 SDK가 생성, `.openid`가 없으면 무시
    ///     - callback: 로그인 결과를 반환하는 콜백
    ///
    public func requestLogin(
        from viewController: UIViewController? = nil,
        scopes: Set<NidScope> = [.profile],
        nonce: String? = nil,
        callback: @escaping LoginResultCompletion
    ) {
        requestLogin(
            requestValue: makeRequestValue(
                authType: .default,
                scopes: scopes,
                nonce: nonce,
                presentingViewController: viewController
            ),
            callback: callback
        )
    }

    /// 토큰 교환 없이 인가 코드만 받습니다. 서드파티 서버가 직접 토큰을 교환하는 경우에만 사용합니다.
    /// - Parameters:
    ///     - viewController: 로그인 화면을 표시할 뷰컨트롤러. 넘기지 않으면 앱의 활성 윈도우에 표시
    ///     - scopes: 요청할 scope. `.openid`를 포함하면 OIDC로 동작하며 `AuthorizationCodeResult`에 nonce 포함
    ///     - nonce: ID Token에 실을 nonce. 넘기지 않으면 SDK가 생성, `.openid`가 없으면 무시
    ///     - callback: 인가 코드를 반환하는 콜백. SDK는 토큰을 교환하지도 저장하지도 않습니다
    ///
    public func requestAuthorizationCode(
        from viewController: UIViewController? = nil,
        scopes: Set<NidScope> = [.profile],
        nonce: String? = nil,
        callback: @escaping (Result<AuthorizationCodeResult, NidError>) -> Void
    ) {
        performLogin.executeForAuthorizationCode(
            using: loginChannel,
            requestValue: makeRequestValue(
                authType: .default,
                scopes: scopes,
                nonce: nonce,
                presentingViewController: viewController
            ),
            callback: callback
        )
    }

    /// 네이버앱에서 들어온 콜백 URL을 처리합니다.
    /// `SceneDelegate`의 `openURLContexts` 혹은 `AppDelegate`의 `openURL`에서 호출합니다.
    /// Universal Link는 `scene(_:continue:)` 혹은 `application(_:continue:restorationHandler:)`에서
    /// `activityType`이 `NSUserActivityTypeBrowsingWeb`인지 확인한 뒤 `webpageURL`을 넘깁니다.
    /// - Parameters:
    ///     - url: 처리할 콜백 URL
    /// - Returns: `NidOAuth`가 처리해야하는 URL이며 처리가 완료되었을 때 `true`, 그렇지 않은 경우 `false`를 반환
    ///
    public func handleURL(_ url: URL) -> Bool {
        return performLogin.handleURL(url)
    }

    /// 로그아웃을 수행합니다.
    /// 클라이언트에 저장된 토큰 정보를 삭제합니다.
    ///
    public func logout() {
        performLogout.execute(clientId: config.clientID)
    }

    /// 연동 해제를 수행합니다.
    /// 클라이언트와 서버에 저장된 토큰 정보를 삭제합니다.
    /// - Parameters:
    ///    - callback: 연동 해제 결과를 반환하는 콜백. 연동 해제에 실패하는 경우 `Result`로 에러가 반환됩니다.
    /// - Note:
    /// 로그인 상태가 아닐 때 연동 해제를 호출하더라도 `Result`로 성공이 반환됩니다.
    ///
    public func disconnect(callback: @escaping (Result<Void, NidError>) -> Void) {
        disconnectAccount.execute(
            clientId: config.clientID,
            accessToken: accessToken,
            callback: callback
        )
    }

    /// 사용자에게 프로필 항목 접근 권한 동의를 재요청합니다.
    /// - Parameters:
    ///   - viewController: 권한 재요청 화면을 표시할 뷰컨트롤러. 넘기지 않으면 앱의 활성 윈도우에 표시
    ///   - scopes: 요청할 scope. `.openid`를 포함하면 OIDC로 동작하며 `LoginResult`에 `IDToken` 포함
    ///   - nonce: ID Token에 실을 nonce. 넘기지 않으면 SDK가 생성, `.openid`가 없으면 무시
    ///   - callback: 권한 재요청 결과를 반환하는 콜백
    ///
    public func repromptPermissions(
        from viewController: UIViewController? = nil,
        scopes: Set<NidScope> = [.profile],
        nonce: String? = nil,
        callback: @escaping LoginResultCompletion
    ) {
        requestLogin(
            requestValue: makeRequestValue(
                authType: .reprompt,
                scopes: scopes,
                nonce: nonce,
                presentingViewController: viewController
            ),
            callback: callback
        )
    }

    /// 사용자에게 다시 한번 인증을 수행하게끔합니다.
    /// - Parameters:
    ///     - viewController: 재인증 화면을 표시할 뷰컨트롤러. 넘기지 않으면 앱의 활성 윈도우에 표시
    ///     - scopes: 요청할 scope. `.openid`를 포함하면 OIDC로 동작하며 `LoginResult`에 `IDToken` 포함
    ///     - nonce: ID Token에 실을 nonce. 넘기지 않으면 SDK가 생성, `.openid`가 없으면 무시
    ///     - callback: 재인증 결과를 반환하는 콜백
    ///
    public func reauthenticate(
        from viewController: UIViewController? = nil,
        scopes: Set<NidScope> = [.profile],
        nonce: String? = nil,
        callback: @escaping LoginResultCompletion
    ) {
        requestLogin(
            requestValue: makeRequestValue(
                authType: .reauthenticate,
                scopes: scopes,
                nonce: nonce,
                presentingViewController: viewController
            ),
            callback: callback
        )
    }

    /// AccessToken의 유효성을 검증합니다.
    /// - Parameters:
    ///    - accessToken: 검증할 AccessToken 값
    ///    - callback: 검증 결과를 반환하는 콜백으로, 유효한 경우 `true`, 그렇지 않은 경우 `false`를 반환합니다.
    /// - Note:
    ///  LoginResult로 받은 `AccessToken`혹은 `NidOAuth`의 `accessToken`의 `tokenString`을 인자로 넘겨야 합니다.
    ///
    public func verifyAccessToken(_ accessToken: String, callback: @escaping (Result<Bool, NidError>) -> Void) {
        verifyAccessToken.execute(accessToken: accessToken, callback: callback)
    }

    /// 사용자의 프로필 정보를 가져옵니다.
    /// - Parameters:
    ///    - accessToken: 프로필 정보를 가져오는 데에 필요한 AccessToken 값
    ///    - callback: 프로필 정보를 반환하는 콜백으로, 프로필 항목 이름이 key, 값이 value인 Dictionary를 반환합니다.
    /// - Note:
    ///  LoginResult로 받은 `AccessToken`혹은 `NidOAuth`의 `accessToken`의 `tokenString`을 인자로 넘겨야 합니다.
    ///
    public func getUserProfile(accessToken: String, callback: @escaping (Result<[String: String], NidError>) -> Void) {
        fetchUserProfile.execute(accessToken: accessToken, callback: callback)
    }
}

// MARK: - Private Methods
extension NidOAuth {
    private func makeRequestValue(
        authType: AuthType,
        scopes: Set<NidScope>,
        nonce: String?,
        presentingViewController: UIViewController?
    ) -> LoginRequestValue {
        LoginRequestValue(
            clientId: config.clientID,
            callbackMethod: config.callbackMethod,
            appName: config.appName,
            authType: authType,
            scopes: scopes,
            nonce: nonce,
            presentingViewController: presentingViewController
        )
    }

    private func requestLogin(requestValue: LoginRequestValue, callback: @escaping LoginResultCompletion) {
        performLogin.execute(
            using: loginChannel,
            requestValue: requestValue,
            callback: callback
        )
    }

    private var loginChannel: PerformLogin.LoginChannel {
        if behavior == .app || (behavior == .appPreferredWithInAppBrowserFallback && isNaverAppInstalled()) {
            return .naverApp
        } else {
            return .inAppBrowser
        }
    }

    private func isNaverAppInstalled() -> Bool {
        UIApplication.shared.canOpenURLScheme("\(Constant.naverAppThirdLoginScheme)://")
    }
}
