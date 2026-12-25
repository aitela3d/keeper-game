<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="Keeper app icon: a lighthouse">
</p>

<h1 align="center">Keeper</h1>

<p align="center">
  <b>A calm first-person game about an old lighthouse in the open ocean.</b><br>
  For Mac, in English and Russian (the Russian title is «Смотритель»). Built in under 24 hours.<br>
  <sub>Designed by me, built with Claude Code · <a href="#how-it-was-made">how it was made</a> ·
  Keeper in 8 pages (PDF): <a href="docs/keeper-en.pdf">English</a>, <a href="docs/keeper-ru.pdf">Russian</a></sub>
</p>

<p align="center">
  <img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-111827?logo=apple&logoColor=white">
  <img alt="Apple silicon" src="https://img.shields.io/badge/Apple%20silicon-arm64-111827">
  <img alt="Godot 4.7" src="https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white">
  <img alt="Apple MetalFX" src="https://img.shields.io/badge/Apple-MetalFX-B8863B">
  <img alt="13,833 rule checks passing" src="https://img.shields.io/badge/rule%20checks-13%2C833%20passing-2EA043">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/code-MIT-blue"></a>
</p>

<p align="center">
  <a href="https://github.com/aitela3d/keeper-game/releases/latest/download/Keeper.dmg"><img alt="Download Keeper for Mac" src="https://img.shields.io/badge/Download-Keeper%20for%20Mac-2EA043?style=for-the-badge&logo=apple&logoColor=white"></a><br>
  <sub>Free · 340 MB · Apple silicon · works offline · <a href="#install">first launch steps</a></sub>
</p>

![The lighthouse at sunset in calm water](docs/images/lighthouse.jpg)

You live on a rusty platform far from the shore. The sea brings barrels, crates and odd things, and you pull them out with a harpoon.
You fish from the dock, repair the tower, light the lamp in the evening and watch the water at night. There is no death, no timer and
no way to lose your progress.

I made it for two reasons: I wanted a quiet lighthouse game to spend evenings in, and I wanted to see how far Claude Code can go with
a real 3D game in less than a day.

<p align="center">
  <a href="docs/video/harpoon.mp4"><img src="docs/images/harpoon.webp" width="100%" alt="The harpoon catches an iron barrel at sunset"></a><br>
  <sub>The harpoon at sunset. <a href="docs/video/harpoon.mp4">Full quality with sound</a></sub>
</p>

## A living world

| Light the lamp | Fish from the dock |
|---|---|
| ![The old lens glows at sunset](docs/images/lantern.jpg) | ![A fishing rod and a light harpoon at sunset](docs/images/fishing.jpg) |
| **Storm under the platform** | **Snow and drifting ice** |
| ![Waves and rain under the platform](docs/images/storm.jpg) | ![The lighthouse in snowfall](docs/images/snow.jpg) |

- **Seven kinds of weather and a full day.** Clear sky, clouds, haze, fog, rain, storm and snow change every few minutes, over dawn,
  day, dusk and night. Now and then there is something rare: northern lights, a star shower, glowing plankton.
- **100 things to find, 25 of them fish.** Each has its own model, weight, condition and a place on the shelves.
- **85 upgrades and 75 finishes.** The harpoon, the lamp, the rod and the tower change visibly as you improve them.
- **15 monsters.** They come out of the water for your catch, at most four times a day. Drive them off with the harpoon or the rifle and
  they give it back. They steal, but they never break anything and cannot hurt you.

<p align="center">
  <a href="docs/video/lamp.mp4"><img src="docs/images/lamp.webp" width="100%" alt="The lamp is lit at night and the beam sweeps over the sea"></a><br>
  <sub>Lighting the lamp. <a href="docs/video/lamp.mp4">Full quality with sound</a></sub>
</p>

| Night on the gallery | A monster in the searchlight |
|---|---|
| ![The harpoon and the lamp at night](docs/images/harpoon-night.jpg) | ![A monster in the searchlight](docs/images/monster.jpg) |

## Under 24 hours

| | |
|---:|---|
| **10 hours** | from the first message to version 1.0 |
| **23.5 hours** | to the finished game, breaks included, after 7 rounds of play and feedback |
| **13,833** | rule checks in every run, 0 errors, run more than 60 times |
| **200+** | automated playthroughs |
| **700+** | launches of the game |
| **60+** | performance measurements |

What appeared in which hour: [the chronicle](docs/CHRONICLE.md).

## The game tests itself

Most of this is invisible to a player, and it is the part I like most.

- **It plays itself.** The game walks the whole tower, shoots, fishes and upgrades on its own, at many times normal speed, and then
  compares its statistics with an independent count.
- **Every monster is hunted for real.** All 15, with the harpoon and with the rifle, by actual shots, so that none of them can be
  impossible or be counted wrong.
- **The economy is simulated for 60 hours of play.** Three styles of play must earn about the same and reach every upgrade on time.
- **The weather was tried on 1,170 simulated evenings.** All seven kinds appeared within two hours in 1,169 of them.
- **Scripts look for what a tired eye misses:** objects that hang in the air, seams, gaps in walls, flickering surfaces, words that do
  not fit or were left untranslated, a button that sounds different the second time.
- **Your save is hard to lose.** Three rolling copies with a checksum. If a file is damaged, the game takes the previous one.

## Optimization

All numbers are measured on the same scenes before and after.

| What got lighter | By | How |
|---|---:|---|
| Graphics work per frame | **−47%** | Apple **MetalFX** upscaling, a new resolution system, lighter sea, light beam, fog and rain |
| Geometry in a frame, shadows included | **−45%** | shadows are cast by simple copies of the models |
| A rainy day, second pass | **−20%** | light and shading that cannot be seen are no longer calculated |
| The hitch when something appears for the first time | **−92%** | everything is prepared behind the title screen, saves are written in the background |
| Flickering dots on the night sea | **−81%** | foam and reflections were redrawn for low light |

The steady 60 frames were checked in walking, shooting, fishing and sharp turns, not only standing still.

## Settings for everyone

More than 30 of them, each with a short explanation.

![Three pages of settings: sound, picture and details](docs/images/settings.jpg)

- **Sound:** six separate volumes. Overall, music, sea and weather, effects, monsters, buttons.
- **Picture:** resolution, MetalFX mode, aspect ratio, frame rate, brightness, contrast, field of view.
- **Details:** textures, models, shadows, water, fog, anti-aliasing, sharpness, glow, corner shading, drops on the screen.
- **Game:** language, the length of a day (30, 60 or 120 minutes), camera sway, text size, every key.

## Why Godot

1. **It suits an AI agent.** A Godot project is plain text, so Claude could read and change every part of it without a mouse.
2. **It runs without a window and faster than real time.** That is what made hundreds of automated playthroughs possible.
3. **It speaks the native graphics language of the Mac,** Metal, and has MetalFX built in.
4. **It is free and open source,** with no fees and no account.

## Install

You need a Mac with Apple silicon and macOS 13 or later (tested on macOS 27).

1. Download **[Keeper.dmg](https://github.com/aitela3d/keeper-game/releases/latest/download/Keeper.dmg)**.
2. Open it and drag **Keeper** into **Applications**.
3. Open Keeper. The first time, macOS says it could not verify the app, because it is a free app that is not notarized by Apple.
   Click **Done**, then go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.

The very first launch takes a minute or two behind the title screen: macOS prepares the graphics for your Mac, and the fans may spin up.
It happens once, after that the game opens in a few seconds. It starts in Russian on a Russian system and in English on any other, and the
language can be changed in the settings.

| | |
|---|---|
| **W A S D**, mouse | walk, look |
| **Left button** | hold to aim, release to fire, hold to reel in |
| **Right button** | zoom |
| **E** | use, open, take |
| **Q** · **R** | rifle · reload |
| **Shift** · **Tab** · **Esc** | walk faster · journal · settings |

## How it was made

I came up with the game, wrote its specification beforehand, chose the look and the sounds, played it and sent back what was wrong,
seven times. It took about 30 messages. Claude Code (Claude Opus 5.6) wrote the code, the models and the tests and ran the checks: 25,000 lines in
all, including 4,600 lines of tests and automated runs.

The lighthouse, the finds, the fish and the monsters are built by Blender scripts. The music is synthesised by scripts too, and the
sounds mix synthesis with live recordings. Some props, textures and recordings are free CC0 materials, all listed in
[CREDITS.md](CREDITS.md).

The game is finished. I do not plan updates.

<details>
<summary><b>Run it from the source</b></summary>

You need [Godot 4.7](https://godotengine.org). Comments in the code are in Russian.

```bash
godot --headless --path . --import
godot --path .
```

The rule checks, and a few minutes of accelerated play:

```bash
godot --headless --path . --script tests/run_tests.gd
godot --headless --fixed-fps 60 --audio-driver Dummy --path . -- auto=hour minutes=20 from=40
```

**Spoilers:** the folder `docs/secret` holds the night monsters, the strange finds and the answer to the story. Do not open it if you
want to find them yourself.

</details>

## License

The code is under the [MIT license](LICENSE). The downloaded materials are CC0. Godot Engine is under the MIT license too, see
[its text](docs/licenses/godot.txt).
