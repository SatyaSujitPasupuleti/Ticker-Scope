#!/bin/sh
# Desktop integration test. Open a real window without connecting to Yahoo.
set -eu
cd "$(dirname "$0")/.."
. ./blood/env.sh
. ./stage.sh
case "$(uname -s)" in
    Darwin)
        base=$(mktemp -d)
        mkdir "$base/src"
        cp ./*.blood package.lock "$base/src/"
        export BLOOD_DB="$base/db"
        cd "$base/src"
        ;;
    Linux) stage_host linux ;;
    *) stage_host windows ;;
esac
cat >main.blood <<'BLOOD'
namespace scope

pub fn main() {
    provide {std.sys.Host,std.tasks.PoolTasks,Host} {
        let d=open_desktop()
        defer shutdown(d)
        let target=wake_target(d)
        let state=State{}
        // Flush startup events before checking that a signal survives a
        // worker finishing before the event wait, then test a sleeping UI.
        for i in 0..32 {let _=poll(d,2,mut state,clock_s())}
        for delay in [0i64,75,100,125] {
            let replies:std.sync.Channel<u64> = std.sync.Channel.unbounded()
            defer std.sync.Channel.release(move replies)
            scope {
                let task=fork {
                    provide {Wake} {
                        std.sys.Clock.sleep(std.time.millis(delay))
                        let _=replies.try_send(ms())
                        notify_ui(target)
                    }
                }
                if delay==0 {std.sys.Clock.sleep(std.time.millis(50))}
                let start=ms()
                loop {
                    if !poll(d,2000,mut state,clock_s()) {std.sys.Process.exit(1)}
                    if ms()-start>=1500 {std.sys.Process.exit(2)}
                    if replies.try_recv().ok() is .Some(ready) {
                        let _=std.sys.Stdio.write_out("delay $delay ms, delivery ${sub(ms(),ready)} ms\n") ?? ()
                        break
                    }
                }
                let _=task.join()
            }
        }
    }
}
BLOOD
blood build --frozen -o wake-test
./wake-test
