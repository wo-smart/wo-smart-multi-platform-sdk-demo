import XCTest
import WSBleSDK
@testable import WSBleDemo

final class WSErrorFormatterTests: XCTestCase {
    func testMapsAllErrorCodes() {
        XCTAssertEqual(WSErrorCode.allCases.count, 33)
        for code in WSErrorCode.allCases {
            let text = WSErrorFormatter.formatCode(code)
            XCTAssertTrue(text.contains(code.codeName), text)
            XCTAssertTrue(text.contains("\(code.code)"), text)
            XCTAssertGreaterThan(text.count, 12)
        }
    }

    func testMapsMeasureNotWornNotReadyAndUnsupported() {
        XCTAssertTrue(WSErrorFormatter.formatCode(.MEASURE_NOT_WORN).contains("未检测到佩戴"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.NOT_READY).contains("尚未就绪"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.FEATURE_NOT_SUPPORTED).contains("不支持"))
    }

    func testMapsTimeoutFamilyAndBluetoothOff() {
        XCTAssertTrue(WSErrorFormatter.formatCode(.CONNECT_TIMEOUT).contains("超时"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.REPLY_TIMEOUT).contains("超时"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.MEASURE_TIMEOUT).contains("超时"))
        XCTAssertTrue(WSErrorFormatter.formatCode(.BLE_POWERED_OFF).contains("蓝牙已关闭"))
    }

    func testFormatObjectUsesWSError() {
        let text = WSErrorFormatter.formatObject(WSError(.SYNC_BUSY, "busy"))
        XCTAssertTrue(text.contains("同步"))
    }
}
