//===----------------------------------------------------------------------===//
//
// This source file is part of the SwiftAsyncDNSResolver open source project
//
// Copyright (c) 2020 Apple Inc. and the SwiftAsyncDNSResolver project authors
// Licensed under Apache License v2.0
//
// See LICENSE.txt for license information
// See CONTRIBUTORS.txt for the list of SwiftAsyncDNSResolver project authors
//
// SPDX-License-Identifier: Apache-2.0
//
//===----------------------------------------------------------------------===//

import CAsyncDNSResolver
import XCTest

@testable import AsyncDNSResolver

final class AresErrorTests: XCTestCase {
    func test_queryNonexistentName() async throws {
        let records: [SRVRecord] = try await withCheckedThrowingContinuation { continuation in
            let handler = Ares.QueryReplyHandler()
            if handler.initialize(continuation, parser: Ares.SRVQueryReplyParser.instance) {
                handler.handle(status: ARES_ENOTFOUND, dnsrec: nil)
            }
        }
        XCTAssertTrue(records.isEmpty)
    }

    func test_initFromCode() {
        let inputs: [ares_status_t: AsyncDNSResolver.Error.Code] = [
            ARES_EFORMERR: .badQuery,
            ARES_EBADQUERY: .badQuery,
            ARES_EBADNAME: .badQuery,
            ARES_EBADFAMILY: .badQuery,
            ARES_EBADFLAGS: .badQuery,
            ARES_EBADRESP: .badResponse,
            ARES_ECONNREFUSED: .connectionRefused,
            ARES_ETIMEOUT: .timeout,
        ]

        for (code, expected) in inputs {
            let error = AsyncDNSResolver.Error(cAresCode: Int32(code.rawValue), "some error")
            XCTAssertEqual(error.code, expected)
            XCTAssertEqual(
                error.message,
                "some error",
                "Expected description to be \"some error\", got \(error.message)"
            )
        }
    }
}
