class_name GameConfig
extends Resource
## Tunable gameplay values for Sling Guard. Instance lives in assets/data/game_config.tres.
## Implements: design/game-brief.md (Controls, Hooks, Look and references, Goal & fail state),
## story-001-pull-and-shoot, story-002-wall-hp-game-over, story-003-lane-waves,
## story-004-enemy-types, story-005-upgrade-cards, story-006-score-high-score, story-007-juice,
## story-008-elements-and-hp (design/combat-v2.md §1–2), story-010-random-map-themes (§3), story-014-passives (§5).
## Defaults are sensible fallbacks; the .tres is the designer-facing source of truth.

@export_group("Field")
## Logical playfield size in pixels (portrait). Left/right edges are the bounce walls.
@export var field_size: Vector2 = Vector2(720.0, 1280.0)
## Run seed. Main's wave/card RNG uses it directly; the theme order and each stage's
## map use sub-seeds derived from it (StageSequence).
## 0 = a different random seed every run; any other value gives the same run every time.
@export var random_seed: int = 12345
## Width (px) of the stone bounce walls on the left and right edges; cannonballs
## bounce off their inner face.
@export var side_wall_width: float = 16.0

@export_group("Cannon")
## Cannon pivot position in field coordinates.
@export var cannon_position: Vector2 = Vector2(360.0, 1110.0)
## Distance from the pivot to the muzzle, where cannonballs spawn.
@export var cannon_barrel_length: float = 70.0
## Pulls shorter than this (pixels) do not fire.
@export var min_pull_distance: float = 60.0
## Pulls longer than this (pixels) are treated as full power.
@export var max_pull_distance: float = 280.0
## Cannonball speed (px/s) at the minimum valid pull.
@export var min_shot_speed: float = 500.0
## Cannonball speed (px/s) at full pull.
@export var max_shot_speed: float = 1500.0
## Seconds between shots; aiming still works during the cooldown.
@export var shot_cooldown: float = 0.5
## Aim line length (px, beyond the muzzle) at minimum pull.
@export var aim_line_min_length: float = 120.0
## Aim line length (px, beyond the muzzle) at full pull.
@export var aim_line_max_length: float = 360.0
## Balls fired per shot at the start of a run (DOUBLE SHOT adds more).
@export var balls_per_shot: int = 1
## Angle (degrees) between neighbouring balls of one multi-ball shot.
@export var multishot_spread_degrees: float = 8.0
## FAST RELOAD never brings the cooldown below this many seconds.
@export var shot_cooldown_min: float = 0.15
## Seconds a valid aim must be held before the cannon starts firing on its own
## (design/combat-v4.md §6); a quicker release fires one shot as before.
@export var hold_fire_delay: float = 0.35
## Cooldown factor for shots fired by holding (above 1 = a little slower than tapping).
@export var hold_fire_cooldown_scale: float = 1.2
## Seconds of holding a valid aim that fill the charge ring.
@export var charge_time: float = 1.5
## Charge ring radius around the cannon pivot (px).
@export var charge_ring_radius: float = 46.0
## How far the barrel kicks back on a shot (art pixels) and how long it takes to return (s).
@export var cannon_recoil_pixels: float = 3.0
@export var cannon_recoil_time: float = 0.12

@export_group("Cannonball")
## Collision/draw radius of the cannonball.
@export var ball_radius: float = 14.0
## The ball disappears when it would bounce more than this many times.
@export var max_bounces: int = 3
## BIG BALL never grows the radius beyond this (px).
@export var ball_radius_max: float = 40.0
## Base damage of a ball at the start of a run, before matchups (POWER adds a % of it).
@export var ball_damage: float = 10.0
## Element of the cannon's balls.
@export var ball_element: Element.Type = Element.Type.PHYSICAL

@export_group("Enemy")
## Seconds an enemy flashes after a hit that did not kill it.
@export var hit_flash_time: float = 0.15
## Colour multiplier while flashing (above 1 brightens the sprite).
@export var hit_flash_brightness: float = 2.5
## Every enemy's spawn HP (bosses too) is multiplied by this (design/combat-v4.md §4).
@export var enemy_hp_multiplier: float = 1.25
## Every enemy's wall damage, hero contact damage and shot/blast damage (bosses too) is
## multiplied by this (design/combat-v4.md §4). Wall damage stays whole: the fraction is
## rounded up with that chance per enemy, so the average is exact.
@export var enemy_damage_multiplier: float = 1.25
## Peak height (px) of a lobbed enemy shot's arc (catapult zombie's rock).
@export var enemy_lob_height: float = 120.0

