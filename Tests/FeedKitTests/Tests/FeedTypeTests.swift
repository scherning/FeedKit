//
// FeedTypeTests.swift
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

@testable import FeedKit
import Foundation
import Testing

struct FeedTypeTests: FeedKitTestable {
  @Test
  func atomFeedType() throws {
    // Given
    let data = data(resource: "Atom", withExtension: "xml")
    let expected: FeedType = .atom

    // When
    let actual = try FeedType(data: data)

    // Then
    #expect(actual.isXML)
    #expect(expected == actual)
  }

  @Test
  func rssFeedType() throws {
    // Given
    let data = data(resource: "RSS", withExtension: "xml")
    let expected: FeedType = .rss

    // When
    let actual = try FeedType(data: data)

    // Then
    #expect(actual.isXML)
    #expect(expected == actual)
  }

  @Test
  func rdfFeedType() throws {
    // Given
    let data = data(resource: "RDF", withExtension: "xml")
    let expected: FeedType = .rdf

    // When
    let actual = try FeedType(data: data)

    // Then
    #expect(actual.isXML)
    #expect(expected == actual)
  }

  @Test
  func atomFeedTypeWithLongProlog() throws {
    // Given
    // A feed whose `xml-stylesheet` processing instruction pushes `<feed>`
    // beyond the first 128 bytes. See https://github.com/nmdias/FeedKit/issues/226.
    let data = data(resource: "AtomLongProlog", withExtension: "xml")
    let expected: FeedType = .atom

    // When
    let actual = try FeedType(data: data)

    // Then
    #expect(actual.isXML)
    #expect(expected == actual)
  }

  @Test
  func shortRSSDocument() throws {
    // Given
    let data: Data = .init(#"<rss version="2.0"><channel><title>t</title></channel></rss>"#.utf8)
    let expected: FeedType = .rss

    // When
    let actual = try FeedType(data: data)

    // Then
    #expect(expected == actual)
  }

  @Test
  func jsonFeedType() throws {
    // Given
    let data = data(resource: "feed", withExtension: "json")
    let expected: FeedType = .json

    // When
    let actual = try FeedType(data: data)

    // Then
    #expect(actual.isJSON)
    #expect(expected == actual)
  }

  @Test
  func detectionReachesTheRootAfterALongProlog() throws {
    let padding: String = .init(repeating: " ", count: 65536)
    let xml = """
    <?xml version="1.0"?>
    <?xml-stylesheet type="text/xsl" href="example.xsl"?>
    <!-- <rss> \(padding) -->
    <!DOCTYPE feed [<!ENTITY example "<rdf:RDF>">]>
    \(padding)<feed xmlns="http://www.w3.org/2005/Atom" />
    """
    let data: Data = .init([0xEF, 0xBB, 0xBF] + xml.utf8)
    #expect(try FeedType(data: data) == .atom)
  }

  @Test
  func exampleRSSInRDFDoesNotChangeTheFeedType() throws {
    let xml = """
    <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
      <channel><description><![CDATA[Example <rss version="2.0">]]></description></channel>
    </rdf:RDF>
    """
    let feed = try Feed(data: Data(xml.utf8))
    #expect(feed.rdf != nil)
  }

  @Test(arguments: [
    "<html><!-- <rss> --><feed /></html>",
    "<rssExample />",
    "<feedback />",
    "<atom:feed xmlns:atom='http://www.w3.org/2005/Atom' />",
    "<!-- <rss> -->"
  ])
  func unknownRootsRemainUnsupported(_ xml: String) {
    #expect(throws: FeedError.self) {
      try FeedType(data: Data(xml.utf8))
    }
  }

  @Test
  func recognizesUnprefixedRDF() throws {
    #expect(try FeedType(data: Data("<RDF />".utf8)) == .rdf)
  }

  @Test
  func acceptsUppercaseRSSRootWithStandardChannel() throws {
    let feed = try Feed(data: Data("<RSS><channel><title>News</title></channel></RSS>".utf8))
    #expect(feed.rss?.channel?.title == "News")
  }

  @Test
  func readsUTF16XML() throws {
    let xml = #"<?xml version="1.0" encoding="UTF-16"?><rss><channel><title>Grøn</title></channel></rss>"#
    let data = try #require(xml.data(using: .utf16))
    #expect(try Feed(data: data).rss?.channel?.title == "Grøn")
  }

  @Test
  func keepsJSONDetectionWithByteOrderMarkAndWhitespace() throws {
    let data: Data = .init("\u{FEFF} \n\t\r{}".utf8)
    #expect(try FeedType(data: data) == .json)
  }

  @Test
  func keepsJSONDetectionForWideEncodingsWithoutABOM() throws {
    let json = #" {"version":"https://jsonfeed.org/version/1","title":"News","items":[]}"#
    for encoding in [String.Encoding.utf16BigEndian, .utf16LittleEndian, .utf32BigEndian, .utf32LittleEndian] {
      let data = try #require(json.data(using: encoding))
      #expect(try Feed(data: data).json?.title == "News")
    }
  }
}
