class_name FieldFight
extends RefCounted
## A fight that starts on the field, in the room where the party met the
## enemy: what the battle needs to set it up (the room, where everyone
## stood, how it started, the exits), and, once it's over, how it went.
## Positions are the room's own coordinates (the field's).

const AMBUSH := "ambush"
const NORMAL := "normal"
const CAUGHT := "caught"

## The room (its scene), and the part of its floor the fight uses.
var room_path := ""
var area := Rect2(-7, -5, 14, 10)
## Open-area circular arena (overrides the fixed rectangle when true).
var circular := false
var circle_center := Vector3.ZERO
var circle_radius := 0.0
## Elevated platform-shaped rectangular arena (snaps to platform bounds).
var platform_y := 0.0
var platform_escape := false
var platform_lethal := false
## Number of timed parries Wyr landed during this battle (for Aurora's field remark).
var wyr_parries := 0
## Round obstacles inside the area: [[position, radius], ...].
var obstacles: Array = []
## Party: [{scene, pos, facing, hp (-1 full)}], the leader first.
var party: Array = []
## Enemies: [{scene, pos, facing, name}] (name: its node in the room).
var enemies: Array = []
## AMBUSH, NORMAL or CAUGHT; for CAUGHT, which enemy (index) touched.
var how := NORMAL
var catcher := -1
var pouch := {}
## Exits to escape by: [{pos, inside, facing, label}] (inside: where the
## party stands after escaping, just in from the doorway).
var exits: Array = []
var can_escape := true
## The soldiers can't be steered (never in the Prologue: Wyr only).
var lock_steering := true
## A boss fight (its own music).
var boss := false
## Aurora is on Wyr's shield (the Prologue): before that, no areas on the
## ground and a plain Command Bar showing only your own turn.
var aurora := true
## A set fight with its own rules ("hunters": the treasure hunters).
var kind := ""
## Albert and Merlowe hold back (they don't attack).
var allies_hold := false
## Enemies may also carry: "display" (their name), "always_miss" (every
## attack misses), "keep_away" (metres they keep from the party),
## "cannot_fall" (never below 1 HP), "one_skill" (only their first skill).
## The field camera's angle when it started (the fight starts from it).
var camera_yaw := 0.0
var camera_pitch := 40.0

## Result, set by the battle: "victory", "defeat" or "escaped".
var outcome := ""
## HP of each party member afterwards (same order as party).
var party_hp: Array = []
## Names of the enemies beaten.
var beaten: Array = []
## Escaped: which exit.
var exit_index := -1
## Escaped through an open-area ring: spot just outside the boundary.
var has_escape_pos := false
var escape_pos := Vector3.ZERO
var escape_facing := 0.0
## The leader's position at the end (room coordinates).
var leader_pos := Vector3.ZERO
## Everyone's position at the end (room coordinates), the leader first.
var party_pos: Array = []
var leader_facing := 0.0
## Victory: experience and items found.
var experience := 0
var drops: Array = []
## The treasure hunters' fight: how it ended ("none": nobody hit them,
## "small": one small hit, "big": too much).
var hunters_result := ""
## What losing does (bosses: losing isn't always the end; Thiago, 23 Nov).
## "": the usual (the defeat panel, back to the last save point).
## "retry": the screen goes black, `defeat_lines` are said (in
## `defeat_voice`, no name shown), and the same fight starts over (the
## pouch as it was). More kinds to come: going on with a different result,
## or a new, near-hopeless scenario (which can still end in a real Game
## Over).
var defeat := ""
var defeat_lines: Array = []
var defeat_voice := "default"
