//
// iTunesTests.swift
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

@Suite("iTunes")
struct iTunesTests: FeedKitTestable {
  @Test
  func itunes() throws {
    // Given
    let data = data(resource: "iTunes", withExtension: "xml")
    let expected: RSSFeed = mock

    // When
    let actual = try RSSFeed(data: data)

    #expect(expected == actual)
  }

  @Test(arguments: ["invalid", "1.5", "999999999999999999999999999999"])
  func invalidSeasonAndOrderAreNil(_ text: String) throws {
    // Given
    let xml = """
    <rss version="2.0" xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd">
      <channel>
        <item>
          <itunes:season>\(text)</itunes:season>
          <itunes:order>\(text)</itunes:order>
          <itunes:episode>3</itunes:episode>
        </item>
        <item><itunes:season>2</itunes:season><itunes:order>4</itunes:order></item>
        <item><itunes:episode>5</itunes:episode></item>
      </channel>
    </rss>
    """

    // When
    let feed = try RSSFeed(string: xml)

    // Then
    let items = try #require(feed.channel?.items)
    try #require(items.count == 3)
    var first = try #require(items[0].iTunes)
    #expect(first.season == nil)
    #expect(first.hasInvalidSeason)
    #expect(first.order == nil)
    #expect(first.episode == "3")
    #expect(items[1].iTunes == ITunes(order: 4, season: 2))
    #expect(items[2].iTunes == ITunes(episode: "5"))

    first.season = 1
    #expect(!first.hasInvalidSeason)
  }

  @Test
  func numericSeasonAndOrderRoundTrip() throws {
    let expected = ITunes(order: 1, season: 2)
    let data = try JSONEncoder().encode(expected)
    let actual = try JSONDecoder().decode(ITunes.self, from: data)
    #expect(actual == expected)
  }
}
