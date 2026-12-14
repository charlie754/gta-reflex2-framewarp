# Quick setup — Reflex 2 Frame Warp for GTA (VODKA layer)

One-click install of the NVIDIA Reflex 2 Frame Warp runtime into your VODKA runner
(AmericasLauncher). No admin rights needed.

## What you need

- Windows 10/11, an NVIDIA **RTX** card (the NGX warp is RTX-only), current Game
  Ready driver.
- AmericasLauncher with the **VODKA** runner at the default location
  (`%LOCALAPPDATA%\AmericasLauncher\sources\vodka`), and your GTA build in place.
- Nothing else — if you have never launched the game, the installer creates the
  settings file itself.

## Install (one click)

1. On the repo's **Releases** page, download `reflex2-framewarp-gta-v1.1.zip` and
   extract it anywhere.
2. Double-click **`install.bat`**. It verifies the runtime's SHA-256
   (`4CD0…93D2`, runtime 310.7.0), copies `nvngx_latewarp.dll` into VODKA's
   `target\release\dlss\` folder, sets the user variable
   `LARP_FRAME_WARP_WITH_FG=1` and turns `frame_warp = on` in
   `%LOCALAPPDATA%\larp\data\7952987A\settings.ini`.
3. **Restart AmericasLauncher once** so it picks up the new environment variable.

## First run in game

> **Warning:** **The screen will ghost while calibrating.** Keep moving the camera smoothly for a few seconds after loading until calibration finishes and the ghosting clears.

- Launch GTA and move the camera for a few seconds so the calibrator trusts an axis.
- **F9** (expanded): warp backend, GPU cost, latency shaved. **F10** status line:
  live warp state (`calibrating; screen will ghost briefly` until trusted).
- Telemetry every 5 s once warping: `%LOCALAPPDATA%\AmericasLauncher\logs\game.log`.

## A/B toggle

- VODKA builds carrying `patches\vodka-v0.7.3-reflex2-v5.patch` (run
  `powershell -ExecutionPolicy Bypass -File setup-framewarp.ps1 -ApplyPatch`, then
  `cargo build --release --locked -p larp` inside VODKA): **F10 → Picture → Reflex 2 Frame Warp → off/on**,
  applied at once. Stock VODKA hides the row — flip `frame_warp` in `settings.ini` and restart.

## Undo (one click)

Double-click **`uninstall.bat`** — frame warp off, DLL removed, env variable removed.

## Notes

- Non-default VODKA location or settings path:
  `powershell -ExecutionPolicy Bypass -File setup-framewarp.ps1 -VodkaRoot <path> -SettingsIni <path>`
- `nvngx_latewarp.dll` is NVIDIA's proprietary Reflex 2 runtime, bundled here for
  personal use — do not redistribute it publicly.