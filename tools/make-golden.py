#!/usr/bin/env python3
"""Write the golden values: what the browser simulator does in scripted games (design/DESIGN.md, 18.2).

    python3 tools/make-golden.py            (make golden: rewrite both Golden files)
    python3 tools/make-golden.py --check    (make check-golden: exit 1 if they are not current)

The watch is tested against the simulator's output, never against its own. This copies
design/simulator/rockits.html, appends a probe inside the page's script (its functions live in
a closure), runs headless Chrome on it, and reads the results back from a data- attribute, as Climber
Time's tool does. Both sides get the same random numbers: the watch's Rng, rewritten here in
JavaScript, in place of Math.random. What only shows (the bursts of particles) is left out of that
sequence, on the watch too, and a rock's outline costs one number, its seed.

Lite's scenarios go to source/tests, Premium's to premium/source/tests with the code they test. Needs Chrome: CHROME names it if it is nowhere usual.
"""
import html
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
PAGE = REPO / 'design/simulator/rockits.html'
CHROMES = ['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', 'google-chrome', 'chromium', 'chrome']

# The actions of a script, as (frame, action, a, b): before that frame, ...
TURN, KICK, FIRE, HOLD, TILT, RESTART = range(6)   # HOLD's a: 1 left + 2 right + 4 fire, held as on DOWN or BACK (6.3)

LITE_PLAY = [(5, TURN, 3, 0), (14, FIRE, 0, 0), (20, HOLD, 4, 0), (40, HOLD, 6, 0), (90, HOLD, 5, 0),
             (130, KICK, 0, 0), (134, KICK, 0, 0), (150, HOLD, 6, 0), (190, HOLD, 4, 0), (210, KICK, 0, 0),
             (230, HOLD, 5, 0)]
DRIFT = [(5, TURN, 5, 0), (8, KICK, 0, 0), (12, KICK, 0, 0), (60, TURN, 9, 0), (61, KICK, 0, 0),
         (100, HOLD, 6, 0)]

# name, seed, frames, the simulator's settings over Lite's, the same for the watch's Config, the script
SCENARIOS = {
    'source/tests/Golden.mc': ('Golden', [
        ('Shooting', 11, 300, {}, '', LITE_PLAY),
        ('Drifting and dying', 23, 400, {}, '', DRIFT),
    ]),
    'premium/source/tests/PremiumGolden.mc': ('PremiumGolden', [
        ('A shield by mass, rocks bouncing, light drag', 5, 350,
         {'shield': '2', 'recharge': '2', 'astHits': 'bounce', 'drag': 'light'},
         'cfg.shield = 2; cfg.recharge = 2; cfg.rockHits = Config.BOUNCE; cfg.tau = 4.0;', DRIFT),
        ('A permanent rigid shield, rocks splitting, no drag', 8, 500,
         {'shield': 'perm', 'bounce': 'rigid', 'astHits': 'split', 'drag': 'none'},
         'cfg.shield = Config.PERMANENT; cfg.bounceByMass = false; cfg.rockHits = Config.SPLIT; cfg.tau = 0.0;', DRIFT),
        ('Every assist, 64 headings', 31, 400,
         {'autoMode': 'on', 'autoShoot': 'on', 'autoRotate': 'on', 'autoThrust': 'on', 'headings': '64', 'shield': '1'},
         'cfg.autoShoot = true; cfg.autoRotate = true; cfg.autoThrust = true; cfg.headings = 64; cfg.shield = 1;',
         [(200, HOLD, 2, 0), (220, HOLD, 0, 0)]),
        ('Tilt, own bullets, range 2 R, 16 headings', 17, 300,
         {'steer': 'tilt', 'selfShoot': 'on', 'range': '2', 'headings': '16', 'shield': '2'},
         'cfg.tilt = true; cfg.selfShoot = true; cfg.range = 2.0; cfg.headings = 16; cfg.shield = 2;',
         [(10, TILT, 15, 0), (30, TILT, 0, 18), (45, FIRE, 0, 0), (60, TILT, -25, 10), (90, HOLD, 4, 0),
          (140, TILT, 0, -20), (180, TILT, 8, 30)]),
        ('A wave restarted, then waves of one speed', 40, 600, {'difficulty': 'count', 'shield': 'perm'},
         'cfg.ramped = false; cfg.shield = Config.PERMANENT;',
         LITE_PLAY[:5] + [(120, RESTART, 0, 0), (160, HOLD, 6, 0)]),
        ('Auto-thrust without a shield', 12, 400, {'autoMode': 'on', 'autoThrust': 'on', 'autoShoot': 'on'},
         'cfg.autoThrust = true; cfg.autoShoot = true;', [(60, TURN, 11, 0), (200, TURN, 9, 0)]),
        ('Tilt with the nose up firing, no drag', 21, 300,
         {'steer': 'tilt', 'noseUp': 'fire', 'drag': 'none', 'shield': 'perm'},
         'cfg.tilt = true; cfg.noseFire = true; cfg.tau = 0.0; cfg.shield = Config.PERMANENT;',
         [(10, TILT, 0, 18), (40, TILT, 12, -20), (90, HOLD, 4, 0), (140, TILT, 0, -12), (200, TILT, -10, 0)]),
    ]),
}

# Uneven, as the timer is, and not round: sums of round ones land exactly on the game's thresholds
# (0.22 s between shots), where the simulator's doubles and the watch's floats round apart and the
# same shot leaves a frame later.
DTS = [0.0503, 0.0517, 0.0611, 0.0489, 0.0987, 0.0531, 0.0693]
EVERY = 25

PROBE = '''
;(() => {
  clearTimeout(loopHandle);
  let seed = 0;
  const draw = () => (seed = (Math.imul(seed, 1664525) + 1013904223) | 0);
  rnd = (a, b) => a + ((draw() >> 8) & 0xFFFFFF) / 16777216 * (b - a);
  burst = () => {};
  buzz = () => {};
  log = () => {};
  makeAsteroid = (size, x, y, vx, vy) => {
    draw();
    return { size, r: SIZES[size].r, x, y, vx, vy, rot: rnd(0, 6.283), spin: rnd(-1, 1), shape: [] };
  };
  const STATE = { title: 0, play: 1, dying: 2, over: 3 }, PHASE = { ready: 0, active: 1, recharging: 2 };
  const { scenarios, dts, every } = INPUT;
  const out = scenarios.map(sc => {
    Object.assign(S, LITE, sc.settings);
    seed = sc.seed;
    T.roll = T.pitch = 0; T.pad = { roll: 0, pitch: 0 };
    Object.assign(G, { t: 0, lastShot: -9, lastAutoShot: -9, lastAutoKick: -9, autoRotAcc: 0, holdT: 0, rotAcc: 0, lastTurn: 0 });
    newGame();
    const rows = [], rocks = [];
    for (let f = 0; f < sc.frames; f++) {
      for (const [at, act, a, b] of sc.script) {
        if (at !== f) continue;
        if (act === 0) G.h = ((G.h + a) % N() + N()) % N();
        if (act === 1 && G.state === 'play') applyKick();
        if (act === 2) tryFire(false);
        if (act === 3) { G.held.ROT_L = !!(a & 1); G.held.ROT_R = !!(a & 2); G.held.FIRE = !!(a & 4); G.holdsL = G.held.ROT_L; G.holdsR = G.held.ROT_R; }
        if (act === 4) T.pad = { roll: a, pitch: b };
        if (act === 5) restartWave();
      }
      update(dts[f % dts.length]);
      if ((f + 1) % every === 0) {
        rows.push([STATE[G.state], G.score, G.lives, G.wave, G.h, PHASE[G.shield.st], G.ast.length, G.bul.length,
          G.sx, G.sy, G.vx, G.vy, G.shield.st === 'ready' || S.shield === 'perm' ? 0 : G.shield.t]);
      }
      if ((f + 1) % (every * 4) === 0) rocks.push(G.ast.map(a => [a.size, a.x, a.y, a.vx, a.vy]));
    }
    return { rows, rocks };
  });
  document.documentElement.setAttribute('data-golden', JSON.stringify(out));
})();
'''


def chrome():
    for c in [os.environ.get('CHROME')] + CHROMES:
        if c and (shutil.which(c) or Path(c).exists()):
            return c
    sys.exit('Chrome not found: name it with CHROME=/path/to/chrome')


