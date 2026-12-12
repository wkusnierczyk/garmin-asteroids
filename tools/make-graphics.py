#!/usr/bin/env python3
"""Capture the game's store and README images, or a contact sheet of them for review (#10).

Adapted from Heartrate Time's tools/make-graphics.py (wkusnierczyk/garmin-heartrate-time#21),
itself from Climber Time's and Matrix Time's. Capturing and composing are garmin-graphics-
generator's: it runs the Connect IQ simulator in a container under Xvfb, with no desktop
simulator and no macOS permission, returns each frame as the device's screen and as the SDK's
render of the watch around it, and composes renders into a hero. What is here is this game's:
which scenes, under which names, at which sizes, on which product.

A game moves, and a capture taken while it plays would show whatever the clock and the random
numbers made of it. So each image is a scene: a build of its own, in which source/GameView.mc's
step, `game.update(...)`, is replaced by Monkey C that sets the game up once, from a fixed seed,
and then never steps it again. The picture holds still, and the same scene draws the same image.
Everything drawn is the game's own code, Render.mc on the real simulator. The capture builds
also lose source/Feedback.mc's vibrations: the simulator shakes its picture of the watch at each
one, and the capture stops (playbook, reference/graphics.md, A capture of an app that vibrates).
The tree is copied for each build and never written to.

  store/lite/graphics/
    RockitsCapture.png                  the first scene's raw screen, nothing composited
    Rockits1.png .. 4.png               watch renders at 200 px, for the store gallery and the
                                        README
    RockitsHero-draft.png               the edition's renders scattered across 1440 x 720
    RockitsHero-draft-small.png         the same composition at 900 x 450
  store/premium/graphics/
    RockitsPremium...                   the same for Premium's scenes

The hero is a draft: its placement is random, so look at it and run again if it is poor. Nothing
here writes <App>Hero.png, the name an adopted hero takes, so an adopted one survives a capture
run (wkusnierczyk/garmin-matrix-time#130). The store covers are not captures: tools/
launcher_icon.py draws them, through make icons.

--preview DIR writes no store image: it keeps each watch render at full size and lays them out on
DIR/contact-sheet.png.

Usage:
  tools/make-graphics.py                       regenerate the images in store/<edition>/graphics
  tools/make-graphics.py --preview DIR         the contact sheet instead, into DIR

Needs Docker running, the tester image CI uses (private: docker login ghcr.io), and
garmin-graphics-generator GENERATOR_VERSION or newer for the python3 running this.
"""
import argparse
import os
import re
import shutil
import sys
import tempfile
from importlib.metadata import PackageNotFoundError, version
from typing import NamedTuple

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# The product every capture is taken on: the Makefile's DEVICE default, the owner's watch, and the
# one CI tests on. Its screen is 416 x 416.
DEFAULT_DEVICE = "epix2pro47mm"

# The image CI builds and tests in (.github/workflows/build.yml), pinned by digest. It is built
# for amd64 only, so an arm64 machine runs it emulated (the Makefile's PLATFORM).
DEFAULT_IMAGE = (
    "ghcr.io/wkusnierczyk/connectiq-tester@sha256:"
    "43c0f915cf5dbb721c87dabf36bcb0109ce33d42414e05c9472b53bc0b14914e"
)

JUNGLE = "monkey.jungle;{edition}.jungle"

# What each capture build changes in its copy of the tree: the step, replaced by the scene, and
# the vibrations, taken out. Each must be found exactly once, or the scene would not be the one
# asked for: the script stops instead.
VIEW = "source/GameView.mc"
STEP = "        game.update(dt < Physics.DT_CLAMP ? dt : Physics.DT_CLAMP);\n"
STEP_FIELD = "    private var _last as Number = 0;\n"
FEEDBACK = "source/Feedback.mc"
VIBRATE = re.compile(r"^\s*Attention\.vibrate\([^;]*\);\n", re.M)

