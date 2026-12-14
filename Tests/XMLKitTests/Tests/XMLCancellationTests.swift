//
// XMLCancellationTests.swift
//
// Copyright (c) 2016 - 2026 Nuno Dias
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import Foundation
import Testing
@testable import XMLKit

struct XMLCancellationTests {
  @Test
  func cancellationStopsParsingInsideACharacterCallback() async {
    await Task {
      let reader: CancellingReader = .init(data: Self.data)
      if case .success = reader.read() {
        Issue.record("Returned a document after cancellation")
      }
      #expect(reader.visited == 1)
      #expect(!reader.isComplete)
    }.value
  }

  @Test
  func cancelledTaskThrowsCancellationError() async {
    let decoding = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      _ = try XMLDecoder().decode(Values.self, from: Self.data)
    }
    await #expect(throws: CancellationError.self) {
      try await decoding.value
    }
  }

  @Test
  func cancellationStopsDecodingBeforeTheNextItem() async {
    let decoding = Task {
      _ = try XMLDecoder().decode(CancellingValues.self, from: Self.data)
    }
    await #expect(throws: CancellationError.self) {
      try await decoding.value
    }
  }

  @Test
  func ordinaryDecodingStillReturnsAllItemsAndReportsMalformedXML() throws {
    let decoder: XMLDecoder = .init()
    let values = try decoder.decode(Values.self, from: Self.data)
    #expect(values.item.count == 1000)
    #expect(throws: XMLError.self) {
      try decoder.decode(Values.self, from: Data("<root><item>x</root>".utf8))
    }
  }

  // MARK: Private

  private static let data: Data = {
    let items = String(repeating: "<item>x</item>", count: 1000)
    return Data("<root>\(items)</root>".utf8)
  }()

  private final class CancellingReader: XMLReader {
    var visited: Int = 0

    override func map(_ string: String) {
      visited += 1
      withUnsafeCurrentTask { $0?.cancel() }
      super.map(string)
    }
  }

  private struct Values: Decodable {
    let item: [String]
  }

  private struct CancellingValues: Decodable {
    let item: [Item]

    struct Item: Decodable {
      init(from _: any Decoder) throws {
        if Task.isCancelled {
          Issue.record("Decoded another item after cancellation")
          throw CancellationError()
        }
        withUnsafeCurrentTask { $0?.cancel() }
      }
    }
  }
}