@export_group("Combat")
## Damage multiplier when the element is the target's weakness.
@export var weak_multiplier: float = 2.0
## Damage multiplier when the target resists the element.
@export var resist_multiplier: float = 0.5
## Monster HP = EnemyData.base_hp × hp_growth^(wave − 1) (bosses: boss_hp_growth).
@export var hp_growth: float = 1.10
## Boss HP = EnemyData.base_hp × boss_hp_growth^(wave − 1) for types in boss_types, so a
## matched build kills a boss in a few weakness hits (design/combat-v2.md §9 balance pass).
## 0 = bosses use hp_growth.
@export var boss_hp_growth: float = 1.07
## Seconds between burn damage ticks.
@export var burn_tick_interval: float = 0.5
## Default burn: base FIRE damage per tick (respects matchups).
@export var burn_damage_per_tick: float = 2.0
## Default burn duration (s).
@export var burn_duration: float = 3.0
## Default slow: fraction of speed removed (0.4 = 40 % slower).
@export var slow_strength: float = 0.4
## Default slow duration (s).
@export var slow_duration: float = 2.0
## No slow removes more than this fraction of speed.
@export var slow_max: float = 0.8
## How strongly a burning/slowed enemy is tinted with the element colour (0..1).
@export var status_tint_strength: float = 0.45
## How strongly a frozen cannon is tinted with the FROST colour (0..1).
@export var cannon_freeze_tint_strength: float = 0.6
## Seconds a shaman's heal pulse ring takes to grow to the heal radius and fade.
@export var heal_pulse_duration: float = 0.6
## Cartoon impact ring (Shockwave, design/combat-v6-skill-trees.md §5): seconds it lasts.
@export var shockwave_duration: float = 0.38
## Ring line width (px) at its start; it thins as it fades.
@export var shockwave_width: float = 12.0
## Dust puffs thrown out with the ring.
@export var shockwave_puffs: int = 6
## Ring radius (px) of a barrel or splash explosion at vfx scale 1.
@export var shockwave_explosion_radius: float = 70.0
## Pixel squares in a heal pulse ring.
@export var heal_pulse_dot_count: int = 20
## Side (art pixels) of one heal pulse square.
@export var heal_pulse_dot_pixels: float = 2.0

@export_group("Waves")
## Enemy types in the random wave mix (each has its own first_wave and weight).
@export var enemy_types: Array[EnemyData] = []
## Bosses in rotation order: the k-th boss wave (k = wave / boss_wave_interval, from 1)
## brings boss_types[(k - 1) % size]. Empty = no bosses.
@export var boss_types: Array[EnemyData] = []
## A boss arrives on every wave divisible by this (0 = never).
@export var boss_wave_interval: int = 5
## Boss waves bring floor(regular count * this) escorts besides the boss.
@export var boss_wave_escort_ratio: float = 0.5
## Seconds after the boss before its escorts start spawning.
@export var boss_escort_delay: float = 3.0
## Hand-set enemy counts for the first waves (index 0 = wave 1); later waves use the formula.
@export var opening_enemy_counts: PackedInt32Array = PackedInt32Array([1, 3])
## Paths used by the first waves (index 0 = wave 1); later waves use every path of the map.
@export var opening_path_counts: PackedInt32Array = PackedInt32Array([1, 2])
## count(n) = min(wave_count_base + floor(wave_count_growth * (n - 1)), wave_count_max).
@export var wave_count_base: int = 1
## Extra enemies per wave (see wave_count_base).
@export var wave_count_growth: float = 1.5
## Upper limit for the enemy count of one wave.
@export var wave_count_max: int = 24
## Speed multiplier gained per wave: min(1 + growth * (n - 1), max).
@export var wave_speed_growth: float = 0.05
## Upper limit for the wave speed multiplier.
@export var wave_speed_scale_max: float = 1.8
## Seconds between spawns in wave 1.
@export var spawn_interval: float = 1.4
## Seconds the spawn interval shrinks per wave.
@export var spawn_interval_decay: float = 0.05
## Shortest spawn interval.
@export var spawn_interval_min: float = 0.6
## Seconds of rest between a cleared wave and the next.
@export var wave_pause: float = 2.0
## Enemies spawn this many px above the top edge (beyond their radius).
@export var spawn_margin: float = 20.0

