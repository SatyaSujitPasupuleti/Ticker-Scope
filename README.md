# Ticker Scope

A lightweight desktop stock watchlist written in [Blood](https://github.com/anomalyco/blood). Follow a handful of symbols, check the market session and inspect a candle without opening a browser or signing up for an API key.

[Download the latest release](https://github.com/SatyaSujitPasupuleti/Ticker-Scope/releases/latest) for macOS Apple Silicon, Windows x64 or Linux x64.

![Ticker Scope on macOS showing AMD’s one-day line chart with premarket in amber and after-hours in blue](screenshots/line.png)

## Why use it?

- **Keep a watchlist open all day.** The app averaged about 23 MiB of memory in our seven-symbol macOS tests. The network worker wakes the window when quotes arrive.
- **See when a move happened.** Shaded premarket and after-hours regions show price movements alongside regular trading. A status light and update time help you spot stale quotes.
- **Inspect the chart with your mouse.** Pick one of 11 ranges from 1D to MAX, switch between line and candlestick views, then scroll through points, drag to pan or zoom in for OHLC details.
- **Keep your list local.** The app saves your watchlist on your device. It sends requested symbols to Yahoo Finance for public chart data. No account or API key is required.

The app targets 30-second updates during regular US trading and 60 seconds during extended hours. Yahoo may return delayed or cached prices. This experimental viewer is unsuitable for trade execution. Blood's HTTP library describes its TLS implementation as pre-alpha and unaudited. Use public data only.

### Candlestick view

Switch to **Candles** and select **1M** to compare daily price ranges. Hover over a candle to inspect its open, high, low and close.

![Ticker Scope on macOS showing one month of AMD daily candlesticks alongside the watchlist and range gauges](screenshots/candles.png)

## Build and run

Install Blood **0.0.25** and your platform's development tools. The first build needs network access to fetch locked dependencies.

```sh
git clone https://github.com/SatyaSujitPasupuleti/Ticker-Scope.git
cd Ticker-Scope
```

| Platform | Requirements | Build from the repo root | Open |
|---|---|---|---|
| macOS on Apple Silicon | Full Xcode | `sh build.sh` | `dist/blood/Ticker Blood.app` |
| Linux | X11 or XWayland, X11 and Cairo development libraries | `sh build.sh` | `dist/blood/TickerBlood` |
| Windows | Visual Studio Developer PowerShell, MSVC tools and Windows SDK | `./build.ps1` | `dist/blood/TickerBlood.exe` |

The macOS build runs on Apple Silicon. The Windows x64 and Linux x64 builds were tested in Windows Server 2025 and Ubuntu 24.04 virtual machines. Linux ARM64 has compiler checks only. [Compare the desktop screenshots](screenshots/README.md).

Type a symbol and press Return to add it. Select a watchlist row to chart it. Hover over a point to see its values. See the [developer guide](blood/README.md) for controls, platform details, storage and tests.

## Performance on macOS

On an Apple M1 Pro, the Blood app recorded **50 interrupt wakeups** over the 30-second refresh trial, compared with 166 for Go and 92 for the original native AppKit app. These are project implementations of the same viewer. The native reference is not Apple Stocks.

| Refresh | Implementation | Mean CPU | Mean footprint | Interrupt wakeups | Disk writes | Quotes received |
|---|---|---:|---:|---:|---:|---:|
| 30 s | **Blood** | **0.0631%** | **23.00 MiB** | **50** | 0 KiB | 28/28 |
| 30 s | Go | 0.0716% | 56.49 MiB | 166 | 0 KiB | 28/28 |
| 30 s | Native AppKit | 0.1097% | 71.73 MiB | 92 | 0 KiB | 28/28 |
| 60 s controlled | **Blood** | **0.0315%** | **22.70 MiB** | **77** | 0 KiB | 21/21 |
| 60 s controlled | Go | 0.0329% | 55.56 MiB | 183 | 0 KiB | 21/21 |
| 60 s controlled | Native AppKit | 0.0709% | 74.41 MiB | 120 | 0 KiB | 21/21 |

**How to read the results.** We forced scheduled requests outside market hours with seven Yahoo symbols and the AMD one-day chart. A received quote counts a successful response, even if the price was unchanged. The 30 s trial lasted 135.9 seconds and the 60 s control lasted 226.7 seconds. Compare wakeup totals within each trial. All processes in the control received `-NSAppSleepDisabled YES`. The shipping app does not set that flag.

**Tradeoffs and uncertainty.** In two ordinary 60 s runs, Blood averaged 0.0577% and 0.0335% CPU. Some reference logs were incomplete or showed failed requests. These short tests do not establish a consistent CPU improvement over the previous Blood build. Reusing connections reduced new connections from seven to two per incremental batch, but added roughly 100–200 ms to publication in the 30 s test.

[All trial results](benchmarks.csv) include the earlier Blood build (`original`). Trial keys are `regular` for 30 s, `first60` and `reversed` for ordinary 60 s launch orders, and `.` for the 60 s control. Reference binaries are excluded from this repository.

## Development

The application code, including the desktop hosts, is written in Blood. It calls AppKit, X11/Cairo or Win32/GDI+ through FFI. Run `sh blood/test-core.sh` for the portable core tests and `sh blood/test-wake.sh` on macOS for the event-loop test.
