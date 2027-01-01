# Ticker Scope in Blood

This directory is a standalone Blood 0.0.25 application. It does not link
the Go desktop, Objective-C Ticker host, or C market core. Those are retained
outside this package for comparison. No project-authored C, Objective-C,
Swift, Go, JavaScript or Python runs in the new app. Shell scripts package
the binary. The evaluation harness is a separate developer tool.

## Build

Install Blood 0.0.25, use a recent platform SDK, and run the platform
script from this checkout. A network connection is needed for the first
fetch of the locked Blood packages and live quotes.

- On macOS run `sh blood/build.sh` with full Xcode. The Apple command-line
  tools on the test machine lacked the required Clang C23 support.
  Open `dist/blood/Ticker Blood.app`. This is an ad-hoc signed local build.
- On Linux run `sh blood/build.sh` with a 64-bit X11 or XWayland
  session, the X11 and Cairo development libraries and a Blood-compatible
  compiler. On Debian-family systems the libraries are libx11-dev and
  libcairo2-dev. The executable is `dist/blood/TickerBlood`.
- In Windows developer PowerShell with Blood, MSVC (including editbin) and the Windows SDK on PATH,
  run `./blood/build.ps1`. The build links User32, GDI32 and GDI+ and
  writes `dist/blood/TickerBlood.exe`.
- On macOS the package also builds directly from this directory using
  `blood pkg fetch`, `blood test --frozen` and
  `blood build --frozen -o TickerBlood`.

The macOS build was tested on Apple Silicon. Windows x64 and Linux x64
have runtime checks in the desktop validation workflow. Linux ARM64 has
compiler checks only. Run `sh blood/check-targets.sh`
to emit target IR for each port. This cannot verify linking, the window
manager, fonts, input, native ABI compatibility or HTTPS on those systems.

## Controls and storage

Click the input box and type a symbol. Press Return or click +. Select a row
to change charts. Remove deletes the selected symbol. Watchlists are separate
from the reference apps. The file is .ticker-blood.json under the first
available LOCALAPPDATA, XDG_CONFIG_HOME or HOME directory. Changes are saved
atomically. Market data stays in memory.

The eleven range buttons span 1D through MAX. Switch between line and candle
views. Hover for price or OHLC details. The wheel steps through points, or pans
when zoomed. Drag to pan and use − and + for zoom. Return to the latest point
to see an active extended session alongside a historical range.

US equity hours use the Yahoo exchange periods with a New York calendar
fallback, including 2026–29 holiday and early-close exceptions. The status
clock and intraday axis use Eastern time. Auto refresh targets 30 seconds
in regular hours and 60 seconds in extended trading. The watchlist uses the
shortest active interval. Manual refresh and session changes can start extra
requests. A provider can return cached data. This is a delayed quote viewer.

## Capability audit

The application uses the release pinned in package.lock. The compiler's
local guides, the locked package sources and live tests informed the design.

| Requirement | Implementation |
|---|---|
| UI | panel.blood and chart.blood compose the frame. Each platform's Blood host draws it and translates input into shared events. |
| Networking | http.DnsLookup and http.Client.Reactor use certificate-verified HTTPS with fresh connections per batch. Connection reuse is limited to the current batch. One worker issues batches with up to eight requests in flight. Only the UI thread owns window handles. |
| Data | std.json.Cursor decodes Yahoo's OHLC arrays and skips missing closes. market.blood owns prices, market state and extended-hours aggregation. |
| Scheduling | Clock deadlines, scoped tasks and channels. The worker sends each batch to a channel and wakes the desktop event loop. A 30-second wait limit during an outstanding fetch is a safety fallback for a missed signal. |
| Files | std.sys.Fs and std.json. No platform-specific application paths are hardcoded. |
| Portability | macOS calls AppKit with Blood Objective-C selectors. Linux calls Xlib and Cairo. Windows calls Win32 and GDI+. |

