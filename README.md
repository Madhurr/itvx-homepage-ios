# itvx-homepage-ios

Tech test submission. UIKit, MVVM, no third-party deps. iOS 17+.

## Run

Project file isn't checked in — generate it first:

    brew install xcodegen
    xcodegen generate
    open CandyspaceTechTest.xcodeproj

Build the `CandyspaceTechTest` scheme on any iOS 17+ simulator. Tests:

    xcodebuild -project CandyspaceTechTest.xcodeproj \
               -scheme CandyspaceTechTest \
               -destination 'platform=iOS Simulator,name=iPhone 17' test

## Notes on the data

A few things in the live payload that needed a call:

- Top-level response is wrapped in `{ "record": { ... } }` — jsonbin quirk.
- Spec lists 5 item types but the response also includes `newscategorypagespot`. I drop unknown types per-item rather than throw away the whole rail.
- Two rails come back with `imageAspectRatio: null`. I default those to `2x3` — matches the screenshot in the brief.
- Empty `imageUrl` strings become `nil`, so cells show the placeholder colour instead of firing a bogus request.
- Rail titles use `collection.title` ("Our Top Picks"), not `section.name` ("Editorial Rail Slot #1 (ITVX) OUR TOP PICKS"). Pretty obvious which one is user-facing.

## Architecture

```
App/             scene setup
Models/          codable types
Networking/      APIClient protocol + URLSession impl
ImageLoading/    NSCache loader + UIImageView wrapper
Features/Home/   view model + view controller + cells
```

Compositional layout for the rails, diffable data source for the snapshot diffs between skeleton and content. View model exposes a `State` enum and a closure; the VC re-renders from whatever state it gets.

Image loader caches in `NSCache` and dedupes concurrent requests for the same URL through a small actor — two cells asking for the same poster wait on one network task instead of two. Cells cancel their in-flight load on reuse so fast scrolling doesn't waste bandwidth.

## Tests

13 tests, three files:

- decoding the real API response (snapshotted into `Fixtures/`) plus edge cases
- API client against a `URLProtocol` stub (2xx, non-2xx, bad JSON, no network)
- view model state transitions

## Stuff I didn't build

No detail screen, no navigation — brief doesn't ask for it. No SDWebImage / Alamofire — platform handles all of this. No persistence beyond in-memory image cache.
