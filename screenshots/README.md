# Ticker Scope across desktops

The macOS reference shows the packaged Apple Silicon app. The Windows and Linux images came from [GitHub-hosted VMs](https://github.com/SatyaSujitPasupuleti/Ticker-Scope/actions/runs/53174066233) running the release executables. The Windows client was resized to 936 × 612 to fit the VM. Linux ran at 1040 × 680 under Xvfb. Window borders, font rendering and capture times differ.

| Platform | AMD one-day line chart | Candlesticks |
| --- | --- | --- |
| macOS | ![macOS with shaded extended sessions](line.png) | ![macOS monthly candles](candles.png) |
| Windows Server 2025 | ![Windows with shaded extended sessions](Windows-line.png) | ![Windows intraday candles](Windows-candles.png) |
| Ubuntu 24.04 | ![Linux with shaded extended sessions](Linux-line.png) | ![Linux intraday candles](Linux-candles.png) |

Both VMs requested seven symbols on a forced 30-second schedule. The candlestick test clicked the chart toggle after the first batch. The earlier macOS candlestick reference uses a month of daily bars. The VM views show intraday candles at the end of the session. Compare the layout and controls across platforms. Prices and chart ranges can differ.
