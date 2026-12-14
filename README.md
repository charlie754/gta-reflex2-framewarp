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
   (To also apply the v0.7.3 Post-MFG + F10 toggle source patch to your local VODKA
   checkout before rebuilding, run `setup-framewarp.ps1 -ApplyPatch`.)
3. Restart AmericasLauncher once, launch GTA, move the camera a few seconds.

> [!WARNING]
> **Screen will ghost while calibrating.** During the first few seconds of panning after launch (while F10 shows `calibrating; screen will ghost briefly`), the camera sensitivity calibrator is still locking onto your mouse/stick scale and the image will ghost. Keep panning smoothly for a few seconds — ghosting clears once calibration locks.

Full guide: [QUICKSTART.md](QUICKSTART.md). Undo with a double-click on
`uninstall.bat`. No admin rights needed.

## What was found (and why no ReShade add-on was needed)

The runner in use — `vodka.exe` (v0.7.0–v0.7.3), built from
[skuza-oss/vodka](https://github.com/skuza-oss/vodka) by AmericasLauncher into
`%LOCALAPPDATA%\AmericasLauncher\sources\vodka` — **contains a native Reflex 2
Frame Warp implementation** (`crates/larp-gpu/src/framewarp.rs`, NGX feature 15 /
`nvngx_latewarp.dll`). Its input calibrator is explicitly *"ported from
chasmlol/reflex2-framewarp-reshade"* — the reference project is the direct inspiration
for this code.

On top of upstream VODKA v0.7.3 (`8ae22b0`), this repo also ships
[`patches/vodka-v0.7.3-reflex2-v5.patch`](patches/vodka-v0.7.3-reflex2-v5.patch),
which adds GPU Fence-Gate (`Latewarp.MatrixBuffer`), a Post-MFG DXGI swapchain
`Present`/`Present1` hook with a depth-independent ultrawide gather pass (fixing MFG
ghosting and 32:9 tilt), 500 Hz controller tracking, and restores the **F10** toggle.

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

1. The game renders the 3D scene; DLSS is dispatched → the layer captures camera, depth,
   and consumed mouse/pad watermarks.
2. Raw mouse counts and 500 Hz controller right-stick integrals (`mark_stick_consumed()`)
   are tracked separately from consumed game input. An online calibrator (median window
   + trust gate, with fast 4-sample stick convergence) learns radians-per-unit.
3. With `GpuLateGate`, an 8-slot `D3D12_HEAP_TYPE_UPLOAD` `Latewarp.MatrixBuffer` is
   updated by a `TIME_CRITICAL` watcher thread right after `pre_warp` signals and before
   the GPU executes the warp (`Signal(pre_warp) -> Wait(gate)`).
4. With MFG on and `LARP_FRAME_WARP_WITH_FG=1`, the Post-MFG real DXGI swapchain
   `Present`/`Present1` hook intercepts all generated frames right before scanout,
   interpolating camera orientation per sub-frame and running `PostFgGatherPass` (a
   depth-independent center-ray angular reprojection pass with mirrored 5-tap blurred
   edge fill, eliminating depth-misalignment MFG ghosting and 32:9 projective tilt).
   The F9/F10 overlay renders after the Post-MFG warp so HUD/overlay elements stay sharp.

## Checking it in game

> [!WARNING]
> **Screen will ghost while calibrating.** When you first pan the camera after loading (while F10 shows `NVIDIA Reflex 2 (calibrating; screen will ghost briefly)`), expect visible ghosting for a few seconds until the axis calibrator reaches trust. Move the camera smoothly for a few seconds and the ghosting will stop as soon as calibration finishes.

- **F9 overlay** (expanded): live Frame Warp backend, GPU cost, latency shaved.
- **F10 menu**: status line — `NVIDIA Reflex 2 (Post-MFG) | <us> us GPU | age <ms> ms | gate +<ms> ms | <deg> deg`
  (or `NVIDIA Reflex 2 (NGX) | ...` without FG), or `NVIDIA Reflex 2 (calibrating; screen will ghost briefly)`
  for the first seconds while panning. With the local patch applied, the **Picture page**
  also carries the `Reflex 2 Frame Warp` off/on row itself —
  [A/B toggling](#ab-toggling-from-the-f10-menu).
- **`%LOCALAPPDATA%\AmericasLauncher\logs\game.log`**:
  `frame warp (Reflex 2 Post-MFG): hooked real DXGI swapchain Present/Present1`,
  `frame warp (Reflex 2 Post-MFG): initialized depth-independent gather compute pass`,
  and telemetry every 5 s (`backend`, `gpu_us`, `age_ms`, `gate_ms`, `warp_deg`, `post_fg_warped`, `gated`, `fg_size`).

Notes:

- Warp is strongest in **first person** (this build has an F7 toggle for it).
  3rd person and driving warp too, with scaled angle budgets (`0.90` / `0.65`).
- When MFG lifts a low base rate to a high display rate, Post-MFG Frame Warp re-aims
  every displayed frame right before scanout while keeping depth-ghosting away.

## A/B toggling from the F10 menu

Stock VODKA hides Frame Warp from the settings menu (`Setting::ini_only()` returns true
for `Target::FrameWarp`), leaving `frame_warp` editable only in `settings.ini`.

[`patches/vodka-v0.7.3-reflex2-v5.patch`](patches/vodka-v0.7.3-reflex2-v5.patch) on top of
VODKA v0.7.3 (`8ae22b0`) restores the **F10** toggle alongside all Reflex 2 v5 improvements:

- `crates/larp-hle/src/settings/menu.rs` (`on_page`) lists `Target::FrameWarp` on the `Picture` page.
- `crates/larp-game/src/settings.rs` shortens its label to `Reflex 2 Frame Warp` so it fits cleanly in the panel.
- Back up stock `target\release\vodka.exe` (e.g. `vodka-v0.7.3-stock.exe`), apply the patch, and rebuild with `cargo build --release --locked -p larp`.

**In game:** `F10` → **Picture** page → **Reflex 2 Frame Warp** → toggle `off`/`on`.
The change applies at once (`When::Now`) and writes to `settings.ini` immediately — no restart.

**Update caveat:** AmericasLauncher updates reset `%LOCALAPPDATA%\AmericasLauncher\sources\vodka`
back to upstream and overwrite your custom `vodka.exe`. Re-apply `patches/vodka-v0.7.3-reflex2-v5.patch`
(`setup-framewarp.ps1 -ApplyPatch`) and rebuild after any launcher update.

## Tuning (user environment variables, restart the game after changing)

| Variable | Default | Meaning |
|---|---|---|
| `LARP_FRAME_WARP_WITH_FG` | off | warp generated frames when FG/MFG is on (`setup-framewarp.ps1` sets `1`) |
| `LARP_FRAME_WARP_MAX_DEG` | 8.0 | max warp angle per frame when FG is off |
| `LARP_FRAME_WARP_FG_MAX_DEG` | 3.5 | max pre-FG warp angle (if Post-MFG is disabled) |
| `LARP_FRAME_WARP_POST_FG_MAX_DEG` | 8.0 | max per-present Post-MFG warp angle |
| `LARP_FRAME_WARP_GATE` | on | set `0` to disable `GpuLateGate` late matrix updates |
| `LARP_FRAME_WARP_POST_FG` | on | set `0` to disable Post-MFG swapchain hook |
| `LARP_FRAME_WARP_POST_FG_BACKEND` | gather | set `ngx` to force NGX Feature 15 scatter on Post-MFG |
| `LARP_FRAME_WARP_GATHER_ONLY` | off | `1` clamps warp budget to `< 1.85°` |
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

- `setup-framewarp.ps1` — reproducible install/uninstall (hash-verifies the runtime; supports `-ApplyPatch`).
- `patches\vodka-v0.7.3-reflex2-v5.patch` — Reflex 2 v5 (`GpuLateGate`, Post-MFG DXGI `Present`/`Present1` hook, center-ray ultrawide gather pass, 500 Hz controller support) + restored F10 Picture toggle for VODKA v0.7.3 (`8ae22b0`).
- `runtime\nvngx_latewarp.dll` — the verified Frame Warp runtime (NVIDIA proprietary,
  runtime 310.7.0; hash and provenance under "Getting the runtime").
- Verification logs are deliberately **not** committed — raw launch logs contain
  absolute machine paths; the verified results are quoted above.
- The reference add-on project and the LARP/VODKA source are **not** vendored here —
  they are linked above (a local workspace may keep clones for reading).

Sources: reference repo + docs (`docs/manual-install.md`, `docs/advanced.md`), VODKA
source (`framewarp.rs`, `dlssfg.rs`, `host.rs`, `settings.rs`), AmericasLauncher config.
This project is independent of NVIDIA, Rockstar, Embark Studios and the VODKA/LARP authors.
