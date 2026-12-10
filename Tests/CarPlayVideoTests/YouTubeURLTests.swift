import XCTest
@testable import CarPlayVideo

final class YouTubeURLTests: XCTestCase {
    func testWatchURL() {
        XCTAssertEqual(YouTubeURL.videoID(from: "https://www.youtube.com/watch?v=dQw4w9WgXcQ"), "dQw4w9WgXcQ")
    }

    func testShortURL() {
        XCTAssertEqual(YouTubeURL.videoID(from: "https://youtu.be/dQw4w9WgXcQ"), "dQw4w9WgXcQ")
    }

    func testShortsURL() {
        XCTAssertEqual(YouTubeURL.videoID(from: "https://www.youtube.com/shorts/dQw4w9WgXcQ"), "dQw4w9WgXcQ")
    }

    func testEmbedURL() {
        XCTAssertEqual(YouTubeURL.videoID(from: "https://www.youtube.com/embed/dQw4w9WgXcQ?autoplay=1"), "dQw4w9WgXcQ")
    }

    func testBareID() {
        XCTAssertEqual(YouTubeURL.videoID(from: "dQw4w9WgXcQ"), "dQw4w9WgXcQ")
    }

    func testGarbageReturnsNil() {
        XCTAssertNil(YouTubeURL.videoID(from: "https://example.com/oops"))
    }

    func testTooShortReturnsNil() {
        XCTAssertNil(YouTubeURL.videoID(from: "https://youtu.be/abc"))
    }
}
