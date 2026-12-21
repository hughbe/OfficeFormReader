//
//  fmString.swift
//  
//
//  Created by Hugh Bellamy on 29/11/2020.
//

import DataStream

/// [MS-OFORMS] 2.4.14.4 fmString
/// An array of characters that specifies the value of a Unicode string. The size of the string is specified by the cb of the
/// CountOfBytesWithCompressionFlag or the cch of the CountOfCharsWithCompressionFlag associated with this string. Whether the characters
/// are those of a compressed string is specified by the fCompressed of the CountOfBytesWithCompressionFlag or
/// CountOfCharsWithCompressionFlag associated with this fmString.
public struct fmString {
    public let value: String
    
    public init(dataStream: inout DataStream, count: CountOfBytesWithCompressionFlag) throws {
        let startPosition = dataStream.position
        guard let byteCount = Int(exactly: count.cb) else {
            throw OfficeFormFileError.corrupted
        }

        if count.fCompressed {
            let compressedBytes = try dataStream.readBytes(count: byteCount)
            let (decodedByteCount, overflow) = compressedBytes.count.multipliedReportingOverflow(by: 2)
            guard !overflow else {
                throw OfficeFormFileError.corrupted
            }
            var utf16Bytes: [UInt8] = []
            utf16Bytes.reserveCapacity(decodedByteCount)
            for byte in compressedBytes {
                utf16Bytes.append(byte)
                utf16Bytes.append(0)
            }

            var utf16Stream = DataStream(utf16Bytes)
            guard let value = try utf16Stream.readString(count: utf16Bytes.count, encoding: .utf16LittleEndian) else {
                throw OfficeFormFileError.corrupted
            }
            self.value = value
        } else {
            guard byteCount % 2 == 0 else {
                throw OfficeFormFileError.corrupted
            }
            guard let value = try dataStream.readString(count: byteCount, encoding: .utf16LittleEndian) else {
                throw OfficeFormFileError.corrupted
            }
            self.value = value
        }
        
        /// Property values that are strings are padded to a length that is divisible by 4, as specified in section 2.4.14. Strings that are stored
        /// as part of a property of another type are not padded.
        try dataStream.fourByteAlign(startPosition: startPosition)
    }
    
    public init(dataStream: inout DataStream, count: CountOfCharsWithCompressionFlag) throws {
        let startPosition = dataStream.position
        guard let charCount = Int(exactly: count.cch) else {
            throw OfficeFormFileError.corrupted
        }

        if count.fCompressed {
            let compressedBytes = try dataStream.readBytes(count: charCount)
            let (decodedByteCount, overflow) = compressedBytes.count.multipliedReportingOverflow(by: 2)
            guard !overflow else {
                throw OfficeFormFileError.corrupted
            }
            var utf16Bytes: [UInt8] = []
            utf16Bytes.reserveCapacity(decodedByteCount)
            for byte in compressedBytes {
                utf16Bytes.append(byte)
                utf16Bytes.append(0)
            }

            var utf16Stream = DataStream(utf16Bytes)
            guard let value = try utf16Stream.readString(count: utf16Bytes.count, encoding: .utf16LittleEndian) else {
                throw OfficeFormFileError.corrupted
            }
            self.value = value
        } else {
            let (byteCount, overflow) = charCount.multipliedReportingOverflow(by: 2)
            guard !overflow else {
                throw OfficeFormFileError.corrupted
            }
            guard let value = try dataStream.readString(count: byteCount, encoding: .utf16LittleEndian) else {
                throw OfficeFormFileError.corrupted
            }
            self.value = value
        }
        
        /// Property values that are strings are padded to a length that is divisible by 4, as specified in section 2.4.14. Strings that are stored
        /// as part of a property of another type are not padded.
        try dataStream.fourByteAlign(startPosition: startPosition)
    }
}
