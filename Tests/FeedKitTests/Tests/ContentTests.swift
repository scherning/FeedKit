//
// ContentTests.swift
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
import Testing

@Suite("Content")
struct ContentTests: FeedKitTestable {
  @Test
  func content() throws {
    // Given
    let data = data(resource: "Content", withExtension: "xml")
    let expected: RSSFeed = mock

    // When
    let actual = try RSSFeed(data: data)

    // Then
    #expect(expected == actual)
  }

  @Test
  func emptyElementDoesNotHideRSSContentNamespace() throws {
    let feed = try RSSFeed(string: """
    <rss version="2.0" xmlns:content="http://purl.org/rss/1.0/modules/content/">
      <channel>
        <item><content/><content:encoded>Notes</content:encoded></item>
        <item><content>Plain text</content></item>
      </channel>
    </rss>
    """)

    let items = try #require(feed.channel?.items)
    try #require(items.count == 2)
    #expect(items[0].content?.encoded == "Notes")
    #expect(items[1].content == nil)
  }

  @Test
  func atomContentRequiresAnElement() throws {
    let feed = try AtomFeed(string: """
    <feed xmlns="http://www.w3.org/2005/Atom" xmlns:content="http://purl.org/rss/1.0/modules/content/">
      <entry><content:encoded>RSS notes</content:encoded></entry>
      <entry><content type="text">Atom notes</content></entry>
    </feed>
    """)

    let entries = try #require(feed.entries)
    #expect(entries.map { $0.content?.text } == [nil, "Atom notes"])
  }
}
