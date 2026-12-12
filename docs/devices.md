# Devices

The game draws lines on black, in shares of the screen's radius, so any round screen gets the same
picture. It needs five buttons: LIGHT, UP, DOWN, START and BACK.

## Supported now

Two products, the watches it is developed on. The rest wait for the hardware probes
(`design/DESIGN.md`, 3.3 and 18.3), which decide the display policy as well as the list.

| Product | Watch | Screen | Memory |
|:--|:--|:--|--:|
| `epix2pro47mm` | epix Pro (Gen 2) 47 mm | 416 × 416, AMOLED | 768 KB |
| `fenix7x` | fēnix 7X Solar | 280 × 280, 64-colour MIP | 768 KB |

`minApiLevel` is 5.2.0, the lowest Connect IQ version these two ship.

## What it could widen to

From the device definitions installed on 2026-12-11, the round products with five buttons:

| Screen | Any Connect IQ | Connect IQ 5 or newer | |
|:--|--:|--:|:--|
| AMOLED | 36 | 36 | |
| MIP, 64 colours | 55 | 19 | |
| MIP, 16 colours | 5 | 0 | they would need a palette of their own |

The 8 black-and-white Instincts, which are not round, would need a layout of their own as well.

The 18 round AMOLED watches with a touchscreen and two or three buttons are left out because the design has no touch
controls: on two buttons the ship could turn one way and fire, and nothing else.

## The MIP palette

A 64-colour MIP screen draws each colour channel at one of four levels and cannot dim a line, so it
has its own palette in `resources-mip/`. `make mip` writes which products get it into
`monkey.jungle`, from their device definitions.

## Launcher icons

Each product is mapped to the icon its device asks for.

| Product      |    Icon |
| :----------- | ------: |
| epix2pro47mm | 60 x 60 |
| fenix7x      | 40 x 40 |

Premium's are the same with the family's gold star in the top right corner, in
`premium/resources-icon-<size>/`, mapped in `premium.jungle`. `make icons` draws both editions'
with `tools/launcher_icon.py`, and the store covers; `make check-icons` checks them.
