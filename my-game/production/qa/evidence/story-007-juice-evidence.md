# Story 007 — Juice: evidence

Captured 2026-12-02 with Godot 4.7.2 (Compatibility, `--fixed-fps 60`) by a throwaway capture script (deleted after use).

## Screenshots (`production/qa/evidence/story-007-juice/`)

- `multi_kill_combo_shake_puff.png` — one ball has killed 3 slimes in a line, after hitting (not killing) a golem: floating pixel "x2" and "x3" combo labels, blue pixel death-puff squares, white ball trail. The frame is mid-shake: the camera offset at capture was about (17, 6) px at amplitude 20 (cap 24), so the field sits off-centre against the fixed HUD. Score in HUD: 180 (10+60+110: points + multi-kill bonus).
- `hud_mute_restored.png` — second launch: the HUD speaker shows the muted icon (red X), restored from the save written by the first launch.

## Related story-006 screenshots (`production/qa/evidence/story-006-score-high-score/`)

- `hud_score.png` — two-row HUD: WALL hearts on top, SCORE 180 / WAVE 1 / speaker button below.
- `game_over_new_best.png` — game over, run 1: SCORE 180, WAVES 1, BEST 180, NEW BEST!. This run started from a deliberately corrupt save file, which loaded as best 0 without errors.
- `game_over_run2_best_kept.png` — game over, run 2 after a restart of the engine: SCORE 10, WAVES 0, BEST 180 (persisted), no NEW BEST.

## Sounds observed (printed by `Sfx.sound_played` during the capture)

Run 1: shot, bounce, hit, death, wall_damaged, wave_clear, card_pick, game_over. Run 2 (after unmuting): shot, death, game_over. Audibility, and the web first-gesture behaviour, were not checked by ear or in a browser.

Sign-off: pending (user)