# The scenes. Each is Monkey C run once, as g, on the game the app made, in place of its first
# step. SEEDED lays the rocks out from a fixed seed; PLAY is a game some seconds in, the ship off
# the centre with its flame lit and a shot out, two rocks split drift seconds ago, long enough for
# their pieces to part (in Premium they would otherwise touch, which the game never shows); it never
# steps the game, so
# the ship cannot die while the scene is set (the long invulnerability is taken back at the end).
SEEDED = "g.rng = new Rng({seed}); g.fx = new Rng({seed} ^ 0x5bd1e995); "
PLAY = (
    SEEDED + "g.newGame(); g.invT = 99.0; for (var i = 0; i < 90; i++) {{ g.update(0.05); }} "
    "g.invT = 0.0; g.waveMsgT = 0.0; g.h = {h}; g.sx = 0.15; g.sy = 0.1; g.flameT = 0.15; "
    "g.fire(0.0); g.w.bx[0] += 0.2; g.w.by[0] -= 0.25; g.split(0); g.split(1); g.w.compact(); "
    "g.w.moveParticles(0.1); g.w.moveRocks({drift}); g.score = {score}; "
    # No rock within 0.35 R of the ship, a large rock's radius and the shield's with room to spare:
    # pushed out along the line from the ship, so that the shield is never shown overlapped.
    "for (var i = 0; i < g.w.rocks; i++) {{ for (var k = 0; k < 6; k++) {{ "
    "var dx = g.w.ax[i] - g.sx; var dy = g.w.ay[i] - g.sy; if (dx * dx + dy * dy >= 0.1225) {{ break; }} "
    "g.w.ax[i] = g.sx + dx * 1.5 + 0.02; g.w.ay[i] = g.sy + dy * 1.5; }} }} "
)
# A later wave as it starts: "WAVE n" shows, its rocks brought in from the rim.
WAVE = (
    SEEDED + "g.newGame(); g.invT = 99.0; g.wave = {wave} - 1; "
    "for (var i = 0; i < 26; i++) {{ g.update(0.05); }} g.w.moveRocks(1.8); "
    "g.invT = 0.0; g.h = {h}; g.sx = -0.1; g.sy = 0.12; g.flameT = 0.15; g.fire(0.0); "
    "g.score = {score}; "
)
TITLE = SEEDED + "g.showTitle(); for (var i = 0; i < 70; i++) {{ g.update(0.05); }} "
OVER = PLAY + "g.best = {best}; g.lives = 0; g.state = Game.OVER; "


class Shot(NamedTuple):
    """One image of the inventory: its edition, and the scene's Monkey C."""

    label: str
    edition: str
    scene: str


# The gallery of each edition, in the order the files are numbered. Lite: play, a later wave, the
# title, game over. Premium: the shield up, the autopilot's kick (its orange flame) in a later
# wave of rocks that bounce off each other, the title, game over.
SHOTS = (
    Shot("Lite, in play", "lite", PLAY.format(seed=7, h=3, score=1240, drift=1.4)),
    Shot("Lite, wave 4", "lite", WAVE.format(seed=11, wave=4, h=29, score=2860)),
    Shot("Lite, the title", "lite", TITLE.format(seed=5)),
    Shot("Lite, game over", "lite", OVER.format(seed=7, h=3, score=1240, best=2310, drift=1.4)),
    Shot(
        "Premium, the shield up",
        "premium",
        PLAY.format(seed=19, h=5, score=1580, drift=1.6)
        + "g.shield.phase = NoShield.ACTIVE; g.shield.left = 1.5; g.shield.span = 2.0; ",
    ),
    Shot(
        "Premium, wave 6, auto-thrust",
        "premium",
        WAVE.format(seed=23, wave=6, h=26, score=5940) + "g.autoKick = true; ",
    ),
    Shot("Premium, the title", "premium", TITLE.format(seed=5)),
    Shot("Premium, game over", "premium", OVER.format(seed=19, h=5, score=1580, best=6420, drift=1.6)),
)

GRAPHICS = {
    "lite": os.path.join(PROJECT, "store", "lite", "graphics"),
    "premium": os.path.join(PROJECT, "store", "premium", "graphics"),
}
APP = {"lite": "Rockits", "premium": "RockitsPremium"}
# Not <App>Hero.png: that is the adopted hero's name, which this never writes.
CAPTURE_NAME = "{app}Capture.png"
GALLERY_NAME = "{app}{index}.png"
HERO_NAME = "{app}Hero-draft.png"
HERO_SMALL_NAME = "{app}Hero-draft-small.png"

# The family's sizes (playbook, reference/graphics.md, Store imagery): the gallery's 200 px wide
# watch renders, and the hero's 1440 x 720, the only size the store takes.
GALLERY_WIDTH = 200
HERO_SIZE = (1440, 720)
HERO_SMALL_SIZE = (900, 450)
SIZE_VARIATION = 5
ORIENTATION_VARIATION = 20
MAX_OVERLAP = 20
# The game draws no clock, but the simulator needs a zone; asked for, so that none is guessed.
TIMEZONE = "UTC"
# The scene is set on the first step; this leaves the simulator time to draw it.
SETTLE = 4.0

SHEET_NAME = "contact-sheet.png"
SHEET_COLUMNS = 4

