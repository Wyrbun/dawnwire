---
name: review-diff
description: >-
  Perform Dawnwire's fresh-eyes code review on git diff or recent commits,
  fixing clear errors directly and recording results in docs/HANDOFF.md and
  docs/CHANGELOG.md. Use when reviewing Gemini's changes or checking a branch
  before commit/PR.
---

# Dawnwire Code Review & Direct Fix

Fresh-eyes review workflow for Dawnwire's multi-AI setup (Gemini implements features; Claude reviews and fixes clear errors directly).

## Steps

1. **Inspect the diff and recent history:**
   ```powershell
   git --no-pager log --oneline -5
   git --no-pager status --short
   git --no-pager diff
   ```
   *(If changes were already committed, inspect `git --no-pager show --stat HEAD` and `git --no-pager diff HEAD~1..HEAD`.)*

2. **Check for real issues (skip cosmetic refactors):**
   - **Strict GDScript typing (warnings as errors):** no `:=` on `Variant` expressions (`.get()`, `get_meta()`, untyped dict/array lookups, untyped `for` loop vars), no unused vars/params, no shadowed node properties (`ready`, `visible`).
   - **Logic bugs & edge cases:** null/freed nodes after `await` (`is_instance_valid`), off-by-one/bounds errors, fallback mismatches (`FieldRoom.entry()` vs `get_node_or_null()`), knockdown/ragdoll overrides.
   - **Technical invariants:** verify all applicable invariants in `AGENTS.md` (weapon grip `_hold_steady()`, `refresh_joints()`, floor overlay heights `<= 0.028 m` / `0.052–0.096 m`, platform arena filters/drops, held-pose `anim.extra` restoration, `_pit_curb()`, Inns as Save Stations).
   - **Pronouns & world rules:** Wyr = *they/them*, Estar = *she/her*, Geldarian Kingdom, animal NPCs, in-world secondary NPC lines.

3. **Decide fix vs. ask:**
   - **Fix directly:** parse/typing errors, warnings, clear bugs, missing guards, test bugs, and doc/comment errors.
   - **Ask Thiago first:** larger design, gameplay, or story changes where multiple directions are reasonable.

4. **Verify after edits:**
   - Run `.\tools\run_tests.ps1 -Tests <affected_tests>` (or `-Suite prologue` / `-Match <area>`).
   - Confirm `--headless --import` exits cleanly with zero errors/warnings.

5. **Record everything (never auto-commit):**
   - Update `docs/HANDOFF.md` with what was verified and fixed (and update `AGENTS.md` if a rule/invariant changed).
   - Add a dated `(DD Mon)` entry at the top of `docs/CHANGELOG.md`.
   - Give Thiago a short commit summary for GitHub Desktop.
