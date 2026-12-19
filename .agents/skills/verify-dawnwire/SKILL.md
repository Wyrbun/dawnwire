---
name: verify-dawnwire
description: >-
  Run Dawnwire's mandatory Godot headless import and headless test verification.
  Use before finishing any GDScript, scene, or data change, or when running
  targeted or full test suites.
---

# Verify Dawnwire

Run Godot's headless import check and relevant headless tests before wrapping up any code or scene change.

## Quick Commands (Windows)

Use [tools/run_tests.ps1](../../../tools/run_tests.ps1), which auto-detects `godot` on `PATH` or falls back to `D:\Godot\Godot_v4.7.2-stable_win64_console.exe` and skips recorders (`_shot*`, `_gif*`, `_cam.gd`, `*sim`).

- **Import / parse check only:**
  ```powershell
  .\tools\run_tests.ps1 -ImportOnly
  ```
- **Specific tests (import runs first automatically):**
  ```powershell
  .\tools\run_tests.ps1 -Tests _cutscene_gestures,_knockdown
  ```
- **Match by subsystem name:**
  ```powershell
  .\tools\run_tests.ps1 -Match forest
  ```
- **Prologue / chapter progression suite:**
  ```powershell
  .\tools\run_tests.ps1 -Suite prologue
  ```
- **Full suite (with automatic 1x retry on known flaky tests):**
  ```powershell
  .\tools\run_tests.ps1 -Suite all -RetryFlaky
  ```

Pass `-SkipImport` when re-running a single test right after a clean import, and `-ShowOutput` to print failure lines even on large runs.

## Direct Commands (Linux / Custom Environments)

```bash
godot --path . --headless --import
godot --path . --headless --audio-driver Dummy --fixed-fps 60 -s tests/_<name>.gd
```

## Notes

- Every test prints `FAILS: n`, except `tests/_tut.gd`, which prints `Tutorial complete!`.
- `_camspeed`, `_camp`, and `_camp_talks` **are** tests; `_shot*`, `_gif*`, `_cam.gd`, and `*sim` are recorders/simulators.
- Known flaky under CPU load (pass on rerun): `_aidodge`, `_mage_moves`, `_monk_moves`, `_cutscene_limbs`, `_ragdoll_getup`, `_knockdown`, `_steer`.
