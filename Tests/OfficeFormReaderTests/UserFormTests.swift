import XCTest
import DataStream
import CompoundFileReader
@testable import OfficeFormReader

final class UserFormTests: XCTestCase {
    func testExample() throws {
        do {
            let data = try getData(name: "VBA File", fileExtension: "doc")
            let parentFile = try CompoundFile(data: data)
            let macros = parentFile.rootStorage["Macros"]!
            let form = try UserForm(storage: macros["UserForm1"]!)
            XCTAssertEqual(15, form.formControl.siteData.sites.count)
            XCTAssertEqual("Label1", form.formControl.siteData.sites[0].extraDataBlock.name?.value)
            XCTAssertEqual("Tag", form.formControl.siteData.sites[0].extraDataBlock.tag?.value)
            XCTAssertEqual("TextBox1", form.formControl.siteData.sites[1].extraDataBlock.name?.value)
            XCTAssertNil(form.formControl.siteData.sites[1].extraDataBlock.tag?.value)
            XCTAssertEqual("CommandButton1", form.formControl.siteData.sites[2].extraDataBlock.name?.value)
            XCTAssertNil(form.formControl.siteData.sites[2].extraDataBlock.tag?.value)
            
            XCTAssertEqual(15, form.objectData.embeddedControls.count)
        }
    }

    func testCompressedFmStringUsesUtf16LowBytes() throws {
        var countStream = DataStream([0x02, 0x00, 0x00, 0x80])
        let count = try CountOfBytesWithCompressionFlag(dataStream: &countStream)

        var stringStream = DataStream([0x41, 0xC5, 0x00, 0x00])
        let string = try fmString(dataStream: &stringStream, count: count)

        XCTAssertEqual("A\u{00C5}", string.value)
        XCTAssertEqual(4, stringStream.position)
    }

    func testUncompressedFmStringUsesUtf16LittleEndian() throws {
        var countStream = DataStream([0x04, 0x00, 0x00, 0x00])
        let count = try CountOfBytesWithCompressionFlag(dataStream: &countStream)

        var stringStream = DataStream([0x41, 0x00, 0xC5, 0x00])
        let string = try fmString(dataStream: &stringStream, count: count)

        XCTAssertEqual("A\u{00C5}", string.value)
    }

    func testCompressedFmStringCountInCharacters() throws {
        var countStream = DataStream([0x02, 0x00, 0x00, 0x80])
        let count = try CountOfCharsWithCompressionFlag(dataStream: &countStream)

        var stringStream = DataStream([0x41, 0xC5, 0x00, 0x00])
        let string = try fmString(dataStream: &stringStream, count: count)

        XCTAssertEqual("A\u{00C5}", string.value)
    }

    func testTruncatedFmStringThrowsInsteadOfCrashing() throws {
        var countStream = DataStream([0x02, 0x00, 0x00, 0x80])
        let count = try CountOfBytesWithCompressionFlag(dataStream: &countStream)

        var stringStream = DataStream([0x41])
        XCTAssertThrowsError(try fmString(dataStream: &stringStream, count: count))
    }

    func testInvalidUtf16FmStringThrows() throws {
        var countStream = DataStream([0x02, 0x00, 0x00, 0x00])
        let count = try CountOfBytesWithCompressionFlag(dataStream: &countStream)
        var stringStream = DataStream([0x00, 0xD8, 0x00, 0x00])
        XCTAssertThrowsError(try fmString(dataStream: &stringStream, count: count))
    }

    func testOversizedFmStringCharacterCountThrows() throws {
        var countStream = DataStream([0xFF, 0xFF, 0xFF, 0x7F])
        let count = try CountOfCharsWithCompressionFlag(dataStream: &countStream)
        var stringStream = DataStream([])
        XCTAssertThrowsError(try fmString(dataStream: &stringStream, count: count))
    }
}
