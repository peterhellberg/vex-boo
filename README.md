# vex-boo

A port of [peter.boo](https://github.com/peterhellberg/ff-boo) — a friendly
ghost shepherd game originally written for Firefly Zero in the Firefly Jam
#3 — to the [vex](https://github.com/peterhellberg/vex) fantasy console.

Herd wandering ghosts back to their graves before dawn. Ghosts follow you
when you get close, so lead them gently.

## Controls

| Input | Action |
|-------|--------|
| Arrow keys | Move the shepherd |
| `Z` | Start / play again (Firefly `E`) |
| `X` | Back to menu (Firefly `N`) |

## Build & run

```sh
zig build        # builds zig-out/bin/vex-boo.wasm
zig build run    # runs it in vex (rebuilds on change with `zig build --watch`)
zig build web    # serves it in the browser with vex-web
```

## Port notes

The game logic (`src/boo/*.zig`) is the original code. `src/ff.zig` is a
compatibility layer that maps the subset of the Firefly Zero `ff` SDK the
game uses onto vex:

- the d-pad drives the touchpad input (no analog pad on vex)
- text uses vex's built-in 8×8 font (the 6×12 `eg_6x12.fff` font is gone)
- a 60 Hz frame counter supplies `getTime()`, and an xorshift PRNG replaces
  the host RNG
- best scores live in memory for the session (vex has no stash/file API)
- the audio cues are reimplemented as short `tone()` notes
