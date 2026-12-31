import XCTest
import WSBleSDK
@testable import WSBleDemo

final class WSErrorFormatterTests: XCTestCase {
    override func tearDown() {
        DisplayLabels.isEnglish = false
        super.tearDown()
    }

    func testMapsAllErrorCodesInBothLanguagesWithoutDeveloperJargon() {
        XCTAssertEqual(WSErrorCode.allCases.count, 33)
        XCTAssertEqual(WSErrorFormatter.errorMessages.count, WSErrorCode.allCases.count)

        for code in WSErrorCode.allCases {
            DisplayLabels.isEnglish = false
            let zh = WSErrorFormatter.formatCode(code, rawMessage: "internal raw error")
            XCTAssertFalse(zh.isEmpty)
            XCTAssertFalse(zh.contains("SDK"), "Chinese message should not expose SDK: \(zh)")
            XCTAssertFalse(zh.contains(code.codeName), "Chinese message should not expose codeName: \(zh)")
            XCTAssertFalse(zh.contains("internal raw error"), "Should not leak rawMessage: \(zh)")

            DisplayLabels.isEnglish = true
            let en = WSErrorFormatter.formatCode(code, rawMessage: "internal raw error")
            XCTAssertFalse(en.isEmpty)
            XCTAssertFalse(en.contains("SDK"), "English message should not expose SDK: \(en)")
            XCTAssertFalse(en.contains(code.codeName), "English message should not expose codeName: \(en)")
            XCTAssertFalse(en.contains("internal raw error"), "Should not leak rawMessage: \(en)")
        }
    }

    func testMapsMeasureNotWornNotReadyAndUnsupported() {
        DisplayLabels.isEnglish = false
        XCTAssertTrue(WSErrorFormatter.formatCode(.MEASURE_NOT_WORN).contains("未检测到佩戴"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.NOT_READY).contains("准备中"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.FEATURE_NOT_SUPPORTED).contains("不支持"))

        DisplayLabels.isEnglish = true
        XCTAssertTrue(WSErrorFormatter.formatCode(.MEASURE_NOT_WORN).lowercased().contains("not detected"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.FEATURE_NOT_SUPPORTED).lowercased().contains("not supported"))
    }

    func testMapsTimeoutFamilyAndBluetoothOff() {
        DisplayLabels.isEnglish = false
        XCTAssertTrue(WSErrorFormatter.formatCode(.CONNECT_TIMEOUT).contains("超时"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.REPLY_TIMEOUT).contains("超时"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.MEASURE_TIMEOUT).contains("超时"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.BLE_POWERED_OFF).contains("蓝牙已关闭"))
    }

    func testFormatObjectUsesWSErrorWithoutLeakingRawMessage() {
        DisplayLabels.isEnglish = false
        let text = WSErrorFormatter.formatObject(WSError(.SYNC_BUSY, "sync_busy_internal"))
        XCTAssertTrue(text.contains("同步"))
        XCTAssertFalse(text.contains("sync_busy_internal"))
    }
}
