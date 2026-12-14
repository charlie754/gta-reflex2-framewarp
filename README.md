<img src="cover.jpeg" alt="Reflex 2 Frame Warp — GTA cover art" width="460">

# Reflex 2 Frame Warp — GTA

NVIDIA Reflex 2 Frame Warp running on GTA PC, through the
**VODKA** compatibility layer.

Reference project: [chasmlol/reflex2-framewarp-reshade](https://github.com/chasmlol/reflex2-framewarp-reshade)
(a ReShade add-on running the same NVIDIA runtime in Cyberpunk 2077) — kept in `reflex2-framewarp-reshade\`.

## Quick setup (one click)

1. Download **`reflex2-framewarp-gta-v1.0.zip`** from
   [Releases](https://github.com/charlie754/gta-reflex2-framewarp/releases) and extract it.
2. Double-click **`install.bat`** — it hash-verifies the runtime, installs it into
   VODKA, sets `LARP_FRAME_WARP_WITH_FG=1` and turns `frame_warp = on`.
3. Restart AmericasLauncher once, launch GTA, move the camera a few seconds.

Full guide: [QUICKSTART.md](QUICKSTART.md). Undo with a double-click on
`uninstall.bat`. No admin rights needed.

## What was found (and why no ReShade add-on was needed)

The runner in use — `vodka.exe` v0.7.0, built from
[skuza-oss/vodka](https://github.com/skuza-oss/vodka) by AmericasLauncher into
`%LOCALAPPDATA%\AmericasLauncher\sources\vodka` — **already contains a native Reflex 2
Frame Warp implementation** (`crates/larp-gpu/src/framewarp.rs`, NGX feature 15 /
`nvngx_latewarp.dll`). Its input calibrator is explicitly *"ported from
chasmlol/reflex2-framewarp-reshade"* — the reference project is the direct inspiration
for this code.

Why the native path is better than a ReShade add-on port for this game:

| | ReShade add-on (reference approach) | VODKA native (used here) |
|---|---|---|
| Camera | hook `slSetConstants` (Streamline) — CP2077-specific | read straight from the game's HLE camera layer |
| Depth | hook the game's DLSS evaluation | copied at every DLSS dispatch |
| Input | hook `GetRawInputData`/`XInput` in the game process | the layer's own raw-input thread + pad polls |
| HUD | shader rewriting (per-game) | warps the HUDless 3D scene; HUD composited over it, unwarped |
| Frame pacing | present hook | the layer's own present path, FG-aware |

A ReShade add-on for GTA would additionally require reverse-engineering the
build's camera code — the layer already does all of this natively.

## What was installed (2026-12-13)

1. **Runtime** — `nvngx_latewarp.dll` (931,952 bytes) copied to
   `%LOCALAPPDATA%\AmericasLauncher\sources\vodka\target\release\dlss\`
   SHA-256 `4CD075C1602458F731480DB39C8C84965FB15C36E77C5ECC3304A6C199A893D2`
   (= runtime **310.7.0**, the exact build the reference project lists as tested).
   The DLL is **bundled with this repo** at `runtime\nvngx_latewarp.dll` (NVIDIA
   proprietary file, personal use — provenance and hash under
   [Getting the runtime](#getting-the-runtime)); `setup-framewarp.ps1` verifies it
   by hash before installing.
2. **Settings** — `frame_warp = on` added to
   `%LOCALAPPDATA%\larp\data\7952987A\settings.ini` (the F10 "Picture" section key;
   stock VODKA hides it from the menu — see
   [A/B toggling](#ab-toggling-from-the-f10-menu-added-2026-12-14)).
3. **Environment** — user variable `LARP_FRAME_WARP_WITH_FG=1`.
   Required when frame generation (DLSS MFG) is on: the FG path consumes the
   camera/depth inputs and only warps when `WITH_FG` is set. Without it, Frame Warp
   silently does nothing while MFG is on. **Restart AmericasLauncher once** so it
   picks up the new variable.

Verified by a launch on 2026-12-13: the log showed
`frame warp: mode changed mode="Reflex 2"` and `frame_warp=on` in the parsed options,
with frame generation active and the game stable at the menu. (Raw launch logs contain
absolute machine paths and are deliberately kept out of this repo.)

Reproduce/undo with `setup-framewarp.ps1` (`-Uninstall` removes everything).

## How it works (per frame)

1. The game renders the 3D scene; DLSS is dispatched → the layer copies the frame's
   depth + motion vectors and reads the game camera.
2. Raw mouse counts / pad stick integrals are tracked beside the camera watermark.
   An online calibrator (median window + trust gate, ported from the reference add-on)
   learns radians-per-count for yaw/pitch.
3. At present, the residual input newer than the rendered frame is converted to a camera
   turn (radial angle budget, 1.9° default, orbit radius inferred for 3rd person) and
   `nvngx_latewarp.dll` warps the HUDless picture to that camera (Kernel D gather path
   while rotation < 2°).
4. With MFG on and `WITH_FG=1`, the warped HUDless frame is what Streamline/DLSS-G
   generates from, so generated frames stay warped too; the HUD is composited over the
   top, unwarped.

## Checking it in game

- **F9 overlay** (expanded): live Frame Warp backend, GPU cost, latency shaved.
- **F10 menu**: status line — `NVIDIA Reflex 2 (NGX) | <us> GPU | input age <ms> ms |
  <deg> deg`, or `calibrating camera...` for the first seconds (move the camera for a
  few seconds after load so the calibrator trusts an axis). With the local patch the
  **Picture page** also carries the `Reflex 2 Frame Warp` off/on row itself —
  [A/B toggling](#ab-toggling-from-the-f10-menu-added-2026-12-14).
- **`%LOCALAPPDATA%\AmericasLauncher\logs\game.log`**:
  `frame warp: NVIDIA Reflex 2 NGX backend initialized (feature 15, 4-matrix gather path)`,
  `NGX feature 15 created`, then telemetry every 5 s (`gpu_us`, `age_ms`, `warp_deg`,
  `warped` count).

Notes:

- Warp is strongest in **first person** (this build has an F7 toggle for it).
  3rd person and driving warp too, with smaller angle budgets (0.68 / 0.36 of the max).
- When MFG lifts a low base rate to a high display rate, Frame Warp is exactly for that
  case — camera aim updates on every displayed frame regardless of base rate.
- Warp+FG is experimental (also per the reference README). If outlines/ghosting appear
  while turning: try `LARP_FRAME_WARP_MAX_DEG=1.2`, or test with frame generation off
  (`frame_generation = off`) — the cleanest reference experience.

## A/B toggling from the F10 menu (added 2026-12-14)

Stock VODKA v0.7.0 deliberately hides Frame Warp from the settings menu: commit
`360e65a` ("keep Frame Warp INI-only") added an `ini_only()` filter that keeps
`Target::FrameWarp` out of the F10 menu and of the generated `settings.ini` template —
the key could only be set by hand-editing the file and restarting.

A local patch on the vodka source checkout
(`%LOCALAPPDATA%\AmericasLauncher\sources\vodka`, commit `b6eb49e`, built on the
detached v0.7.0 release) lifts that:

- `Setting::ini_only()` now returns `false` — Frame Warp is listed like any other option.
- Its label shortens to `Reflex 2 Frame Warp` (the menu's label column is 32 characters)
  and its help text to two rows, so it renders cleanly in the panel.

Rebuilt with `cargo build --release --locked -p larp`; the stock binary is kept at
`target\release\vodka-v0.7.0-stock.exe` (rollback = copy it back over `vodka.exe`).
Verified 2026-12-14: `frame warp: mode changed mode="Reflex 2"`, `frame_warp=on`,
stable 60 fps (raw log kept locally, not committed).

**In game:** `F10` → **Picture** page → **Reflex 2 Frame Warp** → toggle `off`/`on`.
The change applies at once (the option is `When::Now`) and is written to `settings.ini`
immediately — no restart. Toggle mid-run to A/B the effect: with it off, each displayed
frame is the one that was rendered; with it on, the HUDless 3D picture is re-warped to
your newest camera aim just before display (watch the F9 overlay's warp row and the
latency-saved number change as you switch).

**Update caveat:** if AmericasLauncher ever rebuilds VODKA from upstream (auto-update or
a manual `git pull`), this local commit may be superseded or conflict. The patch is two
small edits to `crates\larp-game\src\settings.rs`; upstream may also expose the option
themselves — check the menu first after any update.

## Tuning (user environment variables, restart the game after changing)

| Variable | Default | Meaning |
|---|---|---|
| `LARP_FRAME_WARP_WITH_FG` | off | warp generated frames when FG/MFG is on (the setup script sets it) |
| `LARP_FRAME_WARP_MAX_DEG` | 1.9 | max warp angle per frame; keep < 2.0 for the clean gather kernel |
| `LARP_FRAME_WARP_INPUT_DELAY_MS` | 0 | aim the warp further into the past to reduce edge smearing |
| `LARP_FRAME_WARP_TRACE` | off | `1` = per-frame camera/prediction trace in the log |

## Uninstall

`powershell -ExecutionPolicy Bypass -File setup-framewarp.ps1 -Uninstall`
(sets `frame_warp = off`, removes the DLL and the environment variable).

## Getting the runtime

`nvngx_latewarp.dll` is NVIDIA's proprietary Frame Warp runtime. It ships inside games
that use Reflex 2 (THE FINALS); a verified copy (runtime 310.7.0) is **bundled with this
repo** at `runtime\nvngx_latewarp.dll` — a fresh clone already has it beside
`setup-framewarp.ps1`, so the script runs as-is (it re-checks the hash and refuses
anything else). Proprietary file kept here for personal use; if this repo is ever made
public, consider removing it to avoid a takedown request.

Provenance / recovery — the same file (same hash) can be obtained from:

1. **THE FINALS copy** — from
   [zeozeozeo/nvngx-latewarp-dll](https://github.com/zeozeozeo/nvngx-latewarp-dll)
   (release *The Finals (v1)*), or your own Steam copy of THE FINALS at
   `Engine\Plugins\Runtime\Nvidia\StreamlineCore\Binaries\ThirdParty\Win64\nvngx_latewarp.dll`.
2. **DepotDownloader** — THE FINALS is free to add to your Steam library; the reference
   project's `scripts\get-frame-warp-file.cmd` requests only the runtime file (QR
   sign-in, no password).

Check any copy before use:

```powershell
Get-FileHash .\runtime\nvngx_latewarp.dll -Algorithm SHA256
# 4CD075C1602458F731480DB39C8C84965FB15C36E77C5ECC3304A6C199A893D2  (runtime 310.7.0)
```

## Repo contents

- `setup-framewarp.ps1` — reproducible install/uninstall (hash-verifies the runtime).
- `runtime\nvngx_latewarp.dll` — the verified Frame Warp runtime (NVIDIA proprietary,
  runtime 310.7.0; hash and provenance under "Getting the runtime").
- Verification logs are deliberately **not** committed — raw launch logs contain
  absolute machine paths; the verified results are quoted above.
- The reference add-on project and the LARP/VODKA source are **not** vendored here —
  they are linked above (a local workspace may keep clones for reading).

Sources: reference repo + docs (`docs/manual-install.md`, `docs/advanced.md`), VODKA
source (`framewarp.rs`, `dlssfg.rs`, `host.rs`, `settings.rs`), AmericasLauncher config.
This project is independent of NVIDIA, Rockstar, Embark Studios and the VODKA/LARP authors.