def play(scenarios):
    """What the simulator does in each scenario."""
    page = PAGE.read_text(encoding='utf-8')
    end = page.rindex('})();')
    given = {'scenarios': [{'seed': s[1], 'frames': s[2], 'settings': s[3], 'script': s[5]} for s in scenarios],
             'dts': DTS, 'every': EVERY}
    page = page[:end] + PROBE.replace('INPUT', json.dumps(given)) + page[end:]
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / 'page.html'
        f.write_text(page, encoding='utf-8')
        dom = subprocess.run([chrome(), '--headless=new', '--disable-gpu', '--no-first-run', '--mute-audio',
                              f'--user-data-dir={d}/profile', '--virtual-time-budget=2000', '--dump-dom', f.as_uri()],
                             capture_output=True, text=True, timeout=120).stdout
    m = re.search(r'data-golden="([^"]*)"', dom)
    if not m:
        sys.exit('the simulator gave no golden values: its script may have changed under the probe')
    return json.loads(html.unescape(m.group(1)))


def number(x):
    return str(x) if isinstance(x, int) else f'{x:.6f}'


def module(name, scenarios):
    """The Monkey C for one file."""
    results = play(scenarios)
    out = ['import Toybox.Lang;', '', '',
           '// Generated by tools/make-golden.py from design/simulator (make golden). Do not edit.', '(:test)',
           f'module {name} {{', '', f'    const COUNT = {len(scenarios)};', '']

    def switch(head, bodies):
        out.append(f'    function {head} {{')
        out.append('        switch (n) {')
        for i, body in enumerate(bodies):
            out.append(f'            // {scenarios[i][0]}')
            label = f'case {i}' if i < len(bodies) - 1 else 'default'
            out.append(f'            {label}: {body}')
        out.extend(['        }', '    }', ''])

    def array(values, kind):
        lines = [', '.join(number(v) for v in row) for row in values]
        return 'return [\n                ' + ',\n                '.join(lines) + f'] as Array<{kind}>;'

    switch('seed(n as Number) as Number', [f'return {s[1]};' for s in scenarios])
    switch('frames(n as Number) as Number', [f'return {s[2]};' for s in scenarios])
    out.extend(['    function config(n as Number) as Config {', '        var cfg = new Config();', '        switch (n) {'])
    for i, s in enumerate(scenarios):
        if s[4]:
            out.extend([f'            // {s[0]}', f'            case {i}: {s[4]} break;'])
    if any(s[4] for s in scenarios):
        out.extend(['            default: break;', '        }', '        return cfg;', '    }', ''])
    else:
        del out[-1]
        out.extend(['        return cfg;', '    }', ''])
    out.append('    // frame, action, a, b: GoldenPlay has the actions.')
    switch('script(n as Number) as Array<Number>', [array(s[5], 'Number') for s in scenarios])
    out.append(f'    // Every {EVERY} frames: state, score, lives, wave, heading, shield phase, rocks, bullets.')
    switch('counts(n as Number) as Array<Number>', [array([r[:8] for r in x['rows']], 'Number') for x in results])
    out.append('    // And at the same frames: the ship\'s x, y, vx, vy, and the shield\'s seconds left.')
    switch('ship(n as Number) as Array<Float>',
           [array([[float(v) for v in r[8:]] for r in x['rows']], 'Float') for x in results])
    out.append(f'    // Every {EVERY * 4} frames, each rock: size, x, y, vx, vy.')
    switch('rocks(n as Number) as Array<Float>',
           [array([[float(v) for v in a] for at in x['rocks'] for a in at], 'Float') for x in results])
    while out[-1] == '':
        out.pop()
    return '\n'.join(out) + '\n\n}\n'


def main(argv):
    check = '--check' in argv[1:]
    stale = False
    for path, (name, scenarios) in SCENARIOS.items():
        f = REPO / path
        want = module(name, scenarios)
        if f.exists() and f.read_text() == want:
            print(f'{path}: current.')
        elif check:
            print(f'{path}: not what the simulator gives. Regenerate it with: make golden', file=sys.stderr)
            stale = True
        else:
            f.write_text(want)
            print(f'{path}: written.')
    return 1 if stale else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
