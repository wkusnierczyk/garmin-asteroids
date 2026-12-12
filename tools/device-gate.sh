#!/bin/bash
# The device gate (playbook reference/devices.md, "The device gate"; #45), for the game: does the
# heaviest frame run on the weakest product listed, with margin?
#
#   tools/device-gate.sh SDK_BIN DEV_KEY [PRODUCT]      (make gate, in the tester container only)
#
# A watch stops an app whose single call runs more instructions than the product's watchdogCount
# (simulator.json): 240,000 on most products, 120,000 on the Forerunner 255 and 255S, which also give
# a device app the least memory. Nothing else shows a game over it: it compiles, exports and passes
# its unit tests, since the simulator does not enforce the limit on them. So this builds the
# development build, in a copy of the tree, with Premium's costliest settings on (splitting rock
# physics, self-hit, the three assists, 64 headings) and the worst-case scene (Probe.worstCase: 32
# rocks and four shots, held; the ship is invulnerable there, so its own collision with the rocks,
# 32 tests against rock physics' 32 x 32, is the one part of a frame left out) set on the first
# frame, sets the product's limit to BUDGET % of its own, starts it in the simulator and waits for FRAMES frames drawn with all 32 rocks. A watchdog stop, any
# other error, or no frames is a failure; so is memory in use above BUDGET % of what the product gives.
#
# PRODUCT defaults to the manifest's product with the least watchdogCount, then the least memory for a
# device app, then the lowest Connect IQ version, from the device definitions.
#
# It changes the product's simulator.json while it runs, and restores it, so it refuses to run outside
# a container (Docker's or Podman's): CI's gate job, or the tester image locally. It also refuses to
# start beside a simulator already running, whose app and limits it could not tell from its own.
# Needs Xvfb, python3 and the definitions.
set -u
SDK_BIN=${1:?SDK_BIN}; KEY=${2:?DEV_KEY}; PRODUCT=${3:-}
BUDGET=${BUDGET:-75}; FRAMES=${FRAMES:-100}; WAIT=${WAIT:-120}
[ -f /.dockerenv ] || [ -f /run/.containerenv ] || [ -n "${GITHUB_ACTIONS:-}" ] || {
  echo "make gate changes the device definitions while it runs: run it in the tester container."; exit 1; }
# The simulator listens on the first free port of 1234 to 1238, and monkeydo talks to 1234.
for port in 1234 1235 1236 1237 1238; do
  if (exec 3<>/dev/tcp/127.0.0.1/$port) 2>/dev/null; then
    echo "A simulator, or something else, already answers on port $port: stop it first."; exit 1
  fi
done
cd "$(dirname "$0")/.." || exit 1
REPO=$PWD
DEVICES=$(python3 -c 'import importlib.util as u; s = u.spec_from_file_location("c", "tools/ci-devices.py"); m = u.module_from_spec(s); s.loader.exec_module(m); print(m.devices_dir())') || exit 1
if [ -z "$PRODUCT" ]; then
  PRODUCT=$(python3 - "$DEVICES" <<'PY'
import importlib.util, json, os, sys
s = importlib.util.spec_from_file_location('c', 'tools/ci-devices.py'); ci = importlib.util.module_from_spec(s); s.loader.exec_module(ci)
root = sys.argv[1]
def key(p):
    sim = json.load(open(os.path.join(root, p, 'simulator.json')))
    mem = next(a['memoryLimit'] for a in ci.definition(root, p)['appTypes'] if a['type'] == 'watchApp')
    return (sim['watchdogCount'], mem, ci.version(root, p), p)
print(min(ci.products('manifest.xml'), key=key))
PY
  ) || exit 1
fi
SIM=$DEVICES/$PRODUCT/simulator.json
[ -f "$SIM" ] || { echo "No device definition for $PRODUCT."; exit 1; }
LIMIT=$(grep -oE '"watchdogCount": *[0-9]+' "$SIM" | grep -oE '[0-9]+$')
[ -n "$LIMIT" ] || { echo "No watchdogCount in $SIM."; exit 1; }
AT=$((LIMIT * BUDGET / 100))

WORK=$(mktemp -d); LOG=$WORK/run.log
cp "$SIM" "$WORK/simulator.json"
cleanup() {
  cp "$WORK/simulator.json" "$SIM"
  [ -n "${DO:-}" ] && kill "$DO" 2>/dev/null
  [ -n "${SIMPID:-}" ] && kill "$SIMPID" 2>/dev/null
  rm -rf "$WORK"
}
trap cleanup EXIT