The [Blood HTTP package](https://github.com/anomalyco/blood/blob/427981f4d5a53da52eaa1f70b75170bd23c2de46/pkg/http/README.md)
labels its cryptography and TLS pre-alpha and unaudited. Use the app for
experiments with public quotes. Do not add credentials or sensitive feeds.
The TICKER_EVAL variable is reserved for the benchmark. Values 30 and 60
select a fixed schedule and the same seven default symbols, bypass saved
watchlists and print request and publication timestamps to stdout.

## UI boundary

The official Blood UI package and its native host sources are absent from
the package graph. The only direct package dependency is HTTP. FFI grants
in the application manifest permit calls to the platform libraries.

The default `host.blood` is the macOS implementation. The Linux and
Windows build scripts copy the shared sources to a temporary directory,
replace host.blood with the corresponding Blood source from `hosts/*.src`
and select its link declaration from `hosts/*.ffi`. The runtime uses no
helper process, generated C shim or browser.

Run `sh blood/test-core.sh` for an independent test with the entire host
and the FFI grant removed. These tests cover all eleven ranges and both
drawing modes, the market feed, trading calendar and interaction logic.
They check drawing commands, not final pixels.

## macOS redraws

The AppKit host keeps the last display list and reuses the image owned
by the view. On new data it checks tile styles, segment geometry and
caption content, then redraws all layers intersecting the changed areas.
Both old and new extents are included to erase deleted or moved items.
A change in view size or backing scale at presentation creates a fresh
image. Windows and Linux continue to draw full frames.

## Quote notifications

The application has one in-flight batch. The worker publishes a complete
batch before notifying the window thread. Ordinary input and refresh
deadlines use the same event wait. A signal sent during rendering remains
pending, and a late signal after the reply was already consumed is harmless.
Only the main thread applies prices or draws. The worker joins before
the notification resources are released.

- macOS posts a prebuilt application-defined NSEvent to the AppKit queue.
- Windows waits on an auto-reset event alongside the message queue.
- Linux waits on eventfd and the X11 connection descriptor together.

Run `sh blood/test-wake.sh` in a desktop session to exercise both an early
completion and completions sent while the UI waits. The test uses synthetic
messages and a real window. No quote service is contacted. In evaluation
mode the worker's ready time and the UI's receipt time use milliseconds.

## Incremental quote updates

The first request loads the full day. Eligible US equity and ETF updates
request minute bars starting at a known point about ten minutes before
the newest cached bar. Yahoo can revise an in-progress candle. Replace
the entire overlap and append new bars, retaining the earlier chart and
its previous close. The worker receives timestamps and session boundaries,
so it does not copy the entire watchlist history to the network thread.

A tail must start at the requested timestamp, be strictly ordered, cover
the previous last bar and match all four exchange boundaries. An unsuitable
response triggers a full-day request for that symbol. A transport or rate
limit failure retains the last quote with the stale indicator. Reload in
full after a session transition, after a five-minute interruption, every
15 minutes, on manual refresh or after a selection change. The selected
longer-range chart continues to load on its existing schedule.

The resolver caches addresses for two minutes. Blood can temporarily
use the last DNS answer if the resolver fails. This does not cache quote
responses or skip hostname verification. Only one-day requests with a valid
overlap for every symbol use reduced concurrency. Seven small updates use
two connections when the server supports keep-alive. Large lists can use
up to eight. The worker closes idle connections after it signals the UI.
Sockets never need to survive a 30 or 60 second wait.

The Reactor negotiates compressed responses with a 12 MiB decoded limit
per request. TLS verification, the eight-request concurrency limit and
the direct notification mechanism are unchanged. The macOS worker uses
an NSActivityBackground token only during each batch and releases it
before returning to the job queue. This does not disable system sleep.
In paired tests, set TICKER_EVAL_OFFSET=1 to shift one macOS window by
300 points so the two Blood windows do not fully overlap.