@export_group("Castle Wall")
## Y of the castle wall's top edge; an enemy whose bottom (y + radius) reaches it hits the wall.
@export var wall_line_y: float = 1000.0
## Wall HP at the start of a run.
@export var wall_max_health: int = 10
## Seconds after game over before the RETRY / ARMORY buttons take taps (stops a frantic tap
## leaving the result screen instantly).
@export var game_over_restart_delay: float = 0.5

@export_group("Upgrades")
## Upgrade cards that can be offered after a cleared wave. Empty = no card picker
## (the waves then follow each other after wave_pause).
@export var upgrades: Array[UpgradeData] = []
## Cards offered after each cleared wave (all different).
@export var upgrade_choice_count: int = 3
## Seconds the cards ignore taps after appearing, so the tap or drag release that
## cleared the wave cannot pick a card by accident.
@export var upgrade_pick_delay: float = 0.5

@export_group("Passives")
## Most different passives owned at once; when full, only owned passives are offered
## (to level them up). design/combat-v2.md §5, story-014-passives.
@export var max_passives: int = 4
## CRITICAL passive: damage multiplier of a critical hit.
@export var crit_multiplier: float = 2.0

@export_group("Active Skills")
## Every active skill (design/combat-v2.md §6, story-015-active-skills); story 016
## unlocks and picks them in the armory.
@export var active_skills: Array[ActiveSkillData] = []
## Loadout of a fresh save (and the fallback for a saved one that no longer fits):
## the skill bar's skills, left button first. The player picks his own in the armory.
@export var active_loadout: Array[ActiveSkillData] = []
## Active skills taken into a run; the armory's START needs exactly this many picked.
@export var loadout_size: int = 2

@export_group("Armory")
## Permanent upgrades and one-time unlocks sold in the armory, in display order
## (design/combat-v2.md §7, story-016-gold-armory). Sub-weapons, actives and passives
## that no UNLOCK item names are unlocked from the start.
@export var armory_items: Array[ArmoryItemData] = []
## Main weapons the player picks from at run start, the free default first
## (design/combat-v5-constellation.md §1). Locked ones have an UNLOCK item in armory_items.
@export var main_weapons: Array[MainWeaponData] = []
## Seconds a kill's coin takes to fly from the monster to the HUD gold counter.
@export var coin_fly_time: float = 0.5

@export_group("Sub-weapons")
## Wall slots at the start of a run; one more per cleared stage up to max_sub_slots
## (design/combat-v3.md §3, story-020-sub-weapon-slots-levels).
@export var sub_slots_start: int = 2
## Most wall slots a run can reach.
@export var max_sub_slots: int = 6
## Height of the slot centres on the wall battlement (px).
@export var sub_slot_y: float = 1032.0
## Slot zone: from this x (px) on the left (and as far from the right edge) to the cannon gap.
@export var sub_slot_edge_x: float = 40.0
## Half-width (px) kept free around the cannon in the middle; the slots split into
## a left and a right zone (left gets the odd one) and spread evenly in each.
@export var sub_slot_cannon_gap: float = 48.0
## TP to put a sub-weapon on a free slot from the service screen.
@export var sub_equip_cost: int = 1
## TP to raise a sub-weapon from level L to L+1 = min(base + floor((L - 1) / step), max).
@export var sub_level_cost_base: int = 1
## Levels per +1 TP of sub-weapon level cost.
@export var sub_level_cost_step: int = 3
## Highest sub-weapon level cost (TP). Past max_level, endless ranks use the tech_endless_* costs.
@export var sub_level_cost_max: int = 4
## How fast a turret turns toward its target (degrees per second).
@export var sub_weapon_turn_speed: float = 540.0
## A turret fires only when it points within this many degrees of its target.
@export var sub_weapon_aim_tolerance_degrees: float = 12.0
## Seconds a turret shows its firing pose after an attack.
@export var sub_weapon_fire_pose_time: float = 0.12
## Hit radius of a sub-weapon bolt (px).
@export var sub_bolt_radius: float = 6.0
## Flame particles per flamethrower tick.
@export var flame_particle_count: int = 7
## Seconds a flame particle lives (it reaches the cone's range at the end).
@export var flame_particle_time: float = 0.3
## Slowest flame particle as a fraction of the fastest (spread along the cone).
@export var flame_particle_min_speed: float = 0.55
## Flame particles start up to this fraction of their path out, so a puff fills the cone at once.
@export var flame_particle_start_spread: float = 0.5

