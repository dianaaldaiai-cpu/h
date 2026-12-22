# Fakare

A small personal iOS web browser with its own look: a floating "liquid glass"
search pill at the bottom of the screen. Tap the search icon and the pill
expands into a row of quick actions (back, forward, new tab, tab switcher,
bookmarks, share). Built on `WKWebView` (WebKit), so it renders modern sites
the same way the system browser does.

**Features**
- Multiple tabs + a dedicated private-browsing mode (separate, non-persistent
  cookie/data store per private tab)
- Bookmarks and history (stored locally as JSON, nothing leaves the device)
- Automatic dark/light appearance (follows the system)
- Basic built-in ad/tracker request blocking (`WKContentRuleList`)
- File downloads with the standard iOS share sheet

This is a personal-use project: it ships unsigned and is meant to be sideloaded
onto your own device with a tool like Sideloadly or AltStore, not distributed
through the App Store.

## Get the .ipa (GitHub Actions)

1. Push this repo to GitHub (or fork/clone it there).
2. Open the **Actions** tab - `build` runs on every push, or press **Run workflow**.
3. Download `Fakare-unsigned.ipa` from the run's **Artifacts**, or from
   **Releases → Latest build**.
4. Sign and install it onto your device with **Sideloadly** or **AltStore**
   (both re-sign the app with your own free Apple ID, which is required for
   any app that isn't from the App Store).

## Local build

Needs Xcode + [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
brew install xcodegen
xcodegen generate
open Fakare.xcodeproj
```

Build and run on your own device/simulator from Xcode as usual (pick your own
developer team under Signing & Capabilities first).

## Project layout

- `Fakare/Models/Tab.swift` - one `BrowserTab` per tab, each owning its own
  `WKWebView` and navigation state.
- `Fakare/Models/BrowserStore.swift` - the list of open tabs and the active one.
- `Fakare/Models/Bookmark.swift` - bookmarks/history, saved as local JSON.
- `Fakare/ContentBlocking/ContentBlockerStore.swift` - the built-in ad/tracker
  block list, compiled once at launch.
- `Fakare/Views/GlassSearchBar.swift` - the floating glass pill and its
  expanding action row.
- `Fakare/Views/BrowserRootView.swift` - puts the web view and the bar together.
- `project.yml` - the XcodeGen spec; CI generates `Fakare.xcodeproj` from it.
