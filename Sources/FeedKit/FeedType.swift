//
// FeedType.swift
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
#if canImport(FoundationXML)
  import FoundationXML
#endif

/// Types of feed: RSS, RDF, Atom, and JSON.
///
/// The `FeedType` enum helps detect the feed format based on raw data
/// and provides accessors to determine if the feed is XML-based or JSON-based.
///
/// **Note:** FeedKit handles the automatic determination of the feed type during
/// parsing, so you generally don't need to manually detect the feed type. However,
/// using `FeedType` can be helpful when you want to identify the feed type without
/// parsing and decoding the entire feed.
///
/// For XML, detection stops at the first start tag. Comments, processing
/// instructions and the document type cannot override the root element.
///
/// Example using `switch`:
/// ```swift
/// if let feed = try? FeedType(data: feedData) {
///   switch feed {
///   case .rss:
///     print("RSS feed detected")
///   case .rdf:
///     print("RDF feed detected")
///   case .atom:
///     print("Atom feed detected")
///   case .json:
///     print("JSON feed detected")
///   }
/// }
/// ```
///
/// Example using `if`:
/// ```swift
/// if let feed = try? FeedType(data: feedData) {
///   if feed.isXML {
///     print("XML-based feed detected")
///   } else if feed.isJSON {
///     print("JSON feed detected")
///   }
/// }
/// ```
public enum FeedType {
  /// Represents the RSS 2.0 feed format.
  case rss
  /// Represents the RDF Site Summary (RSS 1.0) feed format.
  case rdf
  /// Represents the Atom Syndication Format feed.
  case atom
  /// Represents a JSON-formatted feed, commonly used in web APIs.
  case json
}

public extension FeedType {
  /// Returns `true` if the feed type is XML-based (RSS, RDF, or Atom).
  var isXML: Bool {
    self == .rss || self == .rdf || self == .atom
  }

  /// Returns `true` if the feed type is JSON-based.
  var isJSON: Bool {
    self == .json
  }
}

// MARK: - FeedInitializable

extension FeedType: FeedInitializable {
  /// Detects a JSON object or the root element of an XML feed.
  /// Throws `FeedError.unknownFeedFormat` for an unrecognized root.
  public init(data: Data) throws {
    // JSON Feed starts with an object, optionally after a UTF-8 BOM and whitespace.
    let bytes = data.dropFirst(data.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : 0)
    // JSONDecoder also accepts BOM-less UTF-16 and UTF-32. Ignore the zero
    // bytes around their ASCII whitespace and opening brace.
    let first = bytes.first { ![0x00, 0x20, 0x09, 0x0A, 0x0D].contains($0) }
    if first == UInt8(ascii: "{") {
      self = .json
      return
    }

    let detector: FeedRootDetector = .init()
    let parser: XMLParser = .init(data: data)
    parser.delegate = detector
    // The delegate stops parsing at the root, so parse() can return false.
    parser.parse()
    guard let type = detector.type else {
      throw FeedError.unknownFeedFormat
    }
    self = type
  }
}

// MARK: - FeedRootDetector

private final class FeedRootDetector: NSObject, XMLParserDelegate {
  private(set) var type: FeedType?

  func parser(
    _ parser: XMLParser,
    didStartElement elementName: String,
    namespaceURI _: String?,
    qualifiedName _: String?,
    attributes _: [String: String]
  ) {
    // Match qualified names because the models expect specific prefixes.
    switch elementName {
    case "rss", "RSS":
      type = .rss
    case "rdf:RDF", "RDF":
      type = .rdf
    case "feed":
      type = .atom
    default:
      break
    }
    parser.abortParsing()
  }
}