@export_group("Tech")
## The four main-weapon skill trees (design/combat-v6-skill-trees.md §2; the field
## keeps its v5 name). Written by tools/data/make_skill_trees.py.
@export var constellation: ConstellationData
## TP that must be spent in the tree before each tier opens (BASIC..ULTIMATE).
@export var tree_tier_points: Array[int] = [0, 4, 9, 15, 22]
## Resonance: crystal beam damage factor for the seconds after a hero skill cast.
@export var resonance_damage_factor: float = 1.5
## Gold to reset the tree at the service screen (all spent TP come back; v6 §3).
@export var tree_reset_cost: int = 100
## Frost Barrage: frost crossbow damage factor on slowed enemies.
@export var frost_barrage_shatter: float = 1.5
## Lightning Rod: seconds between a marked enemy's tesla arcs.
@export var lightning_rod_interval: float = 1.0
## Bulwark: px above the wall line its strike-back reaches, and its damage (× main damage).
@export var bulwark_reach: float = 220.0
@export var bulwark_damage_scale: float = 2.0
## Tech points for clearing a regular wave.
@export var tech_points_per_wave: int = 2
## Tech points for clearing a boss wave (instead of tech_points_per_wave).
@export var tech_points_per_boss_wave: int = 3
## Sub-weapon endless ranks (design/combat-v3.md §1): a maxed sub-weapon keeps taking
## ranks; each rank raises its damage by this fraction (0.03 = +3 %).
@export var tech_endless_rank_bonus: float = 0.03
## Endless rank cost = min(base + floor(rank / step), max) TP, rank = ranks already bought.
@export var tech_endless_cost_base: int = 1
## Ranks per +1 TP of endless rank cost.
@export var tech_endless_cost_step: int = 3
## Highest endless rank cost (TP).
@export var tech_endless_cost_max: int = 5
## Multiplies every monster's kill gold (EnemyData.gold) on top of the Midas and armory
## bonuses; one knob for the whole gold income (2026-12-05: 2.0).
@export var kill_gold_scale: float = 1.0
## Gold given per TP exchanged on the TECH / service screen (added to the run's gold, banked at the end).
@export var tp_gold_rate: int = 15
## Seconds the tree screen ignores taps after it opens.
@export var tech_input_delay: float = 0.4
## Seconds a monster keeps burning after it leaves an Inferno fire patch (refreshed while inside).
@export var fire_patch_burn_linger: float = 0.5
## Screen pixels per pixelfx pixel for the Blast splash explosion.
@export var tech_splash_vfx_scale: float = 1.0
## Seconds a SHOCK arc (Chain, Storm) stays visible.
@export var arc_effect_time: float = 0.18
## How strongly a frozen enemy is tinted with the FROST colour (0..1).
@export var freeze_tint_strength: float = 0.8

@export_group("Look")
## Screen pixels per art pixel. Keep it a whole number so pixels stay square and crisp.
@export var pixel_scale: float = 4.0

@export_group("Stages")
## Stage themes; their order is shuffled per run (each boss wave ends a stage).
@export var stage_themes: Array[StageTheme] = []
## Seconds the "STAGE n · THEME" banner stays fully visible.
@export var stage_banner_time: float = 1.6
## Seconds the stage banner takes to fade out afterwards.
@export var stage_banner_fade_time: float = 0.5

@export_group("Monster Movement")
## Story 021 (design/combat-v3.md §4): monsters steer freely toward the wall (see Enemy).
## Largest wander angle (degrees) off straight down.
@export var monster_wander_max_degrees: float = 35.0
## How fast (degrees/s) the wander angle turns toward its target.
@export var monster_wander_turn_rate_degrees: float = 50.0
## Shortest time (s) before a new wander target is rolled.
@export var monster_wander_change_min: float = 0.8
## Longest time (s) before a new wander target is rolled.
@export var monster_wander_change_max: float = 2.2
## How fast the heading turns toward the desired direction (fraction per second, x delta).
@export var monster_steer_rate: float = 5.0
## Least downward share (0..1) of the heading: monsters always make progress.
@export var monster_min_forward: float = 0.3
## Extra clearance (px) at which solid terrain and side walls start pushing a monster away.
@export var monster_avoid_margin: float = 36.0
## Weight of the solid-terrain push in the steering sum.
@export var monster_avoid_weight: float = 2.5
## Monsters closer than this x their radii sum push each other apart.
@export var monster_separation_range: float = 1.3
## Weight of the push between monsters in the steering sum.
@export var monster_separation_weight: float = 1.0
## Share (0..1) of an overlap between two monsters resolved per frame.
@export var monster_overlap_push: float = 0.3
## Random sideways offset (px, either side) of a spawn around its lane start.
@export var monster_spawn_x_jitter: float = 50.0