# 0.8.1 is the release this was written and run against, and the family's minimum.
GENERATOR = "garmin_graphics_generator"
GENERATOR_VERSION = "0.8.1"
INSTALL_HINT = (
    "make graphics needs garmin-graphics-generator {version} or newer for {python}, and "
    "{problem}. Run it through the Makefile, whose GRAPHICS_PYTHON is that tool's environment."
)


def as_numbers(text):
    return tuple(int(part) for part in re.findall(r"\d+", text)[:3])


def load_generator():
    """Checks the shared generator is new enough, and returns what this uses of it."""

    def fail(problem):
        sys.exit(INSTALL_HINT.format(version=GENERATOR_VERSION, problem=problem, python=sys.executable))

    try:
        installed = version(GENERATOR)
    except PackageNotFoundError:
        fail("it is not installed")
    if as_numbers(installed) < as_numbers(GENERATOR_VERSION):
        fail(f"{installed} is installed")
    try:
        from garmin_graphics_generator import sheet, variants
        from garmin_graphics_generator.capture import CaptureError
        from garmin_graphics_generator.core import WatchHeroGenerator
        from garmin_graphics_generator.shots import Build, ShotsError, take_builds
    except ImportError as error:
        fail(f"importing it failed: {error}")
    return {
        "Build": Build,
        "take_builds": take_builds,
        "errors": (ShotsError, CaptureError),
        "hero": WatchHeroGenerator,
        "sheet": sheet,
        "variants": variants,
    }


def read(path):
    with open(os.path.join(PROJECT, path), encoding="utf-8") as handle:
        return handle.read()


def once(text, old, new, where):
    """`text` with `old` replaced by `new`, which must be there exactly once."""
    if text.count(old) != 1:
        sys.exit(f"{where} no longer has the line the capture replaces: {old.strip()!r}")
    return text.replace(old, new)


def overlay(shot):
    """The files a scene's build lays over its copy of the tree."""
    view = read(VIEW)
    view = once(view, STEP, f"        if (!_set) {{ _set = true; var g = game; {shot.scene}}}\n", VIEW)
    view = once(view, STEP_FIELD, STEP_FIELD + "    private var _set as Boolean = false;\n", VIEW)
    feedback, vibrations = VIBRATE.subn("", read(FEEDBACK))
    if vibrations != 2:
        sys.exit(f"{FEEDBACK} should vibrate in two places, for the capture to take out; it has {vibrations}")
    return {VIEW: view, FEEDBACK: feedback}


def capture(tools, shots, arguments, work):
    """Every scene a build, in one container; returns each one's frame, in order."""
    builds = [
        tools["Build"](f"{index:02d}", JUNGLE.format(edition=shot.edition), overlay(shot))
        for index, shot in enumerate(shots, start=1)
    ]
    if not arguments.silent:
        print(f"Capturing {len(builds)} scenes on {arguments.device}:")
        for shot in shots:
            print(f"  {shot.label}")
    try:
        captured = tools["take_builds"](
            project=PROJECT,
            product=arguments.device,
            output_directory=os.path.join(work, "shots"),
            work_directory=os.path.join(work, "work"),
            builds=builds,
            count=1,
            settle=SETTLE,
            image=arguments.image,
            platform=arguments.platform or None,
            timezone=TIMEZONE,
        )
    except tools["errors"] as error:
        sys.exit(f"capture failed: {error}")
    return [frames[0] for frames in captured]


def flatten(image, background):
    """Puts an image on a solid background, or leaves its transparency alone."""
    if background == "none":
        return image
    from PIL import Image

    flattened = Image.new("RGBA", image.size, background)
    flattened.alpha_composite(image.convert("RGBA"))
    return flattened.convert("RGB")


def report(path, quiet):
    if not quiet:
        print(f"  {os.path.relpath(path, PROJECT)}")


