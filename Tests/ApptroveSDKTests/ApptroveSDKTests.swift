//
//  ApptroveSDKTests.swift
//  ApptroveSDKTests
//
//  Updated by Satyam Jha on 04/02/26.
//

import XCTest
@testable import ApptroveSDK

final class ApptroveSDKTests: XCTestCase {
    func testSDKVersion() {
        // Test that SDK version constant is accessible
        XCTAssertFalse(Constants.SDK_VERSION.isEmpty)
        XCTAssertEqual(Constants.SDK_VERSION, "2.1.6")
    }
    
    func testAppTroveEventCreation() {
        // Test event creation
        let event = AppTroveEvent(id: "test_event")
        XCTAssertEqual(event.id, "test_event")
    }
    
    func testSDKConfigCreation() {
        // Test config creation
        let config = AppTroveSDKConfig(appToken: "test-token", env: AppTroveSDKConfig.ENV_DEVELOPMENT)
        XCTAssertEqual(config.appToken, "test-token")
        XCTAssertEqual(config.env, AppTroveSDKConfig.ENV_DEVELOPMENT)
    }

    // MARK: - Synced from native iOS SDK 2.1.6

    func testEventParams11To15InPayload() {
        let event = AppTroveEvent(id: "evt")
        event.param11 = "a"
        event.param12 = "b"
        event.param13 = "c"
        event.param14 = "d"
        event.param15 = "e"
        let map = event.getHashMap()
        XCTAssertEqual(map["param11"] as? String, "a")
        XCTAssertEqual(map["param12"] as? String, "b")
        XCTAssertEqual(map["param13"] as? String, "c")
        XCTAssertEqual(map["param14"] as? String, "d")
        XCTAssertEqual(map["param15"] as? String, "e")
    }

    func testFormatTimeMicros() {
        // 2021-01-01T00:00:00.123456Z
        let date = Date(timeIntervalSince1970: 1_609_459_200.123456)
        let str = Utils.formatTimeMicros(date: date)
        XCTAssertTrue(str.hasPrefix("2021-01-01T00:00:00.12345"), str)
        XCTAssertTrue(str.range(of: #"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{6}Z$"#, options: .regularExpression) != nil, str)
    }

    func testEventCreatedAtUsesTriggerTime() {
        let wrk = AppTroveWorkRequest(kind: AppTroveWorkRequest.KIND_EVENT, appToken: "t", mode: "development")
        wrk.installTime = "2021-01-01T00:00:00.000Z"
        wrk.createdAt = "2021-01-01T00:00:00.123456Z"
        XCTAssertEqual(wrk.getData()["createdAt"] as? String, "2021-01-01T00:00:00.123456Z")
        let fallback = AppTroveWorkRequest(kind: AppTroveWorkRequest.KIND_EVENT, appToken: "t", mode: "development")
        fallback.installTime = "2021-01-01T00:00:00.000Z"
        XCTAssertFalse((fallback.getData()["createdAt"] as? String ?? "").isEmpty)
    }

    func testCacheManagerHasKey() {
        let key = "unit_test_has_key_\(UUID().uuidString)"
        XCTAssertFalse(CacheManager.hasKey(key: key))
        CacheManager.setBool(key: key, value: false)
        XCTAssertTrue(CacheManager.hasKey(key: key))
        UserDefaults.standard.removeObject(forKey: Constants.SHARED_PREF_NAME + "_" + key)
    }

    func testSkanComputeParsesErrorReply() {
        let body = #"{"success":false,"message":"cv mapping not found","data":null}"#.data(using: .utf8)
        let res = SkanComputeResponse.parse(from: body)
        XCTAssertNotNil(res)
        XCTAssertEqual(res?.isSuccess, false)
        XCTAssertEqual(res?.message, "cv mapping not found")
        XCTAssertEqual(res?.shouldApplyToApple, false)
    }

    func testSkanComputeParsesSuccessReply() {
        let body = #"{"success":true,"message":"ok","data":{"active":true,"fine_cv":12,"coarse_cv":"medium","lock":false}}"#.data(using: .utf8)
        let res = SkanComputeResponse.parse(from: body)
        XCTAssertEqual(res?.shouldApplyToApple, true)
        XCTAssertEqual(res?.validFineCv, 12)
        XCTAssertEqual(res?.mappedCoarseValue, .medium)
    }

    func testSSLPinningConfigDefaultsOff() {
        let config = AppTroveSDKConfig(appToken: "t", env: AppTroveSDKConfig.ENV_DEVELOPMENT)
        XCTAssertFalse(config.isSSLPinningEnabled())
        config.setSSLPinningEnabled(true)
        XCTAssertTrue(config.isSSLPinningEnabled())
        XCTAssertEqual(SSLPinning.pins.count, 4)
    }

    func testPinnedHostsOnlyApptroveIo() throws {
        let manager = AppTroveServerTrustManager()
        XCTAssertNotNil(try manager.serverTrustEvaluator(forHost: "events.apptrove.io"))
        XCTAssertNotNil(try manager.serverTrustEvaluator(forHost: "SDKR.APPTROVE.IO"))
        XCTAssertNil(try manager.serverTrustEvaluator(forHost: "example.com"))
        XCTAssertNil(try manager.serverTrustEvaluator(forHost: "apptrove.io.evil.com"))
    }

    func testAppTroveIdNotReadyBeforeInitialize() {
        XCTAssertFalse(AppTroveSDK.isAppTroveIdReady())
    }

    func testBaseUrlsUseApptroveDomain() {
        XCTAssertEqual(Constants.BASE_URL, "events.apptrove.io/v1")
        XCTAssertEqual(Constants.BASE_URL_DL, "sdkr.apptrove.io/dl")
        XCTAssertEqual(Constants.BASE_URL_DYNAMIC_LINK, "sdkr.apptrove.io/api/v4/ug/dlg/")
    }

    func testDeviceUserAgentIsHeaderSafe() {
        let ua = Utils.deviceUserAgent
        XCTAssertFalse(ua.isEmpty)
        XCTAssertTrue(ua.unicodeScalars.allSatisfy { (32...126).contains($0.value) }, ua)
    }
}