@export_group("Map")
## Draw the generated lanes as trails (off since story 021: monsters roam freely;
## the lanes only spread spawn points and keep solid terrain out of open corridors).
@export var map_draw_trails: bool = false
## Fewest monster paths per stage map.
@export var map_path_count_min: int = 2
## Most monster paths per stage map.
@export var map_path_count_max: int = 4
## Control rows of a path between the top and the clear zone (more = more bends).
@export var map_control_rows: int = 6
## Largest sideways wander (px) of a control point off the start-to-end line.
@export var map_path_wander: float = 130.0
## Least horizontal distance (px) between neighbouring paths at any height.
@export var map_path_min_spacing: float = 110.0
## Trail width (px); also the on-path test width used for terrain placement.
@export var map_path_width: float = 60.0
## Extra gap (px) between a path's edge and the side walls.
@export var map_edge_margin: float = 12.0
## Paths start this many px above the top edge.
@export var map_path_overscan: float = 140.0
## Height (px) of the zone above the wall line kept clear: paths run straight down
## in it and nothing is placed there.
@export var map_wall_clear_zone: float = 140.0
## No path comes closer than this (px, plus half the trail width) to the cannon pivot.
@export var map_cannon_clear_radius: float = 130.0
## Polyline samples per control-row span (smoothness of the curves).
@export var map_path_samples_per_segment: int = 12
## Layouts tried per stage before the last one is kept regardless of the spacing rules.
@export var map_generation_attempts: int = 24
## Side (art pixels) of one trail tile (the path mask grid).
@export var map_path_tile_pixels: int = 8
## Side (art pixels) of one ground tile.
@export var map_ground_tile_pixels: int = 16
## Clearance (px) kept between decorations and the walls and paths.
@export var map_decoration_margin: float = 24.0
## Tries per decoration to find a free spot before giving up on it.
@export var map_decoration_attempts: int = 8

@export_group("Terrain")
## Terrain feature types a stage can place (weighted per theme by StageTheme.terrain_weights).
@export var terrain_types: Array[TerrainData] = []
## Fewest features placed per stage (fewer only when no free spot is found).
@export var terrain_count_min: int = 4
## Most features placed per stage.
@export var terrain_count_max: int = 9
## Gap (px) kept between the edges of any two features.
@export var terrain_min_spacing: float = 24.0
## Gap (px) between a feature's edge and the side walls.
@export var terrain_edge_margin: float = 12.0
## Features keep their top edge at least this far (px) below the top of the field.
@export var terrain_top_margin: float = 60.0
## Extra gap (px) between a solid feature's edge and a path's trail edge.
@export var terrain_path_margin: float = 8.0
## Random spots tried per feature before it is skipped.
@export var terrain_placement_attempts: int = 40
## Living terrain (story-022, design/combat-v3.md §5): seconds between new features during a wave (0 = off).
@export var terrain_spawn_interval: float = 8.0
## Seconds a living feature stays before it expires (the stage's own terrain is permanent).
@export var terrain_lifetime: float = 20.0
## Seconds a feature blinks after appearing and before expiring.
@export var terrain_blink_time: float = 1.5
## Seconds of one blink (on, then off).
@export var terrain_blink_period: float = 0.25
## Draw alpha of a blinking feature in the off half of the period.
@export var terrain_blink_alpha: float = 0.3
## Painted AREA patches (water, ice, lava, bog): disc radius per cell, as a share of the
## cell side (0.72 just covers the gap between four cells, so blobs have no holes).
@export var area_cell_round: float = 0.72
## Extra gap (px) kept between a new living feature and any monster.
@export var terrain_spawn_monster_margin: float = 16.0
## Lodged balls (story-023, design/combat-v3.md §6): a boulder holding this many glows and can be tapped.
@export var lodge_release_min: int = 3
## A ball reflecting off the same boulder lodge_stall_contacts times, each within this many s, lodges.
@export var lodge_contact_window: float = 0.3
## Reflections off one boulder in quick succession that count as stalled.
@export var lodge_stall_contacts: int = 3
## A ball whose last allowed bounce would be on a boulder lodges there instead of vanishing.
@export var lodge_on_last_bounce: bool = true
## How deep (share of the ball radius) a lodged ball sits in the boulder's surface.
@export var lodge_sink: float = 0.5
## A tap this many px outside a glowing boulder's radius still releases it.
@export var lodge_tap_margin: float = 16.0
## A press that moves more than this (px) before release is an aim, not a boulder tap.
@export var lodge_tap_max_drag: float = 24.0
## Glow colour of a boulder ready to release.
@export var lodge_glow_color: Color = Color(1.0, 0.84, 0.43, 0.85)
## Extra glow radius (art pixels) at the pulse peak.
@export var lodge_glow_pixels: float = 4.0
## Seconds of one glow pulse.
@export var lodge_glow_period: float = 0.7
## pixelfx effect played where a barrel explodes (null plays none).
## Re-render with `bash tools/pixelfx-export.sh explosions/barrel-explosion barrel_explosion`.
@export var explosion_vfx: SpriteFrames = null
## Screen pixels per pixelfx pixel for the explosion (whole numbers keep pixels square).
@export var explosion_vfx_scale: float = 2.0
## Offset (px) from the barrel's centre to the explosion's pivot (its ground line).
@export var explosion_vfx_offset: Vector2 = Vector2(0.0, 24.0)
## First frame played: the sheet opens with an intact barrel fizzing, which the map already removed.
@export var explosion_vfx_start_frame: int = 30
## Shake amplitude (px) of a barrel explosion.
@export var shake_explosion_strength: float = 12.0
## Seconds a barrel explosion shake lasts.
@export var shake_explosion_duration: float = 0.35
## How far (0..1) a non-physical cannonball's sprite and trail tint toward its element colour.
@export var ball_element_tint_strength: float = 0.7