git -c safe.directory="$REPO" ls-files -co --exclude-standard | while read -r f; do [ -e "$f" ] && echo "$f"; done |
  tar cf - -T - | tar xf - -C "$WORK" || exit 1
cd "$WORK" || exit 1
python3 - <<'PY' || exit 1
import re
def edit(path, pairs):
    t = open(path).read()
    for old, new in pairs:
        n = len(re.findall(old, t))
        if n != 1:
            raise SystemExit(f'{path}: {old!r} matched {n} times, not once: update tools/device-gate.sh')
        t = re.sub(old, new, t)
    open(path, 'w').write(t)
edit('premium/resources-base/properties/properties.xml',
     [(r'(<property id="%s" type="number">)\d+' % k, r'\g<1>%d' % v)
      for k, v in {'selfShoot': 1, 'autoMode': 1, 'autoShoot': 1, 'autoRotate': 1, 'autoThrust': 1, 'astHits': 2, 'headings': 2}.items()])
edit('source/GameView.mc', [
    (r'(    private var _last as Number = 0;)', r'\1\n    private var _gate as Boolean = false;'),
    (r'(\n        game\.update\()', r'\n        if (!_gate) { _gate = true; (_app.probe as Probe).worstCase(game); }\1'),
    (r'(\n        _render\.draw\(dc, _app\.game\);)',
     r'\1\n        var gate = System.getSystemStats();\n'
     r'        System.println("GATE " + _app.game.w.rocks + " " + gate.usedMemory + " " + gate.totalMemory);'),
])
PY
echo "The device gate on $PRODUCT: the worst-case frame within $BUDGET % of its watchdogCount, $AT of $LIMIT instructions."
make --no-print-directory build EDITION=dev DEVICE="$PRODUCT" SDK_BIN="$SDK_BIN" DEV_KEY="$KEY" \
  APP_COMMIT="${APP_COMMIT:-0000000-dirty}" OUTPUT="$WORK/gate.prg" >"$WORK/build.log" 2>&1 ||
  { cat "$WORK/build.log"; echo "The gate's build failed."; exit 1; }
sed -i -E "s/\"watchdogCount\": *[0-9]+/\"watchdogCount\": $AT/" "$SIM"

"$SDK_BIN/connectiq" >/dev/null 2>&1 & SIMPID=$!
for _ in $(seq 60); do (exec 3<>/dev/tcp/127.0.0.1/1234) 2>/dev/null && break; sleep 0.5; done
sleep 2
"$SDK_BIN/monkeydo" "$WORK/gate.prg" "$PRODUCT" >"$LOG" 2>&1 & DO=$!
result=silent
for _ in $(seq $((WAIT * 2))); do
  if grep -qE '^Error:|app crash' "$LOG"; then sleep 1; result=error; grep -qi watchdog "$LOG" && result=watchdog; break; fi
  [ "$(grep -c '^GATE 32 ' "$LOG")" -ge "$FRAMES" ] && { result=ok; break; }
  sleep 0.5
done
peak=$(grep '^GATE ' "$LOG" | sort -k3 -n | tail -1)
used=$(echo "$peak" | cut -s -d' ' -f3); total=$(echo "$peak" | cut -s -d' ' -f4)
echo "$(grep -c '^GATE 32 ' "$LOG") frames of the worst-case scene; memory in use at most ${used:-?} of ${total:-?} bytes."
case $result in
  ok) ;;
  watchdog) sed -n '/^Error/,$p' "$LOG" | head -14
    echo "FAIL: the worst-case frame needs more than $BUDGET % of $PRODUCT's watchdogCount."; exit 1 ;;
  error) sed -n '/^Error/,$p' "$LOG" | head -14; echo "FAIL: the game stopped with an error on $PRODUCT."; exit 1 ;;
  *) tail -20 "$LOG"; echo "FAIL: no $FRAMES frames of the worst-case scene in ${WAIT}s: look at it by hand."; exit 1 ;;
esac
[ -n "${used:-}" ] && [ $((used * 100)) -le $((total * BUDGET)) ] ||
  { echo "FAIL: memory in use above $BUDGET % of what $PRODUCT gives an app."; exit 1; }
echo "PASS: $PRODUCT runs the worst-case frame within $BUDGET % of its limits."
