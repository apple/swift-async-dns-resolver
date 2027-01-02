//===----------------------------------------------------------------------===//
//
// This source file is part of the SwiftAsyncDNSResolver open source project
//
// Copyright (c) 2026 Apple Inc. and the SwiftAsyncDNSResolver project authors
// Licensed under Apache License v2.0
//
// See LICENSE.txt for license information
// See CONTRIBUTORS.txt for the list of SwiftAsyncDNSResolver project authors
//
// SPDX-License-Identifier: Apache-2.0
//
//===----------------------------------------------------------------------===//

import Testing

@testable import AsyncDNSResolver

#if canImport(Darwin)
import dnssd

@Suite("DNSSDReplyHandlerTests")
struct DNSSDReplyHandlerTests {
    /// length == 0 means there is no rdata at all; the handler must throw.
    @Test
    func parseTXTZeroLengthShouldThrow() throws {
        let bytes: [UInt8] = [0]
        _ = bytes.withUnsafeBufferPointer { ptr in
            #expect(throws: (any Error).self) {
                try DNSSD.TXTQueryReplyHandler.instance.parseRecord(
                    data: ptr.baseAddress,
                    length: 0,
                    ttl: 0
                )
            }
        }
    }

    /// A well-formed single-string TXT record: one length-prefix byte
    /// followed by exactly that many ASCII bytes.
    @Test
    func parseTXTWellFormed() throws {
        let bytes: [UInt8] = [3, UInt8(ascii: "a"), UInt8(ascii: "b"), UInt8(ascii: "c")]
        try bytes.withUnsafeBufferPointer { buf in
            let record = try DNSSD.TXTQueryReplyHandler.instance.parseRecord(
                data: buf.baseAddress,
                length: UInt16(buf.count),
                ttl: 0
            )
            #expect(record?.txt == "abc")
        }
    }

    @Test
    func parseTXTLengthPrefixExceedsBufferShouldThrow() throws {
        // rdata: [10, 'a', 'b'] — prefix claims 10 bytes but only 2 follow
        let bytes: [UInt8] = [10, 97, 98]
        _ = bytes.withUnsafeBufferPointer { buf in
            #expect(throws: (any Error).self) {
                try DNSSD.TXTQueryReplyHandler.instance.parseRecord(
                    data: buf.baseAddress,
                    length: UInt16(buf.count),
                    ttl: 0
                )
            }
        }
    }

    @Test
    func aRecordHasTTL() async throws {
        let records = try await self.records(
            from: DNSSD.AQueryReplyHandler.instance,
            replies: [(rdata: [192, 0, 2, 1], ttl: 300), (rdata: [192, 0, 2, 2], ttl: 0)]
        )
        #expect(
            records == [
                ARecord(address: .init(address: "192.0.2.1"), ttl: 300),
                ARecord(address: .init(address: "192.0.2.2"), ttl: 0),
            ]
        )
    }

    @Test
    func aaaaRecordHasTTL() async throws {
        let address: [UInt8] = [0x20, 0x01, 0x0d, 0xb8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1]
        let records = try await self.records(
            from: DNSSD.AAAAQueryReplyHandler.instance,
            replies: [(rdata: address, ttl: 300)]
        )
        #expect(records == [AAAARecord(address: .init(address: "2001:db8::1"), ttl: 300)])
    }

    /// Passes `replies` through the same path as replies from dnssd.
    private func records<Handler: DNSSDQueryReplyHandler>(
        from handler: Handler,
        replies: [(rdata: [UInt8], ttl: UInt32)]
    ) async throws -> [Handler.Record] {
        let stream = AsyncThrowingStream<Handler.Record, Error> { continuation in
            let replyHandler = DNSSD.QueryReplyHandler(handler: handler, continuation)
            for reply in replies {
                reply.rdata.withUnsafeBytes { buffer in
                    replyHandler.handleRecord(
                        errorCode: DNSServiceErrorType(kDNSServiceErr_NoError),
                        data: buffer.baseAddress,
                        length: UInt16(buffer.count),
                        ttl: reply.ttl
                    )
                }
            }
            continuation.finish()
        }
        return try await stream.reduce(into: []) { $0.append($1) }
    }
}

#endif