@export_group("Score")
## Kill points come from each EnemyData.points. On top of that, the k-th kill
## (k >= 2) made by one cannonball adds multi_kill_bonus * (k - 1) points.
@export var multi_kill_bonus: int = 50
## File holding the best score, the mute setting, the banked gold and the armory state. user:// is the app data
## folder on desktop and browser storage (IndexedDB) on web.
@export var save_path: String = "user://sling_guard_save.json"

@export_group("Screen Shake")
## Shake amplitude (px) when a ball damages or kills an enemy.
@export var shake_hit_strength: float = 6.0
## Seconds a hit shake lasts (it fades out linearly).
@export var shake_hit_duration: float = 0.15
## Extra amplitude (px) per kill beyond the first by the same ball (multi-kill).
@export var shake_multi_kill_strength: float = 5.0
## Seconds a multi-kill shake lasts.
@export var shake_multi_kill_duration: float = 0.3
## Shake amplitude (px) when an enemy reaches the castle wall.
@export var shake_wall_strength: float = 10.0
## Seconds a wall shake lasts.
@export var shake_wall_duration: float = 0.25
## Stacked shakes never exceed this amplitude (px).
@export var shake_max_strength: float = 24.0

@export_group("Effects")
## Pixel squares in an enemy's death puff.
@export var puff_particle_count: int = 10
## Slowest starting speed (px/s) of a puff square.
@export var puff_speed_min: float = 120.0
## Fastest starting speed (px/s) of a puff square.
@export var puff_speed_max: float = 340.0
## Seconds a death puff lasts.
@export var puff_lifetime: float = 0.4
## How fast puff squares slow down (fraction of speed lost per second, 0..).
@export var puff_drag: float = 4.0
## Starting side of a puff square in art pixels (shrinks to 1 as it fades).
@export var puff_pixel_size: float = 3.0
## Seconds the multi-kill "x2"/"x3" label stays up.
@export var combo_label_lifetime: float = 0.8
## Speed (px/s) at which the combo label floats up.
@export var combo_label_rise_speed: float = 90.0
## Screen pixels per glyph pixel of the combo label (glyphs are 3x5).
@export var combo_label_pixel_size: float = 8.0
## pixelfx death effect played where an enemy dies (SpriteFrames from addons/pixelfx_importer);
## null plays none. Re-render with `bash tools/pixelfx-export.sh spawn/poof`.
@export var death_vfx: SpriteFrames = null
## Screen pixels per pixelfx pixel for the death effect (whole numbers keep pixels square).
@export var death_vfx_scale: float = 2.0
## Offset (px) from the enemy's centre to the effect's pivot (pixelfx pivots sit at the feet).
@export var death_vfx_offset: Vector2 = Vector2(0.0, 24.0)

## Seconds a floating damage number stays up.
@export var damage_number_lifetime: float = 0.7
## Speed (px/s) at which damage numbers float up.
@export var damage_number_rise_speed: float = 80.0
## Random horizontal offset (px, either side) so stacked numbers stay readable.
@export var damage_number_spread: float = 16.0
## Distance (px) above the enemy's top (centre - radius) where a damage number appears.
@export var damage_number_offset_y: float = 4.0
## Screen pixels per glyph pixel: neutral hits.
@export var damage_number_pixel_size: float = 5.0
## Screen pixels per glyph pixel: weakness hits (bigger, with "!").
@export var damage_number_weak_pixel_size: float = 7.0
## Screen pixels per glyph pixel: resisted hits (smaller).
@export var damage_number_resist_pixel_size: float = 4.0
## Damage number colour: neutral hits (palette white).
@export var damage_number_color: Color = Color8(244, 244, 244)
## Damage number colour: weakness hits (palette yellow).
@export var damage_number_weak_color: Color = Color8(255, 214, 110)
## Damage number colour: resisted hits (palette light stone).
@export var damage_number_resist_color: Color = Color8(160, 172, 190)
## Screen pixels per glyph pixel: critical hits (CRITICAL passive).
@export var damage_number_crit_pixel_size: float = 8.0
## Screen pixels per glyph pixel of the "CRIT" tag drawn above a critical hit's number.
@export var damage_number_crit_label_pixel_size: float = 4.0
## Damage number colour: critical hits (palette lava orange).
@export var damage_number_crit_color: Color = Color8(240, 124, 44)

@export_group("Audio")
## Sound effect per name (see the Sfx constants); a missing name plays nothing.
@export var sfx_streams: Dictionary[StringName, AudioStream] = {}
## Volume (dB) per sound name; names not listed play at 0 dB.
@export var sfx_volume_db: Dictionary[StringName, float] = {}
## AudioStreamPlayers in the sound pool (most sounds that can overlap).
@export var sfx_player_count: int = 8

@export_group("Shop Items")
## Shop items in shop and item-bar order (assets/data/items/; design/combat-v4.md §3,
## story-029-shop-items).
@export var shop_items: Array[ItemData] = []
## Most of each shop item a player can own (the buy button stops there).
@export var item_max_stack: int = 3

