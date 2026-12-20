#!/bin/bash
# GT4R.sh — Gran Turismo 4 (GT4 Revisited) launch script.
#
# Dual-mode:
#   PortMaster    — a control.txt is found: get_controls, gptokeyb,
#                   $sdl_controllerconfig, pm_platform_helper/pm_finish.
#   ES/standalone — ROCKNIX EmulationStation: sway focus loop, XDG/wayland env
#                   defaults, no gptokeyb (ES/runemu own the lifecycle).
# Shared: GAMEDIR = the gt4/ folder next to this script, the env block
# (GT4R_DATA_DIR + RECOMPLAUNCHER_DATA profile, OpenXR-loader search path),
# the disc check and the config seed (the [video] phone profile — see README).
#
# The game binary ships in the repo (~31 MB, statically-linked SDL3); only the
# disc image is user-supplied: gt4/gt4.chd (or any *gt4*.chd/.iso next to it).

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# Top-level ES entry: gt4/ is a sibling. In-port copy (next to the binaries):
# GAMEDIR is the script's own directory.
if [ -x "$SCRIPT_DIR/gt4/gt4r" ]; then GAMEDIR="$SCRIPT_DIR/gt4/"; else GAMEDIR="$SCRIPT_DIR/"; fi
mkdir -p "${GAMEDIR}data"
cd "$GAMEDIR" || exit 1

# --- the disc (user-supplied) --------------------------------------------------
DISC="$GAMEDIR/gt4.chd"
if [ ! -f "$DISC" ]; then
  DISC=$(find "$GAMEDIR" /roms/ports -maxdepth 2 \( -iname "*gt4*.chd" -o -iname "*gt4*.iso" -o -iname "*gran*turismo*4*.chd" -o -iname "*gran*turismo*4*.iso" \) 2>/dev/null | head -1)
fi
if [ -z "$DISC" ] || [ ! -f "$DISC" ]; then
  msg() { command -v pm_message >/dev/null 2>&1 && pm_message "$@" || echo "$@"; }
  msg "Gran Turismo 4: no disc image found."
  msg "Drop your own Gran Turismo 4 dump as gt4/gt4.chd"
  msg "(or a .iso — CHD reads directly, no extraction either way)."
  exit 1
fi

# --- double-instance guard -------------------------------------------------------
# Two instances on one GPU is a lag machine (RedTwo lesson), and the Adreno 650's
# ring-0 fault tolerance is not worth spending twice on.
if pgrep -f "gt4r .*gt4" >/dev/null 2>&1; then
  echo "GT4R.sh: gt4r already running; not starting a second instance." >&2
  exit 1
fi

# --- PortMaster control folder (optional) -------------------------------------
controlfolder=""
for d in /opt/system/Tools/PortMaster /opt/tools/PortMaster \
         "$HOME/.local/share/PortMaster" /roms/ports/PortMaster; do
  if [ -d "$d" ]; then controlfolder="$d"; break; fi
done

PM_MODE=0
if [ -n "$controlfolder" ] && [ -f "$controlfolder/control.txt" ]; then
  PM_MODE=1
  source "$controlfolder/control.txt"
  [ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
  get_controls
else
  # ROCKNIX/ES standalone: sway + wayland defaults when launched over ssh or ES.
  export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/var/run/0-runtime-dir}
  export WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-1}
  export SWAYSOCK=${SWAYSOCK:-$XDG_RUNTIME_DIR/sway-ipc.0.sock}
  export SDL_VIDEODRIVER=${SDL_VIDEODRIVER:-wayland}
  pm_message() { echo "$@"; }
  pm_finish() { :; }
fi

# --- log -----------------------------------------------------------------------
> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

# --- environment -----------------------------------------------------------------
# The game's own user-data-dir overrides: config.ini, saves, replays, the disc
# library and mods all stay in the port dir (survive system updates). GT4R_DATA_DIR
# is the game's; RECOMPLAUNCHER_DATA is the launcher-framework's and is checked
# first (docs/PLAYING.md) — set both so nothing can escape to $HOME.
export GT4R_DATA_DIR="$GAMEDIR/data"
export RECOMPLAUNCHER_DATA="$GAMEDIR/data"
# The AppImage shipped the OpenXR loader next to the binary; only the XR build's
# SDL dlopen()s it and --no-vr should never reach that, but keep the search path
# so a missing .so can't fail the boot.
export LD_LIBRARY_PATH="$GAMEDIR${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export SDL_GAMECONTROLLERCONFIG="${SDL_GAMECONTROLLERCONFIG:-$sdl_controllerconfig}"

# --- config seed -------------------------------------------------------------------
# Belt-and-braces before --no-vr (the only arm64 Linux release asset is the VR
# build; --no-vr makes it a plain window). The [video] block is the engine's own
# phone/tablet profile: the Flip 2 / RP5 (Adreno 650) isn't is_mobile(), so without
# it the game defaults to desktop settings and a sustained race faults the Turnip
# ring 0 (device lost -> exit). Only seeded when config.ini is absent — the game's
# exit-save rewrites the file from its loaded document, so edit it in place after
# the first run. See README "The phone profile".
if [ ! -f "$GAMEDIR/data/config.ini" ]; then
  printf '[vr]\nenabled = off\n\n[video]\nfullscreen = on\naspect = 16:9\nmsaa = 2\ndepth_of_field = off\nscenery_sort = on\ncar_reflection_method = triangle\nshowroom_wheels = off\n' > "$GAMEDIR/data/config.ini"
fi

# --- sway focus (standalone mode) ---------------------------------------------------
# app_id comes from SDL_SetAppMetadata("GT4 Revisited", …, "org.gt4revisited.gt4r").
if [ "$PM_MODE" = 0 ] && [ -n "$SWAYSOCK" ]; then
  (
    for _ in $(seq 1 20); do
      sleep 1
      if swaymsg '[app_id="org.gt4revisited.gt4r"] focus' >/dev/null 2>&1; then
        swaymsg '[app_id="org.gt4revisited.gt4r"] fullscreen enable' >/dev/null 2>&1
        break
      fi
    done
  ) &
fi

# --- launch ---------------------------------------------------------------------------
# Disc as argv (Revisited reads the CHD directly — nothing is extracted);
# --no-vr for the windowed path. The disc is remembered in the data dir after
# this first launch.
if [ "$PM_MODE" = 1 ]; then
  $GPTOKEYB "$GAMEDIR/gt4r" &
  pm_platform_helper "$GAMEDIR/gt4r"
  "$GAMEDIR/gt4r" "$DISC" --no-vr
  pm_finish
else
  # Panic-button registration for input_sense (execute_kill reads
  # /tmp/.process-kill-data); restored to the idle value on exit.
  KILL_DATA=/tmp/.process-kill-data
  [ -w /tmp ] && echo "gt4r" > "$KILL_DATA" 2>/dev/null || true

  "$GAMEDIR/gt4r" "$DISC" --no-vr &
  GAME_PID=$!
  trap 'kill "$GAME_PID" 2>/dev/null' TERM INT HUP

  # If the frontend terminates this script, pass the kill on to the game so it
  # does not keep playing behind ES.
  wait "$GAME_PID"
  echo "emulationstation" > "$KILL_DATA" 2>/dev/null || true
fi