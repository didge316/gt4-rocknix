# Gran Turismo 4

Polyphony Digital's 2004 PS2 racing simulator — 700+ cars, 60+ tracks, the
full GT mode from licensing test beds through B-spec to the Grand Finale,
photo travel and two-player battle — running natively through
**GT4 Revisited** [engine][engine]: GT4 reimplemented on **GT3 Revisited**'s
engine, a from-scratch C++20 reimplementation with an SDL_GPU **Vulkan**
renderer (and an OpenGL ES 3.0 fallback). No emulation layer: no PS2 BIOS, no
disc extraction — the engine reads your disc image (`.chd` or `.iso`) directly
at runtime.

This package is the PortMaster-shape port (launcher script + `gt4/` port
directory) as deployed on **ROCKNIX** handhelds — a **Retroid Pocket Flip 2**
and a **Retroid Pocket 5** (both Snapdragon 865 / **Adreno 650**, Turnip
Vulkan): **60 fps in races**, widescreen, wheel support. The game binary ships
in the repo (~31 MB; SDL3 statically linked); only the disc image is
user-supplied.

## Install

1. Put this package where your ports live: `GT4R.sh` + `gt4/` side by side.
2. **The game data is user-supplied.** Drop a dump of your own
   **Gran Turismo 4** into `gt4/` as `gt4.chd` (preferred — CHD reads directly
   and is half the size). Supported discs: SCUS-97328 v1.01/v2.00 (NTSC-U/C),
   SCES-51719 (PAL), SCPS-17001 (NTSC-J), and the others listed in the engine's
   docs; `.iso` works too. `gt4/gt4tool info gt4/gt4.chd` verifies a dump.
3. Launch. The game identifies the disc itself on first run (a redump-verified
   SCUS-97328 v1.01 reads as `Gran Turismo 4 (NTSC-U/C), SCUS_973.28 v1.01`),
   the opening movie plays, then name entry and the title screen.

Saves, settings, replays and the disc library live in `gt4/data/` (the game's
`GT4R_DATA_DIR` + `RECOMPLAUNCHER_DATA`) and survive system updates.

## The VR build, made a window

The only upstream linux-aarch64 release asset is the **VR** package (built for
Steam Frame / headsets). It runs as a plain desktop window without any headset:
the launcher passes `--no-vr`, and `[vr] enabled = off` is pre-seeded in
`gt4/data/config.ini` as belt-and-braces.

## The phone profile (why config.ini is pre-seeded)

On the Adreno 650 the engine's desktop defaults (4x MSAA, depth of field,
per-pixel car reflections) fault Turnip's ring 0 under sustained race load —
`VK_ERROR_DEVICE_LOST`, and the engine closes the game by design. The fix is
the engine's **own phone/tablet profile**, which the handheld misses only
because it doesn't report `is_mobile()`. The launcher seeds it on first run:

```ini
[video]
fullscreen = on
aspect = 16:9                 ; full bleed (no 4:3 pillarbox)
msaa = 2                      ; phone default — 4x is a ring-fault suspect
depth_of_field = off          ; phone default — replay-only pass
scenery_sort = on             ; grouped solids first; Adreno LRZ likes it
car_reflection_method = triangle  ; phone path, no stencil pass
showroom_wheels = off         ; phone default
```

Edit it **while the game is closed** — the game rewrites config.ini from its
loaded document on exit. If a race still faults: `dynamic_resolution = on` →
`render_scale = 0.8` → `--msaa 1` → `gpu = gles` (the Adreno native GL driver,
stepping around Turnip entirely).

## Notes

- **Tested:** ROCKNIX on Retroid Pocket Flip 2 and Retroid Pocket 5 (Adreno
  650 / Turnip). Binary needs glibc ≥ 2.35; NEEDED = libc/libm/libstdc++/
  libgcc_s/libz only.
- **Disc verification on-device:** `gt4/gt4tool info gt4/gt4.chd` prints the
  disc's identity and checks.
- **60 fps on every disc**, PAL included; the Flip 2 holds race pace with the
  phone profile above.
- **Touch:** the engine has touch UI and race buttons (look back, NOS, racing
  line) on phones/tablets — they come along for free.
- **Licenses:** GT4 Revisited is MIT (see `gt4/licenses/`); SDL3 is zlib;
  libchdr is BSD-3-Clause; the bundled fonts are OFL; the OpenXR loader is
  Apache-2.0. The game *data* is never in this package — you supply your own
  disc.

## Controls

Menus present as a DualShock 2 in the Gran Turismo layout (Cross confirms,
Triangle/Square go back). Races default to a modern layout — **triggers**
throttle/brake, **Cross/Square** shift, **Circle** handbrake, **Triangle**
change view, **right stick** looks around, **L1** reverse, **R1** nitrous,
**Start** pause — and Settings → Controls also offers **Gran Turismo 4
original** (every button does what it did on the console's pad) or fully
custom bindings. Clutch pedal and sequential gear gates bind in the same
place. Wheels (GT FORCE through Driving Force Pro) and H-shifters are
supported, force feedback included.

## Sources

- Engine: [matt-pulsipher/GT4-revisited][engine] (MIT), on the GT3 Revisited
  engine — the binary here is the v0.2.2 `gt4r-linux-arm64-vr.AppImage`
  payload (extracted, sha256-verified against the release's SHA256SUMS).
- Game: Gran Turismo 4 (Polyphony Digital / Sony Computer Entertainment,
  2004) — your disc, your copy.

[engine]: https://github.com/matt-pulsipher/GT4-revisited