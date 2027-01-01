set -eu
TICKER_EVAL=30 ./TickerBlood >run.log 2>&1 &
pid=$!
sleep 12
cat run.log
win=$(xdotool search --name 'Ticker Scope' | head -1)
test -n "$win"
import -window "$win" line.png
xdotool mousemove --window "$win" 900 595 click 1
sleep 2
import -window "$win" candles.png
kill "$pid"