def write_edition(tools, edition, frames, arguments):
    """One edition's raw capture, gallery and draft hero, into its graphics."""
    from PIL import Image

    directory = GRAPHICS[edition]
    app = APP[edition]
    os.makedirs(directory, exist_ok=True)
    quiet = arguments.silent
    # A gallery image left from a longer SHOTS would otherwise survive beside the new ones.
    numbered = re.compile(re.escape(app) + r"[0-9]+\.png$")
    for name in os.listdir(directory):
        if numbered.match(name):
            os.remove(os.path.join(directory, name))
    if not quiet:
        print(f"Writing {os.path.relpath(directory, PROJECT)}:")

    with Image.open(frames[0].screen_path) as screen:
        raw = screen.convert("RGB")
    path = os.path.join(directory, CAPTURE_NAME.format(app=app))
    raw.save(path)
    report(path, quiet)

    for index, frame in enumerate(frames, start=1):
        path = os.path.join(directory, GALLERY_NAME.format(app=app, index=index))
        with Image.open(frame.watch_path) as watch:
            height = round(GALLERY_WIDTH * watch.height / watch.width)
            resized = watch.convert("RGBA").resize((GALLERY_WIDTH, height), Image.LANCZOS)
        flatten(resized, arguments.background).save(path)
        report(path, quiet)

    # The small hero is the hero scaled, not composed again: the placement is random.
    hero_name = HERO_NAME.format(app=app)
    (
        tools["hero"]()
        .set_input_paths([frame.watch_path for frame in frames])
        .set_output_directory(directory)
        .set_hero_filename(hero_name)
        .set_hero_size(*HERO_SIZE)
        .set_variations(SIZE_VARIATION, ORIENTATION_VARIATION)
        .set_max_overlap(MAX_OVERLAP)
        .prepare_output_directory()
        .process_input_images()
        .generate_hero_composition()
    )
    path = os.path.join(directory, hero_name)
    with Image.open(path) as hero:
        composed = hero.convert("RGBA")
    flatten(composed, arguments.background).save(path)
    report(path, quiet)
    path = os.path.join(directory, HERO_SMALL_NAME.format(app=app))
    flatten(composed.resize(HERO_SMALL_SIZE, Image.LANCZOS), arguments.background).save(path)
    report(path, quiet)


def write_graphics(tools, shots, frames, arguments):
    for edition in GRAPHICS:
        mine = [frame for shot, frame in zip(shots, frames) if shot.edition == edition]
        write_edition(tools, edition, mine, arguments)


def write_preview(tools, shots, frames, arguments):
    """Each watch render at full size, and the contact sheet, into the preview directory."""
    variants, sheet = tools["variants"], tools["sheet"]
    directory = os.path.abspath(arguments.preview)
    if os.path.isdir(directory):
        for name in os.listdir(directory):
            if re.fullmatch(r"frame-\d+-.*\.png", name) or name == SHEET_NAME:
                os.remove(os.path.join(directory, name))
    os.makedirs(directory, exist_ok=True)
    images = []
    for index, (shot, frame) in enumerate(zip(shots, frames), start=1):
        slug = re.sub(r"[^a-z0-9]+", "-", shot.label.lower()).strip("-")
        path = os.path.join(directory, f"frame-{index:02d}-{slug}.png")
        shutil.copyfile(frame.watch_path, path)
        images.append(path)
    labels = [f"{index}. {shot.label}" for index, shot in enumerate(shots, start=1)]
    rows = tuple(
        variants.Row(
            "",
            tuple(
                variants.Tile(i, labels[i])
                for i in range(start, min(start + SHEET_COLUMNS, len(labels)))
            ),
        )
        for start in range(0, len(labels), SHEET_COLUMNS)
    )
    plan = variants.Plan("cases", (), tuple({} for _ in labels), rows)
    path = sheet.compose(
        [sheet.Block("Gallery (make graphics)", plan, images)],
        os.path.join(directory, SHEET_NAME),
        title=f"Rockits on {arguments.device}",
    )
    if not arguments.silent:
        print(f"Contact sheet: {path}")


def main():
    parser = argparse.ArgumentParser(
        description="Capture Rockits' store and README images into store/<edition>/graphics, "
        "or with --preview a contact sheet of them for review."
    )
    parser.add_argument("-d", "--device", default=DEFAULT_DEVICE,
                        help=f"Product to capture on (default: {DEFAULT_DEVICE})")
    parser.add_argument("--preview", metavar="DIR",
                        help="Write the frames at full size and a contact sheet into DIR, and no store image")
    parser.add_argument("--background", default="white",
                        help="Background for the gallery and hero images, or 'none' to keep them "
                        "transparent (default: white)")
    parser.add_argument("--platform", help="Container platform; linux/amd64 on an arm64 machine")
    parser.add_argument("--image", default=DEFAULT_IMAGE,
                        help="Container image carrying the SDK and the device definitions (default: CI's)")
    parser.add_argument("-q", "--silent", action="store_true", help="Print nothing but errors")
    arguments = parser.parse_args()

    tools = load_generator()
    shots = list(SHOTS)
    with tempfile.TemporaryDirectory(prefix="rockits-graphics-") as work:
        frames = capture(tools, shots, arguments, work)
        if arguments.preview:
            write_preview(tools, shots, frames, arguments)
        else:
            write_graphics(tools, shots, frames, arguments)
    return 0


if __name__ == "__main__":
    sys.exit(main())