@export_group("Heroes")
## Hero types in display order (assets/data/heroes/); hired through armory UNLOCK items
## whose unlock_id is the hero id (design/combat-v3.md §7, story-024-heroes).
@export var heroes: Array[HeroData] = []
## Deploy slots in stage 1.
@export var hero_slots_start: int = 2
## One more deploy slot every this many stages.
@export var hero_slots_every: int = 2
## Most deploy slots.
@export var hero_slots_max: int = 4
## Hero post behaviour (design/combat-v6-skill-trees.md §4): a hero fights enemies within
## hero_engage_radius px of its post and walks back past hero_leash px.
@export var hero_engage_radius: float = 230.0
@export var hero_leash: float = 320.0
## Below this HP share a hero falls back to heal; it fights again at hero_return_share.
@export var hero_retreat_share: float = 0.3
@export var hero_return_share: float = 0.6
## Px behind its post (down, towards the wall) a retreating hero stands.
@export var hero_retreat_offset: float = 110.0
## Max HP share healed per second while not fighting.
@export var hero_idle_regen: float = 0.03
## A held enemy hits its hero for this × its wall damage per second.
@export var hero_block_damage: float = 2.5
## Hero damage factors against a strong and a weak enemy trait.
@export var hero_strong_factor: float = 1.5
@export var hero_weak_factor: float = 0.6
## Highest hero level bought with TP in a run.
@export var hero_max_level: int = 10
## TP price of level 2; +1 every hero_level_cost_step levels, at most hero_level_cost_max.
@export var hero_level_cost_base: int = 1
## Levels per +1 TP of the level price.
@export var hero_level_cost_step: int = 3
## Highest TP price of a hero level.
@export var hero_level_cost_max: int = 4
## Highest skill level bought with TP in a run (0 = skill not learned).
@export var hero_skill_max_level: int = 5
## TP price of skill level 1; +1 every hero_skill_cost_step levels, at most hero_skill_cost_max.
@export var hero_skill_cost_base: int = 2
## Skill levels per +1 TP of the skill price.
@export var hero_skill_cost_step: int = 2
## Highest TP price of a skill level.
@export var hero_skill_cost_max: int = 5
## Unused since v4 (design/combat-v4.md §1: a hero at 0 energy dies and must be hired
## again; there is no timed revive). Kept so older config files still load.
@export var hero_revive_time: float = 10.0
## Fraction of max energy a deployed living hero heals when a stage is cleared
## (design/combat-v4.md §1, story-027-hero-energy).
@export var hero_stage_heal: float = 0.25
## Speed (px/s) of a hero's dash to the tapped point of its manual skill
## (design/combat-v4.md §2, story-028-hero-skill-control).
@export var hero_dash_speed: float = 900.0
## Height (px) of the heroes' first posts (spread evenly across the field; the player moves them).
@export var hero_post_y: float = 880.0
## Seconds between target searches (the nearest monster in sight).
@export var hero_retarget_interval: float = 0.25
## HP a hero loses per second per point of a touching monster's wall damage.
@export var hero_contact_damage_scale: float = 1.5
## Seconds the ranger's arrow streak stays visible.
@export var hero_streak_time: float = 0.12
## Width (px) of the HP bar above a hero.
@export var hero_bar_width: float = 48.0
## Monster body motion (enemy.gd _draw): steps per s, hop height and float height (art px)
## and sway (radians). Flying monsters float instead of hopping.
@export var monster_anim_step_rate: float = 2.4
@export var monster_anim_hop: float = 1.3
@export var monster_anim_float: float = 1.5
@export var monster_anim_sway: float = 0.07
## Share of the hop and sway kept for monsters drawn with walk frames (the frames move).
@export var monster_anim_framed_motion: float = 0.3
## Hero body motion (code-driven, one picture per hero; hero.gd _draw). Idle breathing: cycles
## per s and squash share.
@export var hero_anim_breath_rate: float = 0.7
@export var hero_anim_breath_amount: float = 0.035
## Walking: steps per s, hop height (px) and sway (radians).
@export var hero_anim_step_rate: float = 2.6
@export var hero_anim_hop: float = 7.0
@export var hero_anim_sway: float = 0.09
## Share of the walk hop and sway kept for heroes drawn with walk frames (the frames move).
@export var hero_anim_framed_motion: float = 0.35
## Attack: seconds, lunge toward the target (px) and lean (radians).
@export var hero_anim_attack_time: float = 0.24
@export var hero_anim_lunge: float = 16.0
@export var hero_anim_lean: float = 0.3
## Hit: white flash seconds, at most one flash per hurt_gap s, knock-back (px).
@export var hero_anim_hurt_time: float = 0.12
@export var hero_anim_hurt_gap: float = 0.45
@export var hero_anim_knock: float = 5.0
## Skill landing: seconds, jump height (px) and extra size at the top of the jump.
@export var hero_anim_cast_time: float = 0.5
@export var hero_anim_jump: float = 42.0
@export var hero_anim_cast_grow: float = 0.3
## Death: seconds it takes to topple over and fade.
@export var hero_anim_death_time: float = 0.8

@export_group("Element Effects")
## pixelfx hit effect per element, indexed by Element.Type (FIRE, FROST, SHOCK, PHYSICAL);
## null plays none (design/combat-v3.md §9, story-026-feel-fx-music).
@export var element_hit_vfx: Array[SpriteFrames] = []
## pixelfx kill effect per element of the killing blow (same order); null falls back to death_vfx.
@export var element_kill_vfx: Array[SpriteFrames] = []
## Screen pixels per effect pixel of the hit effects.
@export var element_hit_vfx_scale: float = 2.0
## Offset (px) from the monster's centre to a hit effect's pivot.
@export var element_hit_vfx_offset: Vector2 = Vector2(0.0, 8.0)
## Most pixelfx effects alive at once; new hit effects are skipped above it (kills still play
## up to vfx_kill_max_live) so a crowded screen stays smooth on phones.
@export var vfx_hit_max_live: int = 14
## Most pixelfx effects alive at once before kill effects are skipped too.
@export var vfx_kill_max_live: int = 28
## Seconds between two hit effects on the same monster.
@export var vfx_hit_cooldown: float = 0.15

@export_group("Music")
## Looping background music per stage theme id (generated by tools/audio/make_music.py).
@export var music_streams: Dictionary[StringName, AudioStream] = {}
## Music volume (dB).
@export var music_volume_db: float = -14.0
## Seconds the music fades between two themes.
@export var music_fade_time: float = 0.8
