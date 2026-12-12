#!/usr/bin/env python3
"""Hold the settings to the design's table (design/DESIGN.md, 16.1).

The table names each setting, its values in order and its default. Four files repeat that, and this
checks each of them against it: Premium's property table, its phone screen, and the rows of the watch's
menu (source/SettingRows.mc), with the names and values the phone and the watch show being the same
strings. Lite must declare no setting. Pure Python, no SDK.
"""
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
fail = []


def ok(cond, msg):
    if not cond:
        fail.append(msg)
        print(f'  FAIL  {msg}')


def table():
    """(key, how many values, the default's index) for each row of 16.1's table."""
    text = (REPO / 'design/DESIGN.md').read_text(encoding='utf-8')
    part = text[text.index('### 16.1 Properties'):text.index('### 16.2')]
    rows = []
    for line in part.splitlines():
        cells = [c.strip() for c in line.strip().strip('|').split('|')]
        if not line.startswith('|') or len(cells) < 3 or cells[0] == 'Key' or set(cells[0]) <= set('-: '):
            continue
        # A unit follows the last value alone ("2, 4, 8 s"), or each ("1 s, 2 s"), or the default.
        plain = [re.sub(r'\s+(R|s)$', '', v.strip()) for v in cells[1].split(',')]
        default = re.sub(r'\s+(R|s)$', '', cells[2])
        if default not in plain:
            sys.exit(f'16.1: the default of {cells[0]}, "{cells[2]}", is not one of its values')
        rows.append((cells[0], len(plain), plain.index(default)))
    return rows


def main():
    print('SETTINGS')
    rows = table()
    keys = [r[0] for r in rows]
    ok(len(rows) == 42, f'16.1 must have 42 settings, not {len(rows)}')

    props = (REPO / 'premium/resources-base/properties/properties.xml').read_text()
    got = re.findall(r'<property id="(\w+)" type="number">(\d+)</property>', props)
    ok([(k, int(d)) for k, d in got] == [(k, d) for k, _, d in rows],
       'premium properties.xml must have the keys and defaults of 16.1, in its order')

    lite = (REPO / 'resources/properties/properties.xml').read_text()
    ok(re.findall(r'<property id="(\w+)"', lite) == ['settingsSchema'], 'Lite must declare settingsSchema alone')
    ok(not list(REPO.glob('resources*/settings')), 'Lite must have no phone settings')

    screen = (REPO / 'premium/resources-base/settings/settings.xml').read_text()
    phone = [(key, title, [v for _, v in entries], [int(n) for n, _ in entries])
             for key, title, body in re.findall(
                 r'<setting propertyKey="@Properties\.(\w+)" title="@Strings\.(\w+)">(.*?)</setting>', screen, re.S)
             for entries in [re.findall(r'<listEntry value="(\d+)">@Strings\.(\w+)</listEntry>', body)]]
    ok([p[0] for p in phone] == keys, 'settings.xml must list the settings of 16.1, in its order')
    for key, _, _, numbers in phone:
        ok(numbers == list(range(len(numbers))), f'settings.xml: {key} must number its values from 0')

    menu = (REPO / 'source/SettingRows.mc').read_text()
    ok(re.findall(r'"(\w+)"', menu[menu.index('KEYS ='):menu.index('as Array<String>')]) == keys,
       'SettingRows.KEYS must be the keys of 16.1, in its order')
    defaults = re.search(r'DEFAULTS = \[([^]]*)\]', menu).group(1)
    ok([int(d) for d in defaults.split(',')] == [d for _, _, d in rows], "SettingRows.DEFAULTS must be 16.1's")
    for kind in ('Rez\\.Strings\\.\\w+;', '\\['):
        numbers = [int(n) for n in re.findall(r'case (\d+): return ' + kind, menu)]
        ok(numbers == list(range(len(rows))), 'SettingRows must number its cases 0 to ' + str(len(rows) - 1) + ' in order')
    names = re.findall(r'case \d+: return Rez\.Strings\.(\w+);', menu)
    values = [re.findall(r'Rez\.Strings\.(\w+)', v)
              for v in re.findall(r'case \d+: return \[([^]]*)\]', menu)]
    ok(names == [p[1] for p in phone], "the menu's names must be the phone's")
    ok(values == [p[2] for p in phone], "the menu's values must be the phone's")
    ok([len(v) for v in values] == [n for _, n, _ in rows], 'each setting must have as many values as in 16.1')

    print(f'  {len(rows)} settings: ' + ('ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'))
    return 1 if fail else 0


if __name__ == '__main__':
    sys.exit(main())
