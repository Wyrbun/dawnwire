class_name MoveAnims
extends RefCounted
## One animation per party attack and Art, played by FigureAnim on every
## hit. A sequence is a list of key poses over time:
##
##   {"len": seconds, "impact": seconds the blow lands, "keys": [[t, pose], ...],
##    "trail": true (weapon trail), "ghost": true (afterimages),
##    "build": pose (optional: the coiled pose held while a long block
##    builds up to the hit; otherwise the first key)}
##
## A pose holds joint turns in degrees (Head, ArmL, ArmR, LegL, LegR, Tail,
## and WeapR / WeapL: a held weapon turned at the wrist),
## "lean" (the whole body's turn), "step" (the body moved, metres, -Z is
## forward) and "dash" (0-1: that share of the way to the target, for
## dashes; it comes back by the end). Arms and legs: negative X swings them
## forward and up; Head and lean: positive X tips forward. Lean Y spins (a
## full -360 is a spin that ends facing forward). The sequence starts from
## the pose the fighter was in and ends at rest.
##
## A move with several hits can give one sequence per hit: {"hits": [seq,
## seq, ...]} (the last one repeats). Moves without an entry use the class's
## basic swing (FigureAnim._attack_poses).

const DATA := {
	"monk": {
		# Thiago (30 Nov): kung fu stances and kicks, a boxer's punches; elbows
		# and knees bend. Three punches: a jab, a cross, a left hook.
		"Punch": {"hits": [
			{"len": 0.22, "impact": 0.08, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}, "keys": [
				[0.04, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
				[0.08, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, -0.12), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(4, -32, 0), "ArmL": Vector3(-60, -60, -60), "ForearmL": Vector3(0, 0, 0)}],
				[0.136, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, -0.12), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(4, -32, 0), "ArmL": Vector3(-60, -60, -60), "ForearmL": Vector3(0, 0, 0)}],
				[0.185, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
			{"len": 0.22, "impact": 0.08, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}, "keys": [
				[0.04, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
				[0.08, {"LegL": Vector3(-30, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(25, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, -0.18), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(6, 30, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
				[0.136, {"LegL": Vector3(-30, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(25, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, -0.18), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(6, 30, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
				[0.185, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
			{"len": 0.3, "impact": 0.08, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, 10, 0)}, "keys": [
				[0.04, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, 10, 0)}],
				[0.08, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, -0.12), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(4, -42, 0), "ArmL": Vector3(-40, -45, -110), "ForearmL": Vector3(-90, 0, 0)}],
				[0.168, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, -0.12), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(4, -42, 0), "ArmL": Vector3(-40, -45, -110), "ForearmL": Vector3(-90, 0, 0)}],
				[0.245, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
		]},
		# The knee lifted first: a front kick, then a roundhouse.
		"Kick": {"hits": [
			{"len": 0.32, "impact": 0.12, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-95, 0, 5), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, -15, 0)}, "keys": [
				[0.06, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-95, 0, 5), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, -15, 0)}],
				[0.12, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-105, 0, 0), "ShinR": Vector3(-45, 0, 0), "step": Vector3(0, -0.04, -0.12), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-12, -10, 0)}],
				[0.2, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-95, 0, 5), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, -15, 0)}],
				[0.28, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
			{"len": 0.42, "impact": 0.14, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-85, 0, 45), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, 50, 0)}, "keys": [
				[0.07, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-85, 0, 45), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, 50, 0)}],
				[0.14, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-100, 0, 90), "ShinR": Vector3(-45, 0, 0), "step": Vector3(0, -0.04, -0.08), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-14, 85, 0)}],
				[0.24, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-85, 0, 45), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, 50, 0)}],
				[0.36, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
		]},
		# The fist chambered at his side in a low stance, then driven through.
		"Heavy Punch": {"len": 0.6, "impact": 0.24, "build": {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(0, -30, 0), "ArmR": Vector3(15, -30, 15), "ForearmR": Vector3(-140, 0, 0)}, "keys": [
			[0.12, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(0, -30, 0), "ArmR": Vector3(15, -30, 15), "ForearmR": Vector3(-140, 0, 0)}],
			[0.24, {"LegL": Vector3(-40, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(35, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.3), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(10, 35, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
			[0.4, {"LegL": Vector3(-40, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(35, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.3), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(10, 35, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
			[0.52, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
		]},
		# An axe kick: the knee up, the leg swung straight up, the heel brought down.
		"Heavy Kick": {"len": 0.75, "impact": 0.3, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-95, 0, 5), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, -15, 0)}, "keys": [
			[0.1, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-95, 0, 5), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, -15, 0)}],
			[0.2, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "LegR": Vector3(-150, 0, 15), "ShinR": Vector3(-45, 0, 0), "LegL": Vector3(5, 0, 0), "ShinL": Vector3(10, 0, 0), "lean": Vector3(-16, -10, 0), "step": Vector3(0, 0.04, 0.05)}],
			[0.3, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "LegR": Vector3(-25, 0, 5), "ShinR": Vector3(5, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(12, -10, 0), "step": Vector3(0, -0.15, -0.3)}],
			[0.48, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "LegR": Vector3(-25, 0, 5), "ShinR": Vector3(5, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(12, -10, 0), "step": Vector3(0, -0.15, -0.3)}],
			[0.64, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
		]},
		# Reared back, then the whole body behind his head.
		"Headbutt": {"len": 0.7, "impact": 0.28, "ghost": true, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.1, 0.12), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-20, 0, 0), "Head": Vector3(-20, 0, 0)}, "keys": [
			[0.14, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.1, 0.12), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-20, 0, 0), "Head": Vector3(-20, 0, 0)}],
			[0.28, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.2, -0.45), "ArmL": Vector3(20, 0, -25), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(20, 0, 25), "ForearmR": Vector3(-50, 0, 0), "lean": Vector3(35, 0, 0), "Head": Vector3(25, 0, 0)}],
			[0.44, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.2, -0.45), "ArmL": Vector3(20, 0, -25), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(20, 0, 25), "ForearmR": Vector3(-50, 0, 0), "lean": Vector3(35, 0, 0), "Head": Vector3(25, 0, 0)}],
			[0.6, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
		]},
		# Both palms gathered at the hips, then thrust out together.
		"Palm Strike": {"len": 0.7, "impact": 0.26, "build": {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(15, 30, -15), "ForearmL": Vector3(-140, 0, 0), "ArmR": Vector3(15, -30, 15), "ForearmR": Vector3(-140, 0, 0), "lean": Vector3(-4, 0, 0)}, "keys": [
			[0.13, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(15, 30, -15), "ForearmL": Vector3(-140, 0, 0), "ArmR": Vector3(15, -30, 15), "ForearmR": Vector3(-140, 0, 0), "lean": Vector3(-4, 0, 0)}],
			[0.26, {"LegL": Vector3(-40, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.3), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(0, 0, 0), "ArmR": Vector3(-80, 0, -20), "ForearmR": Vector3(0, 0, 0), "lean": Vector3(14, 0, 0)}],
			[0.44, {"LegL": Vector3(-40, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.3), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(0, 0, 0), "ArmR": Vector3(-80, 0, -20), "ForearmR": Vector3(0, 0, 0), "lean": Vector3(14, 0, 0)}],
			[0.6, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
		]},
		# A crouch, then a backflip that kicks it away.
		"Flash Kick": {"len": 0.75, "impact": 0.3, "ghost": true, "build": {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "step": Vector3(0, -0.35, 0), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(90, 0, 0), "LegR": Vector3(-50, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(15, 0, 0)}, "keys": [
			[0.15, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "step": Vector3(0, -0.35, 0), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(90, 0, 0), "LegR": Vector3(-50, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(15, 0, 0)}],
			[0.3, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "step": Vector3(0, 0.6, 0.1), "lean": Vector3(-200, 0, 0), "LegR": Vector3(-120, 0, 0), "ShinR": Vector3(-45, 0, 0), "LegL": Vector3(-40, 0, 0), "ShinL": Vector3(80, 0, 0)}],
			[0.48, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "step": Vector3(0, -0.3, 0.3), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(90, 0, 0), "LegR": Vector3(-50, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(-345, 0, 0)}],
			[0.64, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-360, -20, 0)}],
		]},
		# It's grabbed and pulled down onto a rising knee.
		"Knee Smash": {"len": 0.7, "impact": 0.28, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.1, -0.2), "ArmL": Vector3(-90, 0, 20), "ForearmL": Vector3(0, 0, 0), "ArmR": Vector3(-90, 0, -20), "ForearmR": Vector3(0, 0, 0), "lean": Vector3(10, 0, 0)}, "keys": [
			[0.14, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.1, -0.2), "ArmL": Vector3(-90, 0, 20), "ForearmL": Vector3(0, 0, 0), "ArmR": Vector3(-90, 0, -20), "ForearmR": Vector3(0, 0, 0), "lean": Vector3(10, 0, 0)}],
			[0.28, {"ArmL": Vector3(-20, 0, -10), "ForearmL": Vector3(-80, 0, 0), "ArmR": Vector3(-10, 0, 10), "ForearmR": Vector3(-80, 0, 0), "lean": Vector3(20, 0, 0), "step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-110, 0, 0), "ShinR": Vector3(120, 0, 0), "LegL": Vector3(5, 0, 0), "ShinL": Vector3(10, 0, 0)}],
			[0.44, {"ArmL": Vector3(-20, 0, -10), "ForearmL": Vector3(-80, 0, 0), "ArmR": Vector3(-10, 0, 10), "ForearmR": Vector3(-80, 0, 0), "lean": Vector3(20, 0, 0), "step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-110, 0, 0), "ShinR": Vector3(120, 0, 0), "LegL": Vector3(5, 0, 0), "ShinL": Vector3(10, 0, 0)}],
			[0.6, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
		]},
		# A jab, a cross, then a flying kick.
		"Triple Rush": {"hits": [
			{"len": 0.22, "impact": 0.08, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}, "keys": [
				[0.04, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
				[0.08, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, -0.12), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(4, -32, 0), "ArmL": Vector3(-60, -60, -60), "ForearmL": Vector3(0, 0, 0)}],
				[0.136, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, -0.12), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(4, -32, 0), "ArmL": Vector3(-60, -60, -60), "ForearmL": Vector3(0, 0, 0)}],
				[0.185, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
			{"len": 0.22, "impact": 0.08, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}, "keys": [
				[0.04, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
				[0.08, {"LegL": Vector3(-30, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(25, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, -0.18), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(6, 30, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
				[0.136, {"LegL": Vector3(-30, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(25, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, -0.18), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(6, 30, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
				[0.185, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
			{"len": 0.75, "impact": 0.3, "ghost": true, "build": {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "step": Vector3(0, -0.35, 0), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(90, 0, 0), "LegR": Vector3(-50, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(15, 0, 0)}, "keys": [
				[0.15, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "step": Vector3(0, -0.35, 0), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(90, 0, 0), "LegR": Vector3(-50, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(15, 0, 0)}],
				[0.3, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "step": Vector3(0, 0.55, -0.4), "LegR": Vector3(-90, 0, 0), "ShinR": Vector3(-45, 0, 0), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(120, 0, 0), "lean": Vector3(-10, -10, 0)}],
				[0.45, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "step": Vector3(0, 0.55, -0.4), "LegR": Vector3(-90, 0, 0), "ShinR": Vector3(-45, 0, 0), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(120, 0, 0), "lean": Vector3(-10, -10, 0)}],
				[0.6, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.5), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(10, -10, 0)}],
			]},
		]},
		# A heavy punch, a front kick, a roundhouse; then a leap, both fists
		# brought down into the ground.
		"Mountain Crusher": {"hits": [
			{"len": 0.5, "impact": 0.2, "build": {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(0, -30, 0), "ArmR": Vector3(15, -30, 15), "ForearmR": Vector3(-140, 0, 0)}, "keys": [
				[0.1, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(0, -30, 0), "ArmR": Vector3(15, -30, 15), "ForearmR": Vector3(-140, 0, 0)}],
				[0.2, {"LegL": Vector3(-40, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(35, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.3), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(10, 35, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
				[0.34, {"LegL": Vector3(-40, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(35, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.3), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(10, 35, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
				[0.44, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
			{"len": 0.3, "impact": 0.12, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-95, 0, 5), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, -15, 0)}, "keys": [
				[0.06, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-95, 0, 5), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, -15, 0)}],
				[0.12, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-105, 0, 0), "ShinR": Vector3(-45, 0, 0), "step": Vector3(0, -0.04, -0.12), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-12, -10, 0)}],
				[0.2, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-95, 0, 5), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, -15, 0)}],
				[0.27, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
			{"len": 0.42, "impact": 0.14, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-85, 0, 45), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, 50, 0)}, "keys": [
				[0.07, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-85, 0, 45), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, 50, 0)}],
				[0.14, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-100, 0, 90), "ShinR": Vector3(-45, 0, 0), "step": Vector3(0, -0.04, -0.08), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-14, 85, 0)}],
				[0.24, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-85, 0, 45), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, 50, 0)}],
				[0.36, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
			{"len": 1, "impact": 0.4, "ghost": true, "build": {"ArmL": Vector3(-170, 0, 15), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-170, 0, -15), "ForearmR": Vector3(-30, 0, 0), "step": Vector3(0, -0.35, 0), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(90, 0, 0), "LegR": Vector3(-50, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(-6, 0, 0)}, "keys": [
				[0.18, {"ArmL": Vector3(-170, 0, 15), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-170, 0, -15), "ForearmR": Vector3(-30, 0, 0), "step": Vector3(0, -0.35, 0), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(90, 0, 0), "LegR": Vector3(-50, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(-6, 0, 0)}],
				[0.3, {"ArmL": Vector3(-170, 0, 15), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-170, 0, -15), "ForearmR": Vector3(-30, 0, 0), "step": Vector3(0, 0.6, -0.2), "LegL": Vector3(-40, 0, 0), "ShinL": Vector3(70, 0, 0), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(80, 0, 0), "lean": Vector3(-6, 0, 0)}],
				[0.4, {"ArmL": Vector3(-60, 0, 15), "ForearmL": Vector3(-10, 0, 0), "ArmR": Vector3(-60, 0, -15), "ForearmR": Vector3(-10, 0, 0), "step": Vector3(0, -0.5, -0.35), "LegL": Vector3(-70, 0, 0), "ShinL": Vector3(110, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(120, 0, 0), "lean": Vector3(40, 0, 0), "Head": Vector3(-15, 0, 0)}],
				[0.7, {"ArmL": Vector3(-60, 0, 15), "ForearmL": Vector3(-10, 0, 0), "ArmR": Vector3(-60, 0, -15), "ForearmR": Vector3(-10, 0, 0), "step": Vector3(0, -0.5, -0.35), "LegL": Vector3(-70, 0, 0), "ShinL": Vector3(110, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(120, 0, 0), "lean": Vector3(40, 0, 0), "Head": Vector3(-15, 0, 0)}],
				[0.88, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
		]},
		# A heavy punch, an axe kick; then the flurry (a punch per tap, on top),
		# the right fist chambered, the last big punch, then a bow of the head.
		"Tortoise Special": {"hits": [
			{"len": 0.5, "impact": 0.2, "build": {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(0, -30, 0), "ArmR": Vector3(15, -30, 15), "ForearmR": Vector3(-140, 0, 0)}, "keys": [
				[0.1, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(0, -30, 0), "ArmR": Vector3(15, -30, 15), "ForearmR": Vector3(-140, 0, 0)}],
				[0.2, {"LegL": Vector3(-40, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(35, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.3), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(10, 35, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
				[0.34, {"LegL": Vector3(-40, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(35, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.3), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(10, 35, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
				[0.44, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
			{"len": 0.6, "impact": 0.24, "build": {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-95, 0, 5), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, -15, 0)}, "keys": [
				[0.08, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(-95, 0, 5), "ShinR": Vector3(60, 0, 0), "step": Vector3(0, -0.04, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(-6, -15, 0)}],
				[0.16, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "LegR": Vector3(-150, 0, 15), "ShinR": Vector3(-45, 0, 0), "LegL": Vector3(5, 0, 0), "ShinL": Vector3(10, 0, 0), "lean": Vector3(-16, -10, 0), "step": Vector3(0, 0.04, 0.05)}],
				[0.24, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "LegR": Vector3(-25, 0, 5), "ShinR": Vector3(5, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(12, -10, 0), "step": Vector3(0, -0.15, -0.3)}],
				[0.4, {"ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "LegR": Vector3(-25, 0, 5), "ShinR": Vector3(5, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(12, -10, 0), "step": Vector3(0, -0.15, -0.3)}],
				[0.52, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
			]},
			{"len": 1.25, "impact": 0.6, "windup_hand": "ArmR", "build": {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(10, -10, 0)}, "keys": [
				[0.5, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(15, -30, 15), "ForearmR": Vector3(-140, 0, 0), "lean": Vector3(-8, -45, 0)}],
				[0.6, {"LegL": Vector3(-40, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(35, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.3), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(10, 35, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
				[0.8, {"LegL": Vector3(-40, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(35, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, -0.3), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "lean": Vector3(10, 35, 0), "ArmR": Vector3(-90, 30, 30), "ForearmR": Vector3(0, 0, 0)}],
				[1, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-20, 0, -10), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-20, 0, 10), "ForearmR": Vector3(-30, 0, 0), "Head": Vector3(18, 0, 0), "lean": Vector3(6, 0, 0)}],
				[1.15, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-20, 0, -10), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-20, 0, 10), "ForearmR": Vector3(-30, 0, 0), "Head": Vector3(18, 0, 0), "lean": Vector3(6, 0, 0)}],
			]},
		]},
	},
	"assassin": {
		# Thiago (30 Nov): daggers in a reverse grip, the blade out of the bottom
		# of the fist. Stab takes turns: a right punch, the blade raking down
		# through; the same with the left; a backhand across.
		"Stab": {"variants": [
			{"len": 0.5, "impact": 0.2, "trail": true, "build": {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}, "keys": [
				[0.1, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.2, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(4, -20, 0), "ArmR": Vector3(-88, 0, -8), "ForearmR": Vector3(-5, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.305, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(8, -20, 0), "ArmR": Vector3(-63, 0, -8), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.41, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(8, -20, 0), "ArmR": Vector3(-63, 0, -8), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
			]},
			{"len": 0.5, "impact": 0.2, "trail": true, "build": {"step": Vector3(0, -0.08, 0), "LegR": Vector3(-25, 0, 0), "ShinR": Vector3(25, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(0, -20, 0), "ArmR": Vector3(-70, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-30, 0, -25), "ForearmL": Vector3(-120, 0, 0), "Head": Vector3(0, 15, 0)}, "keys": [
				[0.1, {"step": Vector3(0, -0.08, 0), "LegR": Vector3(-25, 0, 0), "ShinR": Vector3(25, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(0, -20, 0), "ArmR": Vector3(-70, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-30, 0, -25), "ForearmL": Vector3(-120, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.2, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(4, 20, 0), "ArmL": Vector3(-88, 0, 8), "ForearmL": Vector3(-5, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.305, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(8, 20, 0), "ArmL": Vector3(-63, 0, 8), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.41, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(8, 20, 0), "ArmL": Vector3(-63, 0, 8), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0), "Head": Vector3(0, -15, 0)}],
			]},
			{"len": 0.5, "impact": 0.2, "trail": true, "build": {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 30, 0), "ArmR": Vector3(-90, 0, -40), "ForearmR": Vector3(-80, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}, "keys": [
				[0.1, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 30, 0), "ArmR": Vector3(-90, 0, -40), "ForearmR": Vector3(-80, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
				[0.2, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
				[0.305, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
				[0.41, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
			]},
		]},
		# Sunk low, blades crossed, out of the shadows behind it with a backhand.
		"Shadowstep": {"len": 0.7, "impact": 0.3, "trail": true, "ghost": true, "build": {"step": Vector3(0, -0.3, 0.05), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(80, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(20, 0, 0), "ArmR": Vector3(-55, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-55, 0, 15), "ForearmL": Vector3(-50, 0, 0), "Head": Vector3(10, 0, 0)}, "keys": [
			[0.15, {"step": Vector3(0, -0.3, 0.05), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(80, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(20, 0, 0), "ArmR": Vector3(-55, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-55, 0, 15), "ForearmL": Vector3(-50, 0, 0), "Head": Vector3(10, 0, 0)}],
			[0.3, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
			[0.45, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
			[0.58, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-70, 0, 50), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
		]},
		# The fist raised, then driven down, the blade point-first into its back.
		"Backstab": {"len": 0.65, "impact": 0.26, "build": {"lean": Vector3(-6, 10, 0), "step": Vector3(0, 0.05, 0), "ArmR": Vector3(-130, 0, 10), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}, "keys": [
			[0.14, {"lean": Vector3(-8, 10, 0), "step": Vector3(0, 0.09, 0), "ArmR": Vector3(-130, 0, 10), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}],
			[0.26, {"LegL": Vector3(-35, 0, 0), "ShinL": Vector3(40, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(40, 0, 0), "lean": Vector3(14, -5, 0), "step": Vector3(0, -0.15, -0.2), "ArmR": Vector3(-70, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(-60, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}],
			[0.42, {"LegL": Vector3(-35, 0, 0), "ShinL": Vector3(40, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(40, 0, 0), "lean": Vector3(14, -5, 0), "step": Vector3(0, -0.15, -0.2), "ArmR": Vector3(-70, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(-60, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}],
			[0.54, {"LegL": Vector3(-35, 0, 0), "ShinL": Vector3(40, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(40, 0, 0), "lean": Vector3(14, -5, 0), "step": Vector3(0, -0.15, -0.2), "ArmR": Vector3(-80, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(-60, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}],
		]},
		# A crouch with both fists high, a leap, both blades driven down.
		"Execute": {"len": 0.95, "impact": 0.36, "trail": true, "ghost": true, "build": {"lean": Vector3(-8, 0, 0), "step": Vector3(0, -0.2, 0.05), "ArmR": Vector3(-130, 0, 10), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(-30, 0, 0), "ArmL": Vector3(-130, 0, -10), "ForearmL": Vector3(-10, 0, 0), "WeapL": Vector3(-30, 0, 0), "LegL": Vector3(-40, 0, 0), "ShinL": Vector3(60, 0, 0), "LegR": Vector3(-10, 0, 0), "ShinR": Vector3(60, 0, 0)}, "keys": [
			[0.2, {"lean": Vector3(-8, 0, 0), "step": Vector3(0, -0.2, 0.05), "ArmR": Vector3(-130, 0, 10), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(-30, 0, 0), "ArmL": Vector3(-130, 0, -10), "ForearmL": Vector3(-10, 0, 0), "WeapL": Vector3(-30, 0, 0), "LegL": Vector3(-40, 0, 0), "ShinL": Vector3(60, 0, 0), "LegR": Vector3(-10, 0, 0), "ShinR": Vector3(60, 0, 0)}],
			[0.28, {"lean": Vector3(-8, 0, 0), "step": Vector3(0, 0.6, -0.2), "ArmR": Vector3(-130, 0, 10), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(-30, 0, 0), "ArmL": Vector3(-130, 0, -10), "ForearmL": Vector3(-10, 0, 0), "WeapL": Vector3(-30, 0, 0), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(90, 0, 0), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(100, 0, 0)}],
			[0.36, {"LegL": Vector3(-50, 0, 0), "ShinL": Vector3(70, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(70, 0, 0), "lean": Vector3(18, 0, 0), "step": Vector3(0, -0.2, -0.35), "ArmR": Vector3(-70, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(-60, 0, 0), "ArmL": Vector3(-70, 0, 10), "ForearmL": Vector3(-60, 0, 0), "WeapL": Vector3(-60, 0, 0)}],
			[0.62, {"LegL": Vector3(-50, 0, 0), "ShinL": Vector3(70, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(70, 0, 0), "lean": Vector3(18, 0, 0), "step": Vector3(0, -0.2, -0.35), "ArmR": Vector3(-70, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(-60, 0, 0), "ArmL": Vector3(-70, 0, 10), "ForearmL": Vector3(-60, 0, 0), "WeapL": Vector3(-60, 0, 0)}],
			[0.8, {"LegL": Vector3(-50, 0, 0), "ShinL": Vector3(70, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(70, 0, 0), "lean": Vector3(18, 0, 0), "step": Vector3(0, -0.12, -0.35), "ArmR": Vector3(-70, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(-60, 0, 0), "ArmL": Vector3(-70, 0, 10), "ForearmL": Vector3(-60, 0, 0), "WeapL": Vector3(-60, 0, 0)}],
		]},
		# Out of the shadows: a backhand, then a kick that sends it flying.
		"Ambush": {"len": 0.8, "impact": 0.34, "trail": true, "ghost": true, "build": {"step": Vector3(0, -0.3, 0.05), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(80, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(20, 0, 0), "ArmR": Vector3(-55, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-55, 0, 15), "ForearmL": Vector3(-50, 0, 0), "Head": Vector3(10, 0, 0)}, "keys": [
			[0.15, {"step": Vector3(0, -0.3, 0.05), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(80, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(20, 0, 0), "ArmR": Vector3(-55, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-55, 0, 15), "ForearmL": Vector3(-50, 0, 0), "Head": Vector3(10, 0, 0)}],
			[0.24, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
			[0.34, {"ArmR": Vector3(-40, 0, 25), "ForearmR": Vector3(-90, 0, 0), "ArmL": Vector3(-40, 0, -25), "ForearmL": Vector3(-90, 0, 0), "LegR": Vector3(-95, 0, 0), "LegL": Vector3(10, 0, 0), "ShinL": Vector3(10, 0, 0), "lean": Vector3(-15, 0, 0), "step": Vector3(0, 0, -0.1)}],
			[0.55, {"ArmR": Vector3(-40, 0, 25), "ForearmR": Vector3(-90, 0, 0), "ArmL": Vector3(-40, 0, -25), "ForearmL": Vector3(-90, 0, 0), "LegR": Vector3(-95, 0, 0), "LegL": Vector3(10, 0, 0), "ShinL": Vector3(10, 0, 0), "lean": Vector3(-15, 0, 0), "step": Vector3(0, 0, -0.1)}],
			[0.68, {"ArmR": Vector3(-40, 0, 25), "ForearmR": Vector3(-90, 0, 0), "ArmL": Vector3(-40, 0, -25), "ForearmL": Vector3(-90, 0, 0), "LegR": Vector3(-35, 0, 0), "LegL": Vector3(10, 0, 0), "ShinL": Vector3(10, 0, 0), "lean": Vector3(-5, 0, 0), "step": Vector3(0, 0, -0.1)}],
		]},
		# The right punch-and-rake, then the left.
		"Twin Fangs": {"hits": [
			{"len": 0.45, "impact": 0.18, "trail": true, "build": {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}, "keys": [
				[0.09, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.18, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(4, -20, 0), "ArmR": Vector3(-88, 0, -8), "ForearmR": Vector3(-5, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.274, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(8, -20, 0), "ArmR": Vector3(-63, 0, -8), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.369, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(8, -20, 0), "ArmR": Vector3(-63, 0, -8), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
			]},
			{"len": 0.45, "impact": 0.18, "trail": true, "build": {"step": Vector3(0, -0.08, 0), "LegR": Vector3(-25, 0, 0), "ShinR": Vector3(25, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(0, -20, 0), "ArmR": Vector3(-70, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-30, 0, -25), "ForearmL": Vector3(-120, 0, 0), "Head": Vector3(0, 15, 0)}, "keys": [
				[0.09, {"step": Vector3(0, -0.08, 0), "LegR": Vector3(-25, 0, 0), "ShinR": Vector3(25, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(0, -20, 0), "ArmR": Vector3(-70, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-30, 0, -25), "ForearmL": Vector3(-120, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.18, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(4, 20, 0), "ArmL": Vector3(-88, 0, 8), "ForearmL": Vector3(-5, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.274, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(8, 20, 0), "ArmL": Vector3(-63, 0, 8), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.369, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(8, 20, 0), "ArmL": Vector3(-63, 0, 8), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0), "Head": Vector3(0, -15, 0)}],
			]},
		]},
		# Out of the shadows with a backhand, then a spin with both blades out.
		"Phantom Rush": {"hits": [
			{"len": 0.6, "impact": 0.28, "trail": true, "ghost": true, "build": {"step": Vector3(0, -0.3, 0.05), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(80, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(20, 0, 0), "ArmR": Vector3(-55, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-55, 0, 15), "ForearmL": Vector3(-50, 0, 0), "Head": Vector3(10, 0, 0)}, "keys": [
				[0.14, {"step": Vector3(0, -0.3, 0.05), "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(80, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(90, 0, 0), "lean": Vector3(20, 0, 0), "ArmR": Vector3(-55, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-55, 0, 15), "ForearmL": Vector3(-50, 0, 0), "Head": Vector3(10, 0, 0)}],
				[0.28, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
				[0.4, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
				[0.5, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
			]},
			{"len": 0.6, "impact": 0.25, "trail": true, "ghost": true, "keys": [
				[0.1, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-80, 0, -70), "ForearmL": Vector3(-10, 0, 0), "lean": Vector3(10, 35, 0)}],
				[0.25, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-80, 0, -70), "ForearmL": Vector3(-10, 0, 0), "lean": Vector3(10, -360, 0)}],
				[0.4, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-80, 0, -70), "ForearmL": Vector3(-10, 0, 0), "lean": Vector3(10, -360, 0)}],
				[0.5, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, -340, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}],
			]},
		]},
		# A punch-and-rake, then the left fist raised and driven down.
		"Cutthroat": {"hits": [
			{"len": 0.5, "impact": 0.2, "trail": true, "build": {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}, "keys": [
				[0.1, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.2, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(4, -20, 0), "ArmR": Vector3(-88, 0, -8), "ForearmR": Vector3(-5, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.305, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(8, -20, 0), "ArmR": Vector3(-63, 0, -8), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.41, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(8, -20, 0), "ArmR": Vector3(-63, 0, -8), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
			]},
			{"len": 0.55, "impact": 0.22, "trail": true, "build": {"lean": Vector3(-6, -10, 0), "step": Vector3(0, 0.05, 0), "ArmL": Vector3(-130, 0, -10), "ForearmL": Vector3(-10, 0, 0), "WeapL": Vector3(-30, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-80, 0, 0)}, "keys": [
				[0.12, {"lean": Vector3(-6, -10, 0), "step": Vector3(0, 0.09, 0), "ArmL": Vector3(-130, 0, -10), "ForearmL": Vector3(-10, 0, 0), "WeapL": Vector3(-30, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-80, 0, 0)}],
				[0.22, {"LegR": Vector3(-35, 0, 0), "ShinR": Vector3(40, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(40, 0, 0), "lean": Vector3(14, 5, 0), "step": Vector3(0, -0.15, -0.2), "ArmL": Vector3(-70, 0, 10), "ForearmL": Vector3(-60, 0, 0), "WeapL": Vector3(-60, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-80, 0, 0)}],
				[0.36, {"LegR": Vector3(-35, 0, 0), "ShinR": Vector3(40, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(40, 0, 0), "lean": Vector3(14, 5, 0), "step": Vector3(0, -0.15, -0.2), "ArmL": Vector3(-70, 0, 10), "ForearmL": Vector3(-60, 0, 0), "WeapL": Vector3(-60, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-80, 0, 0)}],
				[0.46, {"LegR": Vector3(-35, 0, 0), "ShinR": Vector3(40, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(40, 0, 0), "lean": Vector3(14, 5, 0), "step": Vector3(0, -0.15, -0.2), "ArmL": Vector3(-70, 0, 10), "ForearmL": Vector3(-60, 0, 0), "WeapL": Vector3(-60, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-80, 0, 0)}],
			]},
		]},
		# Right, left, backhand, backhand the other way, right; then both blades
		# driven down from a small leap.
		"Thousand Cuts": {"hits": [
			{"len": 0.32, "impact": 0.12, "trail": true, "ghost": true, "build": {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}, "keys": [
				[0.06, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.12, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(4, -20, 0), "ArmR": Vector3(-88, 0, -8), "ForearmR": Vector3(-5, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.19, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(8, -20, 0), "ArmR": Vector3(-63, 0, -8), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.26, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(8, -20, 0), "ArmR": Vector3(-63, 0, -8), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
			]},
			{"len": 0.32, "impact": 0.12, "trail": true, "ghost": true, "build": {"step": Vector3(0, -0.08, 0), "LegR": Vector3(-25, 0, 0), "ShinR": Vector3(25, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(0, -20, 0), "ArmR": Vector3(-70, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-30, 0, -25), "ForearmL": Vector3(-120, 0, 0), "Head": Vector3(0, 15, 0)}, "keys": [
				[0.06, {"step": Vector3(0, -0.08, 0), "LegR": Vector3(-25, 0, 0), "ShinR": Vector3(25, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(0, -20, 0), "ArmR": Vector3(-70, 0, -15), "ForearmR": Vector3(-50, 0, 0), "ArmL": Vector3(-30, 0, -25), "ForearmL": Vector3(-120, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.12, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(4, 20, 0), "ArmL": Vector3(-88, 0, 8), "ForearmL": Vector3(-5, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.19, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(8, 20, 0), "ArmL": Vector3(-63, 0, 8), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.26, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(8, 20, 0), "ArmL": Vector3(-63, 0, 8), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0), "Head": Vector3(0, -15, 0)}],
			]},
			{"len": 0.32, "impact": 0.12, "trail": true, "ghost": true, "build": {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 30, 0), "ArmR": Vector3(-90, 0, -40), "ForearmR": Vector3(-80, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}, "keys": [
				[0.06, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 30, 0), "ArmR": Vector3(-90, 0, -40), "ForearmR": Vector3(-80, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
				[0.12, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
				[0.19, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
				[0.26, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(6, -25, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0)}],
			]},
			{"len": 0.32, "impact": 0.12, "trail": true, "ghost": true, "build": {"step": Vector3(0, -0.08, 0), "LegR": Vector3(-25, 0, 0), "ShinR": Vector3(25, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(0, -30, 0), "ArmL": Vector3(-90, 0, 40), "ForearmL": Vector3(-80, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0)}, "keys": [
				[0.06, {"step": Vector3(0, -0.08, 0), "LegR": Vector3(-25, 0, 0), "ShinR": Vector3(25, 0, 0), "LegL": Vector3(15, 0, 0), "ShinL": Vector3(30, 0, 0), "lean": Vector3(0, -30, 0), "ArmL": Vector3(-90, 0, 40), "ForearmL": Vector3(-80, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0)}],
				[0.12, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(6, 25, 0), "ArmL": Vector3(-80, 0, -70), "ForearmL": Vector3(-10, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0)}],
				[0.19, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(6, 25, 0), "ArmL": Vector3(-80, 0, -70), "ForearmL": Vector3(-10, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0)}],
				[0.26, {"step": Vector3(0, -0.06, -0.25), "LegR": Vector3(-30, 0, 0), "ShinR": Vector3(30, 0, 0), "LegL": Vector3(20, 0, 0), "ShinL": Vector3(20, 0, 0), "lean": Vector3(6, 25, 0), "ArmL": Vector3(-80, 0, -70), "ForearmL": Vector3(-10, 0, 0), "ArmR": Vector3(-40, 0, -20), "ForearmR": Vector3(-90, 0, 0)}],
			]},
			{"len": 0.32, "impact": 0.12, "trail": true, "ghost": true, "build": {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}, "keys": [
				[0.06, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}],
				[0.12, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(4, -20, 0), "ArmR": Vector3(-88, 0, -8), "ForearmR": Vector3(-5, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.19, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(8, -20, 0), "ArmR": Vector3(-63, 0, -8), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
				[0.26, {"step": Vector3(0, -0.06, -0.25), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(20, 0, 0), "lean": Vector3(8, -20, 0), "ArmR": Vector3(-63, 0, -8), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-90, 0, 0), "Head": Vector3(0, 15, 0)}],
			]},
			{"len": 0.7, "impact": 0.24, "trail": true, "ghost": true, "build": {"lean": Vector3(-8, 0, 0), "step": Vector3(0, 0.05, 0), "ArmR": Vector3(-130, 0, 10), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(-30, 0, 0), "ArmL": Vector3(-130, 0, -10), "ForearmL": Vector3(-10, 0, 0), "WeapL": Vector3(-30, 0, 0)}, "keys": [
				[0.12, {"lean": Vector3(-8, 0, 0), "step": Vector3(0, 0.2, 0), "ArmR": Vector3(-130, 0, 10), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(-30, 0, 0), "ArmL": Vector3(-130, 0, -10), "ForearmL": Vector3(-10, 0, 0), "WeapL": Vector3(-30, 0, 0)}],
				[0.24, {"LegL": Vector3(-35, 0, 0), "ShinL": Vector3(40, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(40, 0, 0), "lean": Vector3(18, 0, 0), "step": Vector3(0, -0.15, -0.2), "ArmR": Vector3(-70, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(-60, 0, 0), "ArmL": Vector3(-70, 0, 10), "ForearmL": Vector3(-60, 0, 0), "WeapL": Vector3(-60, 0, 0)}],
				[0.45, {"LegL": Vector3(-35, 0, 0), "ShinL": Vector3(40, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(40, 0, 0), "lean": Vector3(18, 0, 0), "step": Vector3(0, -0.15, -0.2), "ArmR": Vector3(-70, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(-60, 0, 0), "ArmL": Vector3(-70, 0, 10), "ForearmL": Vector3(-60, 0, 0), "WeapL": Vector3(-60, 0, 0)}],
				[0.58, {"LegL": Vector3(-35, 0, 0), "ShinL": Vector3(40, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(40, 0, 0), "lean": Vector3(18, 0, 0), "step": Vector3(0, -0.15, -0.2), "ArmR": Vector3(-70, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(-60, 0, 0), "ArmL": Vector3(-70, 0, 10), "ForearmL": Vector3(-60, 0, 0), "WeapL": Vector3(-60, 0, 0)}],
			]},
		]},
	},
	"cleric": {
		# Thiago, 30 Nov: reworked. Her staff is long both ways from the hand:
		# planted, the grip slides up it (GripR) so the butt meets the floor;
		# two-handed, the left hand's on the shaft. Bash takes turns between
		# a forehand, a backhand and an overhead knock.
		"Bash": {"variants": [CL_CUT_FORE, CL_CUT_BACK, CL_CUT_OVER]},
		# Gathering the light (the staff upright before her face, head bowed),
		# then thrust out at the target in both hands: the light goes.
		"Holy Light": {"len": 0.8, "impact": 0.3, "build": {"ArmR": Vector3(-40, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(40, 0, 30), "ArmL": Vector3(-80, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(18, 0, 0)}, "keys": [
			[0.15, {"ArmR": Vector3(-40, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(40, 0, 30), "ArmL": Vector3(-80, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(18, 0, 0)}],
			[0.3, {"ArmR": Vector3(-50, 0, -10), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-60, -20, 60), "ForearmL": Vector3(0, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.04, -0.15), "Head": Vector3(-4, 0, 0)}],
			[0.48, {"ArmR": Vector3(-50, 0, -10), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-60, -20, 60), "ForearmL": Vector3(0, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.04, -0.15), "Head": Vector3(-4, 0, 0)}],
		]},
		# Lifted and planted, both hands on it, head bowed; then looking up
		# while the barrier rises (held).
		"Divine Barrier": {"len": 0.95, "impact": 0.35, "build": {"ArmR": Vector3(-30, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(30, 0, 30), "GripR": Vector3(0.5, 0, 0), "ArmL": Vector3(-30, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(14, 0, 0)}, "keys": [
			[0.2, {"ArmR": Vector3(-60, 0, -30), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(60, 0, 25), "GripR": Vector3(0.2, 0, 0), "ArmL": Vector3(-55, 0, 55), "ForearmL": Vector3(-25, 0, 0), "step": Vector3(0, 0.05, 0), "Head": Vector3(-6, 0, 0)}],
			[0.35, {"ArmR": Vector3(-30, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(30, 0, 30), "GripR": Vector3(0.5, 0, 0), "ArmL": Vector3(-30, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(14, 0, 0), "step": Vector3(0, -0.06, 0)}],
			[0.6, {"ArmR": Vector3(-30, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(30, 0, 30), "GripR": Vector3(0.5, 0, 0), "ArmL": Vector3(-30, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(-8, 0, 0), "step": Vector3(0, -0.03, 0)}],
		]},
		# Two hands, low behind her, then a rising swing that lifts and
		# launches them, up and over.
		"Smite": {"len": 0.85, "impact": 0.32, "trail": true, "ghost": true, "build": {"ArmR": Vector3(0, 0, -45), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(-120, 0, -30), "ArmL": Vector3(40, 40, 45), "ForearmL": Vector3(0, 0, 0), "lean": Vector3(6, -14, 0), "step": Vector3(0, -0.1, 0.08)}, "keys": [
			[0.15, {"ArmR": Vector3(0, 0, -45), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(-120, 0, -30), "ArmL": Vector3(40, 40, 45), "ForearmL": Vector3(0, 0, 0), "lean": Vector3(6, -14, 0), "step": Vector3(0, -0.1, 0.08)}],
			[0.32, {"ArmR": Vector3(-15, 40, 15), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(60, 0, -30), "ArmL": Vector3(-60, -40, 30), "ForearmL": Vector3(0, 0, 0), "lean": Vector3(-4, 8, 0), "step": Vector3(0, 0.05, -0.3)}],
			[0.5, {"ArmR": Vector3(-105, 40, 0), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(80, 0, 30), "ArmL": Vector3(-120, -40, 30), "ForearmL": Vector3(0, 0, 0), "lean": Vector3(-8, 10, 0), "step": Vector3(0, 0.04, -0.3)}],
			[0.65, {"ArmR": Vector3(-105, 40, 0), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(80, 0, 30), "ArmL": Vector3(-120, -40, 30), "ForearmL": Vector3(0, 0, 0), "lean": Vector3(-8, 10, 0), "step": Vector3(0, 0.04, -0.3)}],
		]},
		# Raised high in both hands, then brought down to point at the far
		# circle: the light falls.
		"Judgment": {"len": 1.05, "impact": 0.38, "build": {"ArmR": Vector3(-130, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-150, 20, 70), "ForearmL": Vector3(0, 0, 0), "Head": Vector3(-22, 0, 0), "lean": Vector3(-5, 0, 0)}, "keys": [
			[0.2, {"ArmR": Vector3(-130, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-150, 20, 70), "ForearmL": Vector3(0, 0, 0), "Head": Vector3(-22, 0, 0), "lean": Vector3(-5, 0, 0)}],
			[0.38, {"ArmR": Vector3(-50, 0, -10), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-60, -20, 60), "ForearmL": Vector3(0, 0, 0), "lean": Vector3(8, 0, 0), "step": Vector3(0, -0.05, -0.12)}],
			[0.62, {"ArmR": Vector3(-50, 0, -10), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-60, -20, 60), "ForearmL": Vector3(0, 0, 0), "lean": Vector3(8, 0, 0), "step": Vector3(0, -0.05, -0.12)}],
		]},
		# A forehand blow, then the staff planted and held while the heal
		# spreads.
		"Blessed Strike": {"len": 0.95, "impact": 0.36, "trail": true, "build": {"ArmR": Vector3(-30, 0, 15), "ForearmR": Vector3(-120, 0, 0), "WeapR": Vector3(-20, 0, -30), "Chest": Vector3(0, -14, 0), "lean": Vector3(-2, -10, 0), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.2, {"ArmR": Vector3(-30, 0, 15), "ForearmR": Vector3(-120, 0, 0), "WeapR": Vector3(-20, 0, -30), "Chest": Vector3(0, -14, 0), "lean": Vector3(-2, -10, 0), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.36, {"ArmR": Vector3(-15, 0, -60), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(100, 0, 0), "Chest": Vector3(0, 8, 0), "lean": Vector3(4, 6, 0), "step": Vector3(0, -0.04, -0.15), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.55, {"ArmR": Vector3(-30, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(30, 0, 30), "GripR": Vector3(0.5, 0, 0), "ArmL": Vector3(-30, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(12, 0, 0), "step": Vector3(0, -0.06, -0.15)}],
			[0.8, {"ArmR": Vector3(-30, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(30, 0, 30), "GripR": Vector3(0.5, 0, 0), "ArmL": Vector3(-30, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(-8, 0, 0), "step": Vector3(0, -0.04, -0.15)}],
		]},
		# Down on one knee, both hands on the planted staff, head bowed (no
		# knees to bend under the robe: she sinks).
		"Sanctuary": {"len": 1.1, "impact": 0.42, "build": {"step": Vector3(0, -0.3, 0), "Chest": Vector3(8, 0, 0), "ArmR": Vector3(-50, 0, -50), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(50, 0, 30), "GripR": Vector3(0.4, 0, 0), "ArmL": Vector3(-80, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(22, 0, 0)}, "keys": [
			[0.25, {"step": Vector3(0, -0.3, 0), "Chest": Vector3(8, 0, 0), "ArmR": Vector3(-50, 0, -50), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(50, 0, 30), "GripR": Vector3(0.4, 0, 0), "ArmL": Vector3(-80, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(22, 0, 0)}],
			[0.42, {"step": Vector3(0, -0.32, 0), "Chest": Vector3(8, 0, 0), "ArmR": Vector3(-50, 0, -50), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(50, 0, 30), "GripR": Vector3(0.4, 0, 0), "ArmL": Vector3(-80, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(26, 0, 0)}],
			[0.75, {"step": Vector3(0, -0.3, 0), "Chest": Vector3(8, 0, 0), "ArmR": Vector3(-50, 0, -50), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(50, 0, 30), "GripR": Vector3(0.4, 0, 0), "ArmL": Vector3(-80, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(24, 0, 0)}],
		]},
		# A forehand, a burst of light from the raised staff, then a leap and
		# the staff slammed into the ground.
		"Divine Judgment": {"hits": [
			CL_CUT_FORE_FAST,
			{"len": 0.4, "impact": 0.15, "keys": [
			[0.08, {"ArmR": Vector3(-40, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(40, 0, 30), "ArmL": Vector3(-80, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(10, 0, 0)}],
			[0.15, {"ArmR": Vector3(-130, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-150, 20, 70), "ForearmL": Vector3(0, 0, 0), "Head": Vector3(-20, 0, 0), "lean": Vector3(-4, 0, 0)}],
			[0.28, {"ArmR": Vector3(-130, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-150, 20, 70), "ForearmL": Vector3(0, 0, 0), "Head": Vector3(-20, 0, 0), "lean": Vector3(-4, 0, 0)}],
		]},
			{"len": 1.0, "impact": 0.4, "trail": true, "ghost": true, "keys": [
			[0.15, {"ArmR": Vector3(-130, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-150, 20, 70), "ForearmL": Vector3(0, 0, 0), "step": Vector3(0, -0.2, 0), "Head": Vector3(-10, 0, 0)}],
			[0.3, {"ArmR": Vector3(-130, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-150, 20, 70), "ForearmL": Vector3(0, 0, 0), "step": Vector3(0, 0.7, -0.3), "Head": Vector3(-12, 0, 0)}],
			[0.4, {"step": Vector3(0, -0.16, -0.4), "Chest": Vector3(22, 0, 0), "ArmR": Vector3(0, 0, -30), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(95, 0, 0), "ArmL": Vector3(-40, -40, 45), "ForearmL": Vector3(0, 0, 0), "Head": Vector3(10, 0, 0)}],
			[0.65, {"step": Vector3(0, -0.16, -0.4), "Chest": Vector3(22, 0, 0), "ArmR": Vector3(0, 0, -30), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(95, 0, 0), "ArmL": Vector3(-40, -40, 45), "ForearmL": Vector3(0, 0, 0), "Head": Vector3(10, 0, 0)}],
			[0.85, {"ArmR": Vector3(-40, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(40, 0, 30), "ArmL": Vector3(-80, 0, 60), "ForearmL": Vector3(-20, 0, 0), "step": Vector3(0, -0.04, -0.4)}],
		]},
		]},
	},
	"mage": {
		# Thiago, 30 Nov: reworked. Each element has its gesture, and her Arts
		# build on them: Fire a left-palm thrust (the staff upright at her
		# side), Ice the staff swept low along the ground, Lightning the staff
		# raised to the sky and snapped down at the target, Energy a push with
		# the staff held level in both hands. Doubles and triples are bigger
		# versions; mixes flow from one gesture into the next. The staff poses
		# were measured (tip, butt, the left hand on the shaft).
		# A left-palm thrust, the body twisting into it (the staff upright at
		# her side).
		"Fire": {"len": 0.55, "impact": 0.2, "build": {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0)}, "keys": [
			[0.1, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0)}],
			[0.2, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(-85, 0, -8), "ForearmL": Vector3(-5, 0, 0), "Chest": Vector3(0, -14, 0), "lean": Vector3(4, -8, 0), "step": Vector3(0, 0, -0.12)}],
			[0.34, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(-85, 0, -8), "ForearmL": Vector3(-5, 0, 0), "Chest": Vector3(0, -14, 0), "lean": Vector3(4, -8, 0), "step": Vector3(0, 0, -0.12)}],
		]},
		# Crouched, the staff swept low along the ground from her right, out in
		# front and across.
		"Ice": {"len": 0.6, "impact": 0.22, "trail": true, "build": {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(20, 0, -45), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(60, 0, -60), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.1, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(20, 0, -45), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(60, 0, -60), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.22, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-10, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(105, 0, -30), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.36, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-20, 40, -30), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(140, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
		]},
		# The staff raised to the sky, then snapped down at the target.
		"Lightning": {"len": 0.6, "impact": 0.22, "trail": true, "build": {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Head": Vector3(-15, 0, 0), "lean": Vector3(-4, 0, 0)}, "keys": [
			[0.12, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Head": Vector3(-15, 0, 0), "lean": Vector3(-4, 0, 0)}],
			[0.22, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.1)}],
			[0.36, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.1)}],
		]},
		# The staff held level in both hands, drawn in to the chest, then pushed
		# out.
		"Energy Blast": {"len": 0.55, "impact": 0.2, "build": {"ArmR": Vector3(-15, 0, 0), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(140, 0, 90), "ArmL": Vector3(0, 0, 0), "ForearmL": Vector3(-120, 0, 0), "lean": Vector3(-3, 0, 0)}, "keys": [
			[0.1, {"ArmR": Vector3(-15, 0, 0), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(140, 0, 90), "ArmL": Vector3(0, 0, 0), "ForearmL": Vector3(-120, 0, 0), "lean": Vector3(-3, 0, 0)}],
			[0.2, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.12)}],
			[0.34, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.12)}],
		]},
		# Both hands up over her head round a growing ball (her grip down at the
		# staff's end, out of the way), then hurled two-handed.
		"Fireball": {"len": 0.75, "impact": 0.26, "build": {"ArmR": Vector3(-160, 0, -15), "ForearmR": Vector3(25, 0, 0), "WeapR": Vector3(120, 0, -30), "GripR": Vector3(-0.36, 0, 0), "ArmL": Vector3(-180, 40, 45), "ForearmL": Vector3(25, 0, 0), "Head": Vector3(-15, 0, 0), "lean": Vector3(-5, 0, 0)}, "keys": [
			[0.12, {"ArmR": Vector3(-160, 0, -15), "ForearmR": Vector3(25, 0, 0), "WeapR": Vector3(120, 0, -30), "GripR": Vector3(-0.36, 0, 0), "ArmL": Vector3(-180, 40, 45), "ForearmL": Vector3(25, 0, 0), "Head": Vector3(-15, 0, 0), "lean": Vector3(-5, 0, 0)}],
			[0.26, {"ArmR": Vector3(-60, 0, -45), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(120, 0, -30), "ArmL": Vector3(-75, 0, 25), "ForearmL": Vector3(-10, 0, 0), "lean": Vector3(10, 0, 0), "step": Vector3(0, -0.05, -0.2)}],
			[0.42, {"ArmR": Vector3(-60, 0, -45), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(120, 0, -30), "ArmL": Vector3(-75, 0, 25), "ForearmL": Vector3(-10, 0, 0), "lean": Vector3(10, 0, 0), "step": Vector3(0, -0.05, -0.2)}],
		]},
		# The Fire thrust, bigger: drawn back low, then palm and staff driven
		# down at the ground where it'll go up.
		"Inferno": {"len": 1.0, "impact": 0.35, "trail": true, "build": {"ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0), "ArmR": Vector3(25, 0, 10), "ForearmR": Vector3(-50, 0, 0), "WeapR": Vector3(20, 0, 0), "step": Vector3(0, -0.08, 0.08), "Head": Vector3(-6, 0, 0)}, "keys": [
			[0.18, {"ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0), "ArmR": Vector3(25, 0, 10), "ForearmR": Vector3(-50, 0, 0), "WeapR": Vector3(20, 0, 0), "step": Vector3(0, -0.08, 0.08), "Head": Vector3(-6, 0, 0)}],
			[0.35, {"ArmL": Vector3(-60, 0, -5), "ForearmL": Vector3(-5, 0, 0), "ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(130, 0, 0), "Chest": Vector3(16, -10, 0), "step": Vector3(0, -0.1, -0.15)}],
			[0.6, {"ArmL": Vector3(-60, 0, -5), "ForearmL": Vector3(-5, 0, 0), "ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(130, 0, 0), "Chest": Vector3(16, -10, 0), "step": Vector3(0, -0.1, -0.15)}],
		]},
		# The Ice sweep, bigger: crouched, the staff swept low in a full turn
		# about her.
		"Blizzard": {"len": 0.85, "impact": 0.28, "trail": true, "build": {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(20, 0, -45), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(60, 0, -60), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.1, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(20, 0, -45), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(60, 0, -60), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.2, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-10, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(105, 0, -30), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(0, -180, 0)}],
			[0.28, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-20, 40, -30), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(140, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(0, -360, 0)}],
			[0.5, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-20, 40, -30), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(140, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(0, -360, 0)}],
		]},
		# The Ice sweep, then the staff flicked up at the target: the spear
		# rising out of the ground.
		"Ice Spear": {"len": 0.8, "impact": 0.26, "trail": true, "build": {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(20, 0, -45), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(60, 0, -60), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.1, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(20, 0, -45), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(60, 0, -60), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.18, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-10, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(105, 0, -30), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.26, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(4, 0, 0), "step": Vector3(0, -0.03, -0.1)}],
			[0.45, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(4, 0, 0), "step": Vector3(0, -0.03, -0.1)}],
		]},
		# Raised to the sky, snapped down at the target, then drawn across as it
		# jumps.
		"Chain Lightning": {"len": 0.8, "impact": 0.25, "trail": true, "build": {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Head": Vector3(-15, 0, 0), "lean": Vector3(-4, 0, 0)}, "keys": [
			[0.12, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Head": Vector3(-15, 0, 0), "lean": Vector3(-4, 0, 0)}],
			[0.25, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Chest": Vector3(0, 12, 0), "lean": Vector3(6, 8, 0), "step": Vector3(0, -0.03, -0.1)}],
			[0.42, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Chest": Vector3(0, -12, 0), "lean": Vector3(6, -10, 0), "step": Vector3(0, -0.03, -0.1)}],
			[0.58, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Chest": Vector3(0, -12, 0), "lean": Vector3(6, -10, 0), "step": Vector3(0, -0.03, -0.1)}],
		]},
		# Lightning three times: raised and snapped down, twice; then both
		# hands, head back, and the staff brought down hard.
		"Thunder": {"hits": [
			{"len": 0.45, "impact": 0.2, "trail": true, "keys": [
				[0.12, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Head": Vector3(-20, 0, 0), "lean": Vector3(-6, 0, 0)}],
				[0.2, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(8, 10, 0), "step": Vector3(0, -0.03, -0.08)}],
			]},
			{"len": 0.4, "impact": 0.16, "trail": true, "keys": [
				[0.08, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Head": Vector3(-20, 0, 0), "lean": Vector3(-6, 0, 0)}],
				[0.16, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(8, -10, 0), "step": Vector3(0, -0.03, -0.08)}],
			]},
			{"len": 0.75, "impact": 0.25, "trail": true, "keys": [
				[0.12, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-105, 0, 75), "ForearmL": Vector3(-20, 0, 0), "lean": Vector3(-6, 0, 0), "Head": Vector3(-25, 0, 0)}],
				[0.25, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(125, 0, 0), "ArmL": Vector3(-80, -40, 60), "ForearmL": Vector3(0, 0, 0), "Chest": Vector3(18, 5, 0), "step": Vector3(0, -0.15, -0.1)}],
				[0.4, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(125, 0, 0), "ArmL": Vector3(-80, -40, 60), "ForearmL": Vector3(0, 0, 0), "Chest": Vector3(18, 5, 0), "step": Vector3(0, -0.15, -0.1)}],
			]},
		]},
		# The Energy push, again and again: the level staff driven out, back,
		# out.
		"Arcane Barrage": {"len": 0.6, "impact": 0.24, "keys": [
			[0.06, {"ArmR": Vector3(-15, 0, 0), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(140, 0, 90), "ArmL": Vector3(0, 0, 0), "ForearmL": Vector3(-120, 0, 0)}],
			[0.12, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "step": Vector3(0, 0, -0.08)}],
			[0.18, {"ArmR": Vector3(-15, 0, 0), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(140, 0, 90), "ArmL": Vector3(0, 0, 0), "ForearmL": Vector3(-120, 0, 0)}],
			[0.24, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(5, 0, 0), "step": Vector3(0, -0.02, -0.12)}],
			[0.3, {"ArmR": Vector3(-15, 0, 0), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(140, 0, 90), "ArmL": Vector3(0, 0, 0), "ForearmL": Vector3(-120, 0, 0)}],
			[0.38, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.14)}],
		]},
		# Crouched, the level staff drawn in, then one huge push with a step,
		# rocked back by it.
		"Arcane Overload": {"len": 1.0, "impact": 0.32, "build": {"ArmR": Vector3(-15, 0, 0), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(140, 0, 90), "ArmL": Vector3(0, 0, 0), "ForearmL": Vector3(-120, 0, 0), "step": Vector3(0, -0.12, 0.06), "Chest": Vector3(10, 0, 0), "Head": Vector3(6, 0, 0)}, "keys": [
			[0.18, {"ArmR": Vector3(-15, 0, 0), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(140, 0, 90), "ArmL": Vector3(0, 0, 0), "ForearmL": Vector3(-120, 0, 0), "step": Vector3(0, -0.12, 0.06), "Chest": Vector3(10, 0, 0), "Head": Vector3(6, 0, 0)}],
			[0.32, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(10, 0, 0), "step": Vector3(0, -0.06, -0.3)}],
			[0.5, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(-4, 0, 0), "step": Vector3(0, -0.02, -0.12)}],
			[0.7, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(2, 0, 0), "step": Vector3(0, -0.02, -0.12)}],
		]},
		# Fire into Energy: the palm thrust, then the level push.
		"Flare": {"len": 0.65, "impact": 0.24, "build": {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0)}, "keys": [
			[0.08, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0)}],
			[0.16, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(-85, 0, -8), "ForearmL": Vector3(-5, 0, 0), "Chest": Vector3(0, -14, 0), "lean": Vector3(4, -8, 0), "step": Vector3(0, 0, -0.12)}],
			[0.24, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.12)}],
			[0.4, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.12)}],
		]},
		# Ice into Energy: the low sweep, then up and the level push.
		"Shatter": {"len": 0.7, "impact": 0.24, "build": {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(20, 0, -45), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(60, 0, -60), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.1, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(20, 0, -45), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(60, 0, -60), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.17, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-10, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(105, 0, -30), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.24, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.12)}],
			[0.42, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.12)}],
		]},
		# Lightning into Energy: raised to the sky in both hands, charging, then
		# brought down level and pushed.
		"Overcharge": {"len": 0.8, "impact": 0.3, "trail": true, "build": {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-105, 0, 75), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(-15, 0, 0), "lean": Vector3(-4, 0, 0)}, "keys": [
			[0.15, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-105, 0, 75), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(-15, 0, 0), "lean": Vector3(-4, 0, 0)}],
			[0.3, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(8, 0, 0), "step": Vector3(0, -0.04, -0.16)}],
			[0.5, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(8, 0, 0), "step": Vector3(0, -0.04, -0.16)}],
		]},
		# Fire into Ice: the palm thrust flowing into the low sweep.
		"Steam Burst": {"len": 0.6, "impact": 0.2, "build": {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0)}, "keys": [
			[0.08, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0)}],
			[0.14, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(-85, 0, -8), "ForearmL": Vector3(-5, 0, 0), "Chest": Vector3(0, -14, 0), "lean": Vector3(4, -8, 0), "step": Vector3(0, 0, -0.12)}],
			[0.2, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-10, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(105, 0, -30), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.36, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-20, 40, -30), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(140, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
		]},
		# Fire and Lightning: the staff raised as the palm draws back, then
		# snapped down with the palm thrust.
		"Plasma": {"len": 0.7, "impact": 0.24, "trail": true, "build": {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0), "Head": Vector3(-12, 0, 0)}, "keys": [
			[0.12, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0), "Head": Vector3(-12, 0, 0)}],
			[0.24, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-85, 0, -8), "ForearmL": Vector3(-5, 0, 0), "Chest": Vector3(0, -14, 0), "lean": Vector3(4, -8, 0), "step": Vector3(0, -0.03, -0.12)}],
			[0.42, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-85, 0, -8), "ForearmL": Vector3(-5, 0, 0), "Chest": Vector3(0, -14, 0), "lean": Vector3(4, -8, 0), "step": Vector3(0, -0.03, -0.12)}],
		]},
		# Ice into Lightning: the low sweep, then up to the sky and snapped down
		# at the target.
		"Static Frost": {"len": 0.7, "impact": 0.24, "trail": true, "build": {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(20, 0, -45), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(60, 0, -60), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.07, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(20, 0, -45), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(60, 0, -60), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.13, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-10, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(105, 0, -30), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.19, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Head": Vector3(-12, 0, 0)}],
			[0.24, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.1)}],
			[0.42, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.03, -0.1)}],
		]},
		# All three: the palm thrust, the low sweep, then raised and snapped
		# down.
		"Tri-Disaster": {"len": 1.0, "impact": 0.42, "trail": true, "build": {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0)}, "keys": [
			[0.1, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0)}],
			[0.18, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(-85, 0, -8), "ForearmL": Vector3(-5, 0, 0), "Chest": Vector3(0, -14, 0), "lean": Vector3(4, -8, 0), "step": Vector3(0, 0, -0.12)}],
			[0.26, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-10, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(105, 0, -30), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.34, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Head": Vector3(-15, 0, 0), "lean": Vector3(-4, 0, 0)}],
			[0.42, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(8, 0, 0), "step": Vector3(0, -0.04, -0.14)}],
			[0.62, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(100, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "lean": Vector3(8, 0, 0), "step": Vector3(0, -0.04, -0.14)}],
		]},
		# Fire, Ice, Energy: the palm thrust, the low sweep, the level push.
		"Thermal Shock": {"len": 0.75, "impact": 0.25, "build": {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0)}, "keys": [
			[0.07, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(35, 0, 8), "ForearmL": Vector3(-95, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(0, 8, 0)}],
			[0.12, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "ArmL": Vector3(-85, 0, -8), "ForearmL": Vector3(-5, 0, 0), "Chest": Vector3(0, -14, 0), "lean": Vector3(4, -8, 0), "step": Vector3(0, 0, -0.12)}],
			[0.18, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-10, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(105, 0, -30), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.25, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(8, 0, 0), "step": Vector3(0, -0.04, -0.16)}],
			[0.45, {"ArmR": Vector3(-60, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-30, -40, -45), "ForearmL": Vector3(-60, 0, 0), "lean": Vector3(8, 0, 0), "step": Vector3(0, -0.04, -0.16)}],
		]},
		# Crouched with the staff raised in both hands, gathering; then it
		# bursts out of her, arms flung wide.
		"Nova": {"len": 0.95, "impact": 0.28, "build": {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-105, 0, 75), "ForearmL": Vector3(-20, 0, 0), "step": Vector3(0, -0.15, 0), "Chest": Vector3(12, 0, 0), "Head": Vector3(10, 0, 0)}, "keys": [
			[0.14, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-105, 0, 75), "ForearmL": Vector3(-20, 0, 0), "step": Vector3(0, -0.15, 0), "Chest": Vector3(12, 0, 0), "Head": Vector3(10, 0, 0)}],
			[0.28, {"ArmR": Vector3(-100, 0, 70), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(60, 0, 0), "ArmL": Vector3(-100, 0, -70), "ForearmL": Vector3(-10, 0, 0), "lean": Vector3(-6, 0, 0), "step": Vector3(0, 0.06, 0), "Head": Vector3(-12, 0, 0)}],
			[0.5, {"ArmR": Vector3(-100, 0, 70), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(60, 0, 0), "ArmL": Vector3(-100, 0, -70), "ForearmL": Vector3(-10, 0, 0), "lean": Vector3(-6, 0, 0), "step": Vector3(0, 0.04, 0), "Head": Vector3(-10, 0, 0)}],
		]},
		# Ice, Lightning, Energy: the low sweep, up to the sky, then the staff
		# held level over her head in both hands: everything stops.
		"Stasis": {"len": 1.0, "impact": 0.32, "build": {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-10, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(105, 0, -30), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.1, {"step": Vector3(0, -0.12, 0), "Chest": Vector3(14, 0, 0), "ArmR": Vector3(-10, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(105, 0, -30), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.2, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-25, 0, 10), "ForearmL": Vector3(-35, 0, 0), "Head": Vector3(-12, 0, 0)}],
			[0.32, {"ArmR": Vector3(-150, 0, 0), "ForearmR": Vector3(19, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-135, -40, 15), "ForearmL": Vector3(-51, 0, 0), "Head": Vector3(-10, 0, 0), "step": Vector3(0, 0.04, 0)}],
			[0.7, {"ArmR": Vector3(-150, 0, 0), "ForearmR": Vector3(19, 0, 0), "WeapR": Vector3(-40, 0, 90), "ArmL": Vector3(-135, -40, 15), "ForearmL": Vector3(-51, 0, 0), "Head": Vector3(-12, 0, 0), "step": Vector3(0, 0.03, 0)}],
		]},
		# Raised high in both hands, head back, calling it out of the sky; then
		# brought down to point at the field as it lands.
		"Meteor": {"len": 1.1, "impact": 0.38, "trail": true, "build": {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-105, 0, 75), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(-25, 0, 0), "lean": Vector3(-6, 0, 0)}, "keys": [
			[0.2, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-105, 0, 75), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(-25, 0, 0), "lean": Vector3(-6, 0, 0)}],
			[0.3, {"ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-105, 0, 75), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(-28, 0, 0), "lean": Vector3(-7, 0, 0), "step": Vector3(0, 0.04, 0)}],
			[0.38, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(125, 0, 0), "ArmL": Vector3(-80, -40, 60), "ForearmL": Vector3(0, 0, 0), "Chest": Vector3(14, 5, 0), "step": Vector3(0, -0.1, -0.12), "Head": Vector3(8, 0, 0)}],
			[0.75, {"ArmR": Vector3(-30, 0, -15), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(125, 0, 0), "ArmL": Vector3(-80, -40, 60), "ForearmL": Vector3(0, 0, 0), "Chest": Vector3(14, 5, 0), "step": Vector3(0, -0.1, -0.12), "Head": Vector3(8, 0, 0)}],
		]},
	},
	"archer": {
		# One arrow (Thiago, 30 Nov): the build-up is the hand at the quiver,
		# pulling an arrow out; set on the string, drawn to the cheek side-on,
		# let go ("Draw" and "Nock": FigureAnim's bowstring and arrow).
		"Shoot": {"len": 0.7, "impact": 0.4, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
			[0.12, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.288, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
			[0.4, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
			[0.43, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.56, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.647, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
		]},
		# Drawn far, leaning back into it and held; the release kicks her back.
		"Power Draw": {"len": 0.95, "impact": 0.55, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
			[0.14, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.36, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(-4, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "step": Vector3(0, -0.06, 0.08), "Chest": Vector3(-6, 0, 0)}],
			[0.55, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(-4, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-83, 0, 0), "Head": Vector3(2, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "step": Vector3(0, -0.06, 0.08), "Chest": Vector3(-6, 0, 0)}],
			[0.58, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(-3, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "step": Vector3(0, -0.03, 0.22), "Chest": Vector3(-8, 0, 0)}],
			[0.71, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(-3, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "step": Vector3(0, -0.03, 0.22), "Chest": Vector3(-8, 0, 0)}],
			[0.86, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
		]},
		# Aimed low, at the legs.
		"Exposing Shot": {"len": 0.7, "impact": 0.4, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
			[0.12, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.288, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(8, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "Chest": Vector3(0, 0, 14), "step": Vector3(0, -0.05, 0)}],
			[0.4, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(8, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "Chest": Vector3(0, 0, 14), "step": Vector3(0, -0.05, 0)}],
			[0.43, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(8, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "Chest": Vector3(0, 0, 14), "step": Vector3(0, -0.05, 0)}],
			[0.56, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(8, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "Chest": Vector3(0, 0, 14), "step": Vector3(0, -0.05, 0)}],
			[0.647, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
		]},
		# Two shots; the second's build-up is the reach back to the quiver.
		"Double Shot": {"hits": [
			{"len": 0.55, "impact": 0.32, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
				[0.096, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.23, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
				[0.32, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
				[0.35, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.43, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.505, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
			]},
			{"len": 0.55, "impact": 0.32, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
				[0.096, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.23, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
				[0.32, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
				[0.35, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.43, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.505, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
			]},
		]},
		# Two quick shots, then down on one knee for the last, steadied.
		"Triple Shot": {"hits": [
			{"len": 0.5, "impact": 0.28, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
				[0.084, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.202, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
				[0.28, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
				[0.31, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.38, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.455, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
			]},
			{"len": 0.5, "impact": 0.28, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
				[0.084, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.202, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
				[0.28, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
				[0.31, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.38, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.455, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
			]},
			{"len": 0.85, "impact": 0.5, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
				[0.12, {"LegL": Vector3(-80, 0, -6), "LegR": Vector3(15, 0, 8), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0), "step": Vector3(0, -0.38, 0), "ShinL": Vector3(50, 0, 0), "ShinR": Vector3(105, 0, 0)}],
				[0.34, {"LegL": Vector3(-80, 0, -6), "LegR": Vector3(15, 0, 8), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "step": Vector3(0, -0.38, 0), "ShinL": Vector3(50, 0, 0), "ShinR": Vector3(105, 0, 0)}],
				[0.5, {"LegL": Vector3(-80, 0, -6), "LegR": Vector3(15, 0, 8), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "step": Vector3(0, -0.38, 0), "ShinL": Vector3(50, 0, 0), "ShinR": Vector3(105, 0, 0)}],
				[0.53, {"LegL": Vector3(-80, 0, -6), "LegR": Vector3(15, 0, 8), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "step": Vector3(0, -0.38, 0), "ShinL": Vector3(50, 0, 0), "ShinR": Vector3(105, 0, 0)}],
				[0.64, {"LegL": Vector3(-80, 0, -6), "LegR": Vector3(15, 0, 8), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "step": Vector3(0, -0.38, 0), "ShinL": Vector3(50, 0, 0), "ShinR": Vector3(105, 0, 0)}],
				[0.76, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
			]},
		]},
		# Low and wide, the long full draw, then a step into the release.
		"Piercing Arrow": {"len": 1, "impact": 0.6, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
			[0.15, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.42, {"LegL": Vector3(-25, 0, -10), "LegR": Vector3(25, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "step": Vector3(0, -0.1, 0.12), "Chest": Vector3(4, 0, 0)}],
			[0.6, {"LegL": Vector3(-25, 0, -10), "LegR": Vector3(25, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "step": Vector3(0, -0.1, 0.12), "Chest": Vector3(4, 0, 0)}],
			[0.63, {"LegL": Vector3(-35, 0, -10), "LegR": Vector3(25, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "step": Vector3(0, -0.06, -0.2), "Chest": Vector3(10, 0, 0)}],
			[0.76, {"LegL": Vector3(-35, 0, -10), "LegR": Vector3(25, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "step": Vector3(0, -0.06, -0.2), "Chest": Vector3(10, 0, 0)}],
			[0.91, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
		]},
		# The bow twirled once as it comes up; drawn a little high, loosed
		# with a sharp turn.
		"Stunning Arrow": {"len": 0.8, "impact": 0.44, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
			[0.1, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, 120), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.2, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, 300), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.34, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-70, 40, -40), "WeapL": Vector3(55, 75, 300), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(-6, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
			[0.44, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-70, 40, -40), "WeapL": Vector3(55, 75, 300), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(-6, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
			[0.47, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -110, 0), "ArmL": Vector3(-70, 40, -40), "WeapL": Vector3(55, 75, 300), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.58, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -110, 0), "ArmL": Vector3(-70, 40, -40), "WeapL": Vector3(55, 75, 300), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.7, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
		]},
		# A crouch, a spinning leap, the shot loosed in the air, landing forward.
		"Gale Shot": {"len": 0.95, "impact": 0.42, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
			[0.15, {"LegL": Vector3(-30, 0, -10), "LegR": Vector3(30, 0, 10), "lean": Vector3(6, -35, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0), "step": Vector3(0, -0.18, 0), "ShinL": Vector3(30, 0, 0), "ShinR": Vector3(40, 0, 0)}],
			[0.34, {"LegL": Vector3(-50, 0, -10), "LegR": Vector3(-20, 0, 10), "lean": Vector3(-4, -455, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "step": Vector3(0, 0.4, 0), "ShinL": Vector3(60, 0, 0), "ShinR": Vector3(70, 0, 0)}],
			[0.42, {"LegL": Vector3(-50, 0, -10), "LegR": Vector3(-20, 0, 10), "lean": Vector3(-4, -455, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "step": Vector3(0, 0.4, 0), "ShinL": Vector3(60, 0, 0), "ShinR": Vector3(70, 0, 0)}],
			[0.45, {"LegL": Vector3(-40, 0, -10), "LegR": Vector3(-10, 0, 10), "lean": Vector3(-10, -455, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "step": Vector3(0, 0.32, 0.2), "ShinL": Vector3(50, 0, 0), "ShinR": Vector3(60, 0, 0)}],
			[0.62, {"LegL": Vector3(-25, 0, -10), "LegR": Vector3(20, 0, 10), "lean": Vector3(4, -455, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "step": Vector3(0, -0.1, 0.35), "ShinL": Vector3(40, 0, 0), "ShinR": Vector3(30, 0, 0)}],
			[0.8, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
		]},
		# Loosed high into the sky; the last bent right back.
		"Arrow Rain": {"hits": [
			{"len": 0.5, "impact": 0.3, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
				[0.09, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.216, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(-15, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "Chest": Vector3(0, 0, -17)}],
				[0.3, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(-15, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "Chest": Vector3(0, 0, -17)}],
				[0.33, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(-15, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "Chest": Vector3(0, 0, -17)}],
				[0.38, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(-15, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "Chest": Vector3(0, 0, -17)}],
				[0.455, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
			]},
			{"len": 0.5, "impact": 0.3, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
				[0.09, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.216, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(-15, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "Chest": Vector3(0, 0, -17)}],
				[0.3, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(-15, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "Chest": Vector3(0, 0, -17)}],
				[0.33, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(-15, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "Chest": Vector3(0, 0, -17)}],
				[0.38, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(-15, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "Chest": Vector3(0, 0, -17)}],
				[0.455, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
			]},
			{"len": 0.85, "impact": 0.5, "build": {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}, "keys": [
				[0.12, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
				[0.34, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(-25, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "Chest": Vector3(0, 0, -17), "step": Vector3(0, -0.06, 0.1)}],
				[0.5, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(-25, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0), "Chest": Vector3(0, 0, -17), "step": Vector3(0, -0.06, 0.1)}],
				[0.53, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(-25, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "Chest": Vector3(0, 0, -17), "step": Vector3(0, -0.04, 0.15)}],
				[0.66, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, -9), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(-25, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0), "Chest": Vector3(0, 0, -17), "step": Vector3(0, -0.04, 0.15)}],
				[0.779, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
			]},
		]},
	},
	"knight": {
		# Wyr (Thiago, 29 Nov): reworked for the new elbows, knees and waist.
		# Slash is one of three cuts, taking turns; Double Slash pairs them.
		"Slash": {"variants": [KN_CUT_RL, KN_CUT_LR, KN_CUT_OVER]},
		"Sweep": KN_CUT_LR,
		"Cleave": {"len": 0.85, "impact": 0.34, "trail": true,
			"build": {"ArmR": Vector3(-164, 0, 14), "ForearmR": Vector3(-62, 0, 0), "WeapR": Vector3(76, 0, 0), "ArmL": Vector3(-124, 0, 22), "ForearmL": Vector3(-64, 0, 0),
					"lean": Vector3(-6, -12, 0), "Chest": Vector3(-10, -14, 0), "Head": Vector3(-4, 8, 0), "step": Vector3(0, -0.04, 0.10), "LegL": Vector3(-18, 0, -4), "ShinL": Vector3(16, 0, 0), "LegR": Vector3(16, 0, 4), "ShinR": Vector3(18, 0, 0)},
			"keys": [
			[0.16, {"ArmR": Vector3(-168, 0, 16), "ForearmR": Vector3(-66, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-128, 0, 24), "ForearmL": Vector3(-68, 0, 0),
					"lean": Vector3(-7, -14, 0), "Chest": Vector3(-12, -16, 0), "Head": Vector3(-5, 10, 0), "step": Vector3(0, -0.04, 0.10), "LegL": Vector3(-18, 0, -4), "ShinL": Vector3(16, 0, 0), "LegR": Vector3(16, 0, 4), "ShinR": Vector3(18, 0, 0)}],
			[0.34, {"ArmR": Vector3(-64, 0, -24), "ForearmR": Vector3(-6, 0, 0), "WeapR": Vector3(106, 0, -14), "ArmL": Vector3(-46, 0, 26), "ForearmL": Vector3(-24, 0, 0),
					"lean": Vector3(16, 12, 0), "Chest": Vector3(8, 14, 0), "Head": Vector3(6, -6, 0), "step": Vector3(0, -0.09, -0.24), "LegL": Vector3(-38, 0, -4), "ShinL": Vector3(42, 0, 0), "LegR": Vector3(24, 0, 4), "ShinR": Vector3(20, 0, 0)}],
			[0.54, {"ArmR": Vector3(-50, 0, -34), "ForearmR": Vector3(-12, 0, 0), "WeapR": Vector3(110, 0, -20), "ArmL": Vector3(-40, 0, 28), "ForearmL": Vector3(-28, 0, 0),
					"lean": Vector3(18, 16, 0), "Chest": Vector3(10, 18, 0), "Head": Vector3(6, -8, 0), "step": Vector3(0, -0.10, -0.26), "LegL": Vector3(-40, 0, -4), "ShinL": Vector3(44, 0, 0), "LegR": Vector3(26, 0, 4), "ShinR": Vector3(22, 0, 0)}],
		]},
		"Feint": {"len": 0.65, "impact": 0.28, "trail": true, "ghost": true, "keys": [
			[0.12, {"ArmR": Vector3(-54, 0, -38), "ForearmR": Vector3(-44, 0, 0), "WeapR": Vector3(72, 0, -14), "ArmL": Vector3(-66, -24, 18), "ForearmL": Vector3(-58, 0, 0),
					"Chest": Vector3(4, 18, 0), "lean": Vector3(6, 22, 0), "Head": Vector3(0, -18, 0),
					"LegL": Vector3(-26, 0, -12), "ShinL": Vector3(34, 0, 0), "LegR": Vector3(14, 0, 10), "ShinR": Vector3(26, 0, 0), "step": Vector3(-0.18, -0.08, -0.04)}],
			[0.28, {"ArmR": Vector3(-104, 0, 22), "ForearmR": Vector3(-6, 0, 0), "WeapR": Vector3(92, 0, 12), "ArmL": Vector3(-34, -10, 16), "ForearmL": Vector3(-38, 0, 0),
					"Chest": Vector3(2, -12, 0), "lean": Vector3(4, -10, 0), "Head": Vector3(2, 8, 0),
					"LegL": Vector3(-20, 0, -4), "ShinL": Vector3(24, 0, 0), "LegR": Vector3(22, 0, 6), "ShinR": Vector3(18, 0, 0), "step": Vector3(0.06, -0.05, -0.22)}],
			[0.44, {"ArmR": Vector3(-124, 0, 32), "ForearmR": Vector3(-14, 0, 0), "WeapR": Vector3(84, 0, 16), "ArmL": Vector3(-32, -8, 16), "ForearmL": Vector3(-40, 0, 0),
					"Chest": Vector3(-2, -16, 0), "lean": Vector3(2, -14, 0), "Head": Vector3(2, 10, 0),
					"LegL": Vector3(-18, 0, -4), "ShinL": Vector3(22, 0, 0), "LegR": Vector3(20, 0, 6), "ShinR": Vector3(16, 0, 0), "step": Vector3(0.08, -0.05, -0.24)}],
		]},
		"Aurora Pulse": {"len": 0.75, "impact": 0.30, "trail": true, "keys": [
			[0.14, {"ArmL": Vector3(-78, -18, 16), "ForearmL": Vector3(-64, 0, 0), "ArmR": Vector3(22, 0, 14), "ForearmR": Vector3(-56, 0, 0), "WeapR": Vector3(24, 0, 0),
					"Chest": Vector3(2, 12, 0), "lean": Vector3(-2, 10, 0), "Head": Vector3(0, -8, 0),
					"LegL": Vector3(-14, 0, -4), "ShinL": Vector3(18, 0, 0), "LegR": Vector3(16, 0, 4), "ShinR": Vector3(20, 0, 0), "step": Vector3(0, -0.05, 0.06)}],
			[0.30, {"ArmL": Vector3(-86, -12, 14), "ForearmL": Vector3(-10, 0, 0), "ArmR": Vector3(-86, 0, -8), "ForearmR": Vector3(-4, 0, 0), "WeapR": Vector3(112, 0, 0),
					"Chest": Vector3(6, -6, 0), "lean": Vector3(12, -4, 0), "Head": Vector3(-2, 4, 0),
					"LegL": Vector3(-34, 0, -4), "ShinL": Vector3(36, 0, 0), "LegR": Vector3(24, 0, 4), "ShinR": Vector3(16, 0, 0), "step": Vector3(0, -0.07, -0.25)}],
			[0.48, {"ArmL": Vector3(-82, -10, 16), "ForearmL": Vector3(-14, 0, 0), "ArmR": Vector3(-84, 0, -10), "ForearmR": Vector3(-8, 0, 0), "WeapR": Vector3(114, 0, 0),
					"Chest": Vector3(6, -6, 0), "lean": Vector3(12, -4, 0), "Head": Vector3(-2, 4, 0),
					"LegL": Vector3(-36, 0, -4), "ShinL": Vector3(38, 0, 0), "LegR": Vector3(26, 0, 4), "ShinR": Vector3(18, 0, 0), "step": Vector3(0, -0.08, -0.27)}],
		]},
		"Counter-Cleaver": {"len": 0.85, "impact": 0.34, "trail": true, "keys": [
			[0.16, {"ArmL": Vector3(-68, -22, 16), "ForearmL": Vector3(-72, 0, 0), "ArmR": Vector3(26, 0, 14), "ForearmR": Vector3(-64, 0, 0), "WeapR": Vector3(10, 0, 0),
					"Chest": Vector3(4, 14, 0), "lean": Vector3(4, 12, 0), "Head": Vector3(0, -10, 0),
					"LegL": Vector3(-18, 0, -4), "ShinL": Vector3(24, 0, 0), "LegR": Vector3(18, 0, 4), "ShinR": Vector3(24, 0, 0), "step": Vector3(0, -0.07, 0.08)}],
			[0.34, {"ArmL": Vector3(-84, -18, 16), "ForearmL": Vector3(-12, 0, 0), "ArmR": Vector3(-88, 0, -6), "ForearmR": Vector3(-2, 0, 0), "WeapR": Vector3(114, 0, 0),
					"Chest": Vector3(8, -10, 0), "lean": Vector3(16, -8, 0), "Head": Vector3(-4, 6, 0),
					"LegL": Vector3(-42, 0, -4), "ShinL": Vector3(44, 0, 0), "LegR": Vector3(30, 0, 4), "ShinR": Vector3(20, 0, 0), "dash": 0.75, "step": Vector3(0, -0.09, -0.18)}],
			[0.54, {"ArmL": Vector3(-80, -16, 18), "ForearmL": Vector3(-16, 0, 0), "ArmR": Vector3(-86, 0, -8), "ForearmR": Vector3(-6, 0, 0), "WeapR": Vector3(116, 0, 0),
					"Chest": Vector3(8, -10, 0), "lean": Vector3(16, -8, 0), "Head": Vector3(-4, 6, 0),
					"LegL": Vector3(-44, 0, -4), "ShinL": Vector3(46, 0, 0), "LegR": Vector3(32, 0, 4), "ShinR": Vector3(22, 0, 0), "dash": 0.75, "step": Vector3(0, -0.10, -0.20)}],
		]},
		"Vanguard Cross": {"hits": [KN_CUT_LR_FAST, KN_CUT_RL_FAST]},
		"Whirlwind Sweep": {"len": 0.90, "impact": 0.34, "trail": true, "ghost": true, "keys": [
			[0.14, {"ArmR": Vector3(-86, 62, 0), "ForearmR": Vector3(-92, 0, 0), "WeapR": Vector3(26, 0, 36), "ArmL": Vector3(-44, -14, 14), "ForearmL": Vector3(-46, 0, 0),
					"Chest": Vector3(2, 16, 0), "lean": Vector3(2, 18, 0), "LegL": Vector3(-14, 0, -8), "ShinL": Vector3(22, 0, 0), "LegR": Vector3(14, 0, 8), "ShinR": Vector3(22, 0, 0), "step": Vector3(0, -0.07, 0)}],
			[0.34, {"ArmR": Vector3(-84, 0, 34), "ForearmR": Vector3(-6, 0, 0), "WeapR": Vector3(96, 0, 18), "ArmL": Vector3(-48, -16, 18), "ForearmL": Vector3(-42, 0, 0),
					"Chest": Vector3(4, -12, 0), "lean": Vector3(4, -180, 0), "LegL": Vector3(-18, 0, -8), "ShinL": Vector3(24, 0, 0), "LegR": Vector3(18, 0, 8), "ShinR": Vector3(24, 0, 0), "step": Vector3(0, -0.08, -0.10)}],
			[0.54, {"ArmR": Vector3(-76, 0, 44), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(98, 0, 22), "ArmL": Vector3(-50, -18, 20), "ForearmL": Vector3(-44, 0, 0),
					"Chest": Vector3(4, -16, 0), "lean": Vector3(4, -360, 0), "LegL": Vector3(-16, 0, -8), "ShinL": Vector3(22, 0, 0), "LegR": Vector3(16, 0, 8), "ShinR": Vector3(22, 0, 0), "step": Vector3(0, -0.07, -0.12)}],
		]},
		"Bulwark Slam": {"len": 0.95, "impact": 0.36, "trail": true, "keys": [
			[0.16, {"ArmL": Vector3(-54, -22, 14), "ForearmL": Vector3(-84, 0, 0), "ArmR": Vector3(-148, 0, 36), "ForearmR": Vector3(-52, 0, 0), "WeapR": Vector3(48, 0, 0),
					"Chest": Vector3(-2, 14, 0), "lean": Vector3(-2, 12, 0), "LegL": Vector3(-14, 0, -6), "ShinL": Vector3(20, 0, 0), "LegR": Vector3(14, 0, 6), "ShinR": Vector3(20, 0, 0), "step": Vector3(0, -0.06, 0.06)}],
			[0.36, {"ArmL": Vector3(-88, -22, 16), "ForearmL": Vector3(-10, 0, 0), "ArmR": Vector3(-52, 0, -42), "ForearmR": Vector3(-14, 0, 0), "WeapR": Vector3(104, 0, -22),
					"Chest": Vector3(6, -12, 0), "lean": Vector3(8, -10, 0), "LegL": Vector3(-32, 0, -6), "ShinL": Vector3(36, 0, 0), "LegR": Vector3(24, 0, 6), "ShinR": Vector3(22, 0, 0), "step": Vector3(0, -0.10, -0.22)}],
			[0.60, {"ArmL": Vector3(-74, -24, 18), "ForearmL": Vector3(-42, 0, 0), "ArmR": Vector3(-34, 0, -24), "ForearmR": Vector3(-24, 0, 0), "WeapR": Vector3(86, 0, -14),
					"Chest": Vector3(4, -6, 0), "lean": Vector3(4, -4, 0), "LegL": Vector3(-28, 0, -6), "ShinL": Vector3(34, 0, 0), "LegR": Vector3(22, 0, 6), "ShinR": Vector3(24, 0, 0), "step": Vector3(0, -0.10, -0.22)}],
		]},
		"Phalanx Breaker": {"hits": [
			{"len": 0.42, "impact": 0.16, "trail": true, "keys": [
				[0.08, {"ArmR": Vector3(34, 0, 10), "ForearmR": Vector3(-58, 0, 0), "WeapR": Vector3(4, 0, 0), "ArmL": Vector3(-56, -20, 16), "ForearmL": Vector3(-48, 0, 0),
						"Chest": Vector3(2, -8, 0), "lean": Vector3(-2, -6, 0), "step": Vector3(0, -0.04, 0.06)}],
				[0.16, {"ArmR": Vector3(-84, 0, -4), "ForearmR": Vector3(-2, 0, 0), "WeapR": Vector3(114, 0, 0), "ArmL": Vector3(-34, -12, 18), "ForearmL": Vector3(-42, 0, 0),
						"Chest": Vector3(4, 8, 0), "lean": Vector3(10, 6, 0), "step": Vector3(0, -0.06, -0.22)}],
				[0.28, {"ArmR": Vector3(-84, 0, -6), "ForearmR": Vector3(-6, 0, 0), "WeapR": Vector3(114, 0, 0), "ArmL": Vector3(-34, -12, 18), "ForearmL": Vector3(-42, 0, 0),
						"Chest": Vector3(4, 8, 0), "lean": Vector3(10, 6, 0), "step": Vector3(0, -0.06, -0.22)}],
			]},
			{"len": 0.42, "impact": 0.16, "keys": [
				[0.08, {"ArmL": Vector3(-52, -20, 14), "ForearmL": Vector3(-82, 0, 0), "ArmR": Vector3(-30, 0, 14), "ForearmR": Vector3(-46, 0, 0),
						"Chest": Vector3(2, 10, 0), "lean": Vector3(0, 8, 0)}],
				[0.16, {"ArmL": Vector3(-88, -22, 16), "ForearmL": Vector3(-8, 0, 0), "ArmR": Vector3(-24, 0, 16), "ForearmR": Vector3(-44, 0, 0),
						"Chest": Vector3(4, -12, 0), "lean": Vector3(6, -10, 0), "step": Vector3(0, -0.06, -0.20)}],
				[0.28, {"ArmL": Vector3(-84, -20, 18), "ForearmL": Vector3(-14, 0, 0), "ArmR": Vector3(-24, 0, 16), "ForearmR": Vector3(-44, 0, 0),
						"Chest": Vector3(4, -10, 0), "lean": Vector3(6, -8, 0), "step": Vector3(0, -0.06, -0.20)}],
			]},
			KN_CUT_LR_FAST,
		]},
		"Sundering Cleave": {"len": 1.10, "impact": 0.36, "trail": true, "ghost": true,
			"build": {"ArmR": Vector3(-170, 0, 8), "ForearmR": Vector3(-70, 0, 0), "WeapR": Vector3(82, 0, 0), "ArmL": Vector3(-148, 0, 24), "ForearmL": Vector3(-76, 0, 0),
					"lean": Vector3(-6, -6, 0), "Chest": Vector3(-10, -8, 0), "Head": Vector3(-6, 0, 0), "step": Vector3(0, -0.04, 0.10), "LegL": Vector3(-18, 0, 0), "ShinL": Vector3(16, 0, 0), "LegR": Vector3(14, 0, 0)},
			"keys": [
			[0.18, {"ArmR": Vector3(-174, 0, 8), "ForearmR": Vector3(-74, 0, 0), "WeapR": Vector3(86, 0, 0), "ArmL": Vector3(-152, 0, 26), "ForearmL": Vector3(-80, 0, 0),
					"lean": Vector3(-7, -8, 0), "Chest": Vector3(-12, -10, 0), "Head": Vector3(-6, 0, 0), "step": Vector3(0, -0.04, 0.10), "LegL": Vector3(-18, 0, 0), "ShinL": Vector3(16, 0, 0), "LegR": Vector3(14, 0, 0)}],
			[0.36, {"ArmR": Vector3(-60, 0, -12), "ForearmR": Vector3(-6, 0, 0), "WeapR": Vector3(108, 0, 0), "ArmL": Vector3(-52, 0, 30), "ForearmL": Vector3(-18, 0, 0),
					"lean": Vector3(20, 8, 0), "Head": Vector3(8, 0, 0), "step": Vector3(0, -0.10, -0.25), "dash": 0.5, "LegL": Vector3(-42, 0, 0), "ShinL": Vector3(48, 0, 0), "LegR": Vector3(24, 0, 0), "ShinR": Vector3(28, 0, 0)}],
			[0.64, {"ArmR": Vector3(-54, 0, -14), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(112, 0, 0), "ArmL": Vector3(-48, 0, 32), "ForearmL": Vector3(-22, 0, 0),
					"lean": Vector3(22, 10, 0), "Head": Vector3(10, 0, 0), "step": Vector3(0, -0.11, -0.27), "dash": 0.5, "LegL": Vector3(-44, 0, 0), "ShinL": Vector3(50, 0, 0), "LegR": Vector3(26, 0, 0), "ShinR": Vector3(30, 0, 0)}],
		]},
		"Earthsplitter": {"hits": [
			KN_CUT_LR_FAST,
			{"len": 0.42, "impact": 0.16, "keys": [
				[0.08, {"ArmL": Vector3(-52, -20, 14), "ForearmL": Vector3(-82, 0, 0), "ArmR": Vector3(-150, 0, 20), "ForearmR": Vector3(-50, 0, 0), "WeapR": Vector3(60, 0, 0)}],
				[0.16, {"ArmL": Vector3(-88, -22, 16), "ForearmL": Vector3(-8, 0, 0), "ArmR": Vector3(-158, 0, 16), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(70, 0, 0), "step": Vector3(0, -0.06, -0.16)}],
				[0.28, {"ArmL": Vector3(-82, -20, 18), "ForearmL": Vector3(-14, 0, 0), "ArmR": Vector3(-164, 0, 12), "ForearmR": Vector3(-66, 0, 0), "WeapR": Vector3(76, 0, 0), "step": Vector3(0, -0.06, -0.16)}],
			]},
			{"len": 0.72, "impact": 0.30, "trail": true, "ghost": true, "keys": [
				[0.14, {"ArmR": Vector3(-172, 0, 6), "ForearmR": Vector3(-72, 0, 0), "WeapR": Vector3(84, 0, 0), "ArmL": Vector3(-152, 0, 24), "ForearmL": Vector3(-76, 0, 0),
						"lean": Vector3(-8, 0, 0), "step": Vector3(0, 0.28, 0), "LegL": Vector3(-36, 0, 0), "ShinL": Vector3(50, 0, 0), "LegR": Vector3(-18, 0, 0), "ShinR": Vector3(45, 0, 0)}],
				[0.30, {"ArmR": Vector3(-58, 0, -10), "ForearmR": Vector3(-6, 0, 0), "WeapR": Vector3(108, 0, 0), "ArmL": Vector3(-50, 0, 28), "ForearmL": Vector3(-18, 0, 0),
						"lean": Vector3(22, 0, 0), "step": Vector3(0, -0.14, -0.22), "LegL": Vector3(-48, 0, 0), "ShinL": Vector3(56, 0, 0), "LegR": Vector3(24, 0, 0), "ShinR": Vector3(36, 0, 0)}],
				[0.52, {"ArmR": Vector3(-54, 0, -12), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(112, 0, 0), "ArmL": Vector3(-46, 0, 30), "ForearmL": Vector3(-22, 0, 0),
						"lean": Vector3(22, 0, 0), "step": Vector3(0, -0.14, -0.22), "LegL": Vector3(-48, 0, 0), "ShinL": Vector3(56, 0, 0), "LegR": Vector3(24, 0, 0), "ShinR": Vector3(36, 0, 0)}],
			]},
		]},
		"Gale Disengage": {"hits": [
			KN_CUT_RL_FAST,
			{"len": 0.55, "impact": 0.22, "trail": true, "ghost": true, "keys": [
				[0.10, {"ArmR": Vector3(-40, 0, -44), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(84, 0, -12), "ArmL": Vector3(-64, -20, 18), "ForearmL": Vector3(-52, 0, 0),
						"lean": Vector3(10, 14, 0), "step": Vector3(0, -0.12, -0.06), "LegL": Vector3(-34, 0, 0), "ShinL": Vector3(46, 0, 0), "LegR": Vector3(18, 0, 0), "ShinR": Vector3(36, 0, 0)}],
				[0.22, {"ArmR": Vector3(-118, 0, 26), "ForearmR": Vector3(-8, 0, 0), "WeapR": Vector3(82, 0, 12), "ArmL": Vector3(-32, -8, 16), "ForearmL": Vector3(-34, 0, 0),
						"lean": Vector3(-12, -10, 0), "step": Vector3(0, 0.24, 0.32), "LegL": Vector3(-24, 0, 0), "ShinL": Vector3(38, 0, 0), "LegR": Vector3(-12, 0, 0), "ShinR": Vector3(44, 0, 0)}],
				[0.38, {"ArmR": Vector3(-92, 0, 18), "ForearmR": Vector3(-18, 0, 0), "WeapR": Vector3(76, 0, 8), "ArmL": Vector3(-44, -14, 18), "ForearmL": Vector3(-42, 0, 0),
						"lean": Vector3(4, -4, 0), "step": Vector3(0, -0.06, 0.36), "LegL": Vector3(-28, 0, 0), "ShinL": Vector3(34, 0, 0), "LegR": Vector3(20, 0, 0), "ShinR": Vector3(26, 0, 0)}],
			]},
		]},
		"Mirage Sever": {"hits": [
			KN_CUT_LR_FAST,
			KN_CUT_RL_EDGE,
			{"len": 0.56, "impact": 0.22, "trail": true, "ghost": true, "keys": [
				[0.10, {"ArmR": Vector3(32, 0, 12), "ForearmR": Vector3(-58, 0, 0), "WeapR": Vector3(0, 0, 0), "ArmL": Vector3(-60, -22, 18), "ForearmL": Vector3(-50, 0, 0),
						"Chest": Vector3(4, -10, 0), "lean": Vector3(6, -8, 0), "step": Vector3(0, -0.08, 0.08)}],
				[0.22, {"ArmR": Vector3(-88, 0, -4), "ForearmR": Vector3(-2, 0, 0), "WeapR": Vector3(114, 0, 0), "ArmL": Vector3(-22, -6, 22), "ForearmL": Vector3(-36, 0, 0),
						"Chest": Vector3(8, 10, 0), "lean": Vector3(18, 6, 0), "dash": 1.0, "LegL": Vector3(-46, 0, -4), "ShinL": Vector3(44, 0, 0), "LegR": Vector3(34, 0, 4), "ShinR": Vector3(22, 0, 0)}],
				[0.38, {"ArmR": Vector3(-88, 0, -6), "ForearmR": Vector3(-6, 0, 0), "WeapR": Vector3(114, 0, 0), "ArmL": Vector3(-22, -6, 22), "ForearmL": Vector3(-38, 0, 0),
						"Chest": Vector3(8, 10, 0), "lean": Vector3(18, 6, 0), "dash": 1.0, "LegL": Vector3(-46, 0, -4), "ShinL": Vector3(44, 0, 0), "LegR": Vector3(34, 0, 4), "ShinR": Vector3(22, 0, 0)}],
			]},
		]},
		"Resonance Nova": {"len": 1.15, "impact": 0.42, "trail": true, "ghost": true, "keys": [
			[0.18, {"ArmL": Vector3(-82, -16, 14), "ForearmL": Vector3(-68, 0, 0), "ArmR": Vector3(-148, 0, 28), "ForearmR": Vector3(-52, 0, 0), "WeapR": Vector3(58, 0, 0),
					"Chest": Vector3(-4, -12, 0), "lean": Vector3(-4, -10, 0), "step": Vector3(0, -0.08, 0)}],
			[0.42, {"ArmL": Vector3(-86, -10, 14), "ForearmL": Vector3(-8, 0, 0), "ArmR": Vector3(-78, 0, -24), "ForearmR": Vector3(-6, 0, 0), "WeapR": Vector3(104, 0, -14),
					"Chest": Vector3(6, 12, 0), "lean": Vector3(8, -180, 0), "step": Vector3(0, -0.10, -0.14)}],
			[0.72, {"ArmL": Vector3(-80, -12, 16), "ForearmL": Vector3(-14, 0, 0), "ArmR": Vector3(-68, 0, -34), "ForearmR": Vector3(-12, 0, 0), "WeapR": Vector3(108, 0, -20),
					"Chest": Vector3(6, 16, 0), "lean": Vector3(8, -360, 0), "step": Vector3(0, -0.10, -0.16)}],
		]},
		"Oathblade": {"hits": [
			KN_CUT_RL_EDGE,
			KN_CUT_RISE,
			{"len": 0.72, "impact": 0.30, "trail": true, "ghost": true, "keys": [
				[0.14, {"ArmL": Vector3(-84, -14, 14), "ForearmL": Vector3(-60, 0, 0), "ArmR": Vector3(-168, 0, 8), "ForearmR": Vector3(-62, 0, 0), "WeapR": Vector3(80, 0, 0),
						"Chest": Vector3(-8, -8, 0), "lean": Vector3(-6, -6, 0), "step": Vector3(0, -0.06, 0.08)}],
				[0.30, {"ArmL": Vector3(-86, -10, 14), "ForearmL": Vector3(-8, 0, 0), "ArmR": Vector3(-76, 0, -8), "ForearmR": Vector3(-4, 0, 0), "WeapR": Vector3(110, 0, 0),
						"Chest": Vector3(8, 8, 0), "lean": Vector3(18, 6, 0), "dash": 0.85, "LegL": Vector3(-44, 0, -4), "ShinL": Vector3(46, 0, 0), "LegR": Vector3(28, 0, 4), "ShinR": Vector3(20, 0, 0), "step": Vector3(0, -0.10, -0.18)}],
				[0.50, {"ArmL": Vector3(-82, -12, 16), "ForearmL": Vector3(-12, 0, 0), "ArmR": Vector3(-72, 0, -10), "ForearmR": Vector3(-8, 0, 0), "WeapR": Vector3(112, 0, 0),
						"Chest": Vector3(8, 10, 0), "lean": Vector3(18, 8, 0), "dash": 0.85, "LegL": Vector3(-46, 0, -4), "ShinL": Vector3(48, 0, 0), "LegR": Vector3(30, 0, 4), "ShinR": Vector3(22, 0, 0), "step": Vector3(0, -0.10, -0.20)}],
			]},
		]},

		"Thrust": {"len": 0.48, "impact": 0.18, "trail": true, "keys": [
			# fencer's coil-and-impale: elbow chambered low behind the hip, shield tucked in,
			# then driven straight through on the front knee with dead-level blade alignment
			[0.10, {"ArmR": Vector3(40, 0, 10), "ForearmR": Vector3(-62, 0, 0), "WeapR": Vector3(0, 0, 0),
					"ArmL": Vector3(-56, -20, 18), "ForearmL": Vector3(-46, 0, 0),
					"Chest": Vector3(2, -10, 0), "lean": Vector3(-4, -8, 0), "Head": Vector3(0, 8, 0),
					"LegL": Vector3(-14, 0, -4), "ShinL": Vector3(18, 0, 0), "LegR": Vector3(16, 0, 4), "ShinR": Vector3(20, 0, 0), "step": Vector3(0, -0.04, 0.09)}],
			[0.18, {"ArmR": Vector3(-82, 0, -4), "ForearmR": Vector3(-2, 0, 0), "WeapR": Vector3(116, 0, 0),
					"ArmL": Vector3(-24, -8, 22), "ForearmL": Vector3(-36, 0, 0),
					"Chest": Vector3(5, 8, 0), "lean": Vector3(12, 4, 0), "Head": Vector3(-2, -4, 0),
					"LegL": Vector3(-32, 0, -4), "ShinL": Vector3(34, 0, 0), "LegR": Vector3(24, 0, 4), "ShinR": Vector3(16, 0, 0), "step": Vector3(0, -0.06, -0.26)}],
			[0.31, {"ArmR": Vector3(-84, 0, -6), "ForearmR": Vector3(-5, 0, 0), "WeapR": Vector3(118, 0, 0),
					"ArmL": Vector3(-20, -6, 24), "ForearmL": Vector3(-38, 0, 0),
					"Chest": Vector3(6, 10, 0), "lean": Vector3(13, 6, 0), "Head": Vector3(-2, -6, 0),
					"LegL": Vector3(-35, 0, -4), "ShinL": Vector3(38, 0, 0), "LegR": Vector3(26, 0, 4), "ShinR": Vector3(18, 0, 0), "step": Vector3(0, -0.08, -0.29)}],
		]},
		"Guard Strike": {"len": 0.48, "impact": 0.18, "keys": [
			# shield loaded tight against the ribs with knees coiled, then punched out
			# with full shoulder torque and a solid front-foot plant
			[0.10, {"ArmL": Vector3(-50, -20, 12), "ForearmL": Vector3(-88, 0, 0), "ArmR": Vector3(14, 0, 22), "ForearmR": Vector3(-42, 0, 0), "WeapR": Vector3(32, 0, -24),
					"Chest": Vector3(2, 12, 0), "lean": Vector3(-2, 10, 0), "Head": Vector3(0, -8, 0),
					"LegL": Vector3(-10, 0, -4), "ShinL": Vector3(16, 0, 0), "LegR": Vector3(16, 0, 4), "ShinR": Vector3(20, 0, 0), "step": Vector3(0, -0.05, 0.06)}],
			[0.18, {"ArmL": Vector3(-90, -22, 16), "ForearmL": Vector3(-6, 0, 0), "ArmR": Vector3(22, 0, 24), "ForearmR": Vector3(-48, 0, 0), "WeapR": Vector3(26, 0, -26),
					"Chest": Vector3(6, -14, 0), "lean": Vector3(6, -12, 0), "Head": Vector3(-2, 8, 0),
					"LegL": Vector3(-30, 0, -4), "ShinL": Vector3(32, 0, 0), "LegR": Vector3(22, 0, 4), "ShinR": Vector3(14, 0, 0), "step": Vector3(0, -0.07, -0.24), "dash": 0.22}],
			[0.32, {"ArmL": Vector3(-88, -22, 18), "ForearmL": Vector3(-12, 0, 0), "ArmR": Vector3(20, 0, 22), "ForearmR": Vector3(-46, 0, 0), "WeapR": Vector3(28, 0, -26),
					"Chest": Vector3(8, -13, 0), "lean": Vector3(5, -10, 0), "Head": Vector3(-2, 8, 0),
					"LegL": Vector3(-32, 0, -4), "ShinL": Vector3(36, 0, 0), "LegR": Vector3(24, 0, 4), "ShinR": Vector3(16, 0, 0), "step": Vector3(0, -0.09, -0.26), "dash": 0.22}],
		]},
		"Double Slash": {"combos": [
			[KN_CUT_RL_FAST, KN_CUT_LR_FAST], [KN_CUT_LR_FAST, KN_CUT_RL_FAST],
			[KN_CUT_RL_FAST, KN_CUT_OVER_FAST], [KN_CUT_OVER_FAST, KN_CUT_RL_FAST],
			[KN_CUT_LR_FAST, KN_CUT_OVER_FAST], [KN_CUT_RL_FAST, KN_CUT_RISE],
		]},
		"Lunge": {"len": 0.82, "impact": 0.32, "trail": true, "keys": [
			[0.18, {"ArmR": Vector3(28, 0, 12), "ForearmR": Vector3(-58, 0, 0), "WeapR": Vector3(-8, 0, 0),
					"ArmL": Vector3(-64, -24, 20), "ForearmL": Vector3(-52, 0, 0),
					"Chest": Vector3(6, -10, 0), "lean": Vector3(16, -6, 0), "Head": Vector3(-6, 6, 0),
					"step": Vector3(0, -0.12, 0.10), "LegL": Vector3(-32, 0, -4), "ShinL": Vector3(40, 0, 0), "LegR": Vector3(28, 0, 4), "ShinR": Vector3(36, 0, 0)}],
			[0.32, {"ArmR": Vector3(-90, 0, -4), "ForearmR": Vector3(-2, 0, 0), "WeapR": Vector3(112, 0, 0),
					"ArmL": Vector3(-20, -6, 24), "ForearmL": Vector3(-38, 0, 0),
					"Chest": Vector3(8, 10, 0), "lean": Vector3(24, 6, 0), "Head": Vector3(-10, -6, 0),
					"dash": 1.0, "step": Vector3(0, -0.10, 0.0), "LegL": Vector3(-50, 0, -4), "ShinL": Vector3(46, 0, 0), "LegR": Vector3(38, 0, 4), "ShinR": Vector3(22, 0, 0)}],
			[0.52, {"ArmR": Vector3(-92, 0, -6), "ForearmR": Vector3(-5, 0, 0), "WeapR": Vector3(114, 0, 0),
					"ArmL": Vector3(-16, -4, 26), "ForearmL": Vector3(-40, 0, 0),
					"Chest": Vector3(10, 12, 0), "lean": Vector3(22, 8, 0), "Head": Vector3(-8, -8, 0),
					"dash": 1.0, "step": Vector3(0, -0.12, 0.0), "LegL": Vector3(-52, 0, -4), "ShinL": Vector3(50, 0, 0), "LegR": Vector3(40, 0, 4), "ShinR": Vector3(24, 0, 0)}],
		]},
		"Shield Rush": {"hits": [
			# hunkered behind the shield, a charge, the shield slammed in...
			{"len": 0.5, "impact": 0.28, "keys": [
				[0.12, {"ArmL": Vector3(-72, -25, 20), "ForearmL": Vector3(-55, 0, 0), "ArmR": Vector3(-25, 0, 15), "ForearmR": Vector3(-50, 0, 0),
						"lean": Vector3(16, 0, 0), "step": Vector3(0, -0.08, 0), "Head": Vector3(-8, 0, 0)}],
				[0.28, {"ArmL": Vector3(-88, -20, 15), "ForearmL": Vector3(-12, 0, 0), "ArmR": Vector3(-25, 0, 15), "ForearmR": Vector3(-50, 0, 0),
						"lean": Vector3(12, 0, 0), "dash": 0.9, "LegL": Vector3(-40, 0, 0), "LegR": Vector3(30, 0, 0), "ShinL": Vector3(25, 0, 0), "ShinR": Vector3(30, 0, 0)}],
				[0.4, {"ArmL": Vector3(-86, -20, 15), "ForearmL": Vector3(-15, 0, 0), "ArmR": Vector3(-25, 0, 15), "ForearmR": Vector3(-50, 0, 0),
						"lean": Vector3(10, 0, 0), "dash": 0.9}],
			]},
			# ...then the sword comes round from behind it
			{"len": 0.55, "impact": 0.2, "trail": true, "keys": [
				[0.1, {"ArmL": Vector3(-75, -25, 20), "ForearmL": Vector3(-45, 0, 0), "ArmR": Vector3(-150, 0, 40), "ForearmR": Vector3(-50, 0, 0), "WeapR": Vector3(55, 0, 0),
						"Chest": Vector3(0, -12, 0), "lean": Vector3(0, -8, 0), "dash": 0.9}],
				[0.2, {"ArmL": Vector3(-55, -20, 15), "ForearmL": Vector3(-35, 0, 0), "ArmR": Vector3(-85, 0, -15), "ForearmR": Vector3(-5, 0, 0), "WeapR": Vector3(100, 0, -15),
						"Chest": Vector3(0, 8, 0), "lean": Vector3(4, 6, 0), "dash": 1.0, "step": Vector3(0, -0.04, -0.15)}],
				[0.32, {"ArmL": Vector3(-55, -20, 15), "ForearmL": Vector3(-35, 0, 0), "ArmR": Vector3(-45, 0, -50), "ForearmR": Vector3(-15, 0, 0), "WeapR": Vector3(105, 0, -25),
						"Chest": Vector3(0, 14, 0), "lean": Vector3(6, 10, 0), "dash": 1.0, "step": Vector3(0, -0.04, -0.15)}],
			]},
		]},
		"Shield Wall": {"len": 0.95, "impact": 0.3, "keys": [
			# feet planted wide, the shield held out to the side; swept round
			# in a full circle; then set square in front, braced
			[0.14, {"LegL": Vector3(-8, 0, -12), "LegR": Vector3(8, 0, 12), "ShinL": Vector3(22, 0, 0), "ShinR": Vector3(22, 0, 0), "step": Vector3(0, -0.1, 0),
					"ArmL": Vector3(-80, 0, -35), "ForearmL": Vector3(-10, 0, 0), "ArmR": Vector3(-20, 0, 15), "ForearmR": Vector3(-40, 0, 0), "Chest": Vector3(0, 12, 0), "lean": Vector3(0, 15, 0)}],
			[0.3, {"LegL": Vector3(-8, 0, -12), "LegR": Vector3(8, 0, 12), "ShinL": Vector3(22, 0, 0), "ShinR": Vector3(22, 0, 0), "step": Vector3(0, -0.1, 0),
					"ArmL": Vector3(-82, 0, -35), "ForearmL": Vector3(-10, 0, 0), "ArmR": Vector3(-20, 0, 15), "ForearmR": Vector3(-40, 0, 0), "Chest": Vector3(0, -10, 0), "lean": Vector3(0, -150, 0)}],
			[0.46, {"LegL": Vector3(-8, 0, -12), "LegR": Vector3(8, 0, 12), "ShinL": Vector3(22, 0, 0), "ShinR": Vector3(22, 0, 0), "step": Vector3(0, -0.1, 0),
					"ArmL": Vector3(-82, 0, -35), "ForearmL": Vector3(-10, 0, 0), "ArmR": Vector3(-20, 0, 15), "ForearmR": Vector3(-40, 0, 0), "Chest": Vector3(0, -10, 0), "lean": Vector3(0, -300, 0)}],
			[0.6, {"LegL": Vector3(-14, 0, -10), "LegR": Vector3(10, 0, 10), "ShinL": Vector3(25, 0, 0), "ShinR": Vector3(22, 0, 0), "step": Vector3(0, -0.1, 0),
					"ArmL": Vector3(-72, -25, 20), "ForearmL": Vector3(-45, 0, 0), "ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-35, 0, 0), "Chest": Vector3(3, 0, 0), "lean": Vector3(0, -360, 0)}],
			[0.8, {"LegL": Vector3(-14, 0, -10), "LegR": Vector3(10, 0, 10), "ShinL": Vector3(25, 0, 0), "ShinR": Vector3(22, 0, 0), "step": Vector3(0, -0.1, 0),
					"ArmL": Vector3(-72, -25, 20), "ForearmL": Vector3(-45, 0, 0), "ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-35, 0, 0), "Chest": Vector3(3, 0, 0), "lean": Vector3(0, -360, 0)}],
		]},
		"Smash": {"len": 1.45, "impact": 0.3, "trail": true,
			# both hands on the hilt, raised high, the back arched; a step in
			# and a crushing blow straight down, knees bending into it; a beat
			# down there; then back up
			"build": {"ArmR": Vector3(-172, 0, -12), "ForearmR": Vector3(-75, 0, 0), "WeapR": Vector3(85, 0, 0), "ArmL": Vector3(-158, 0, 28), "ForearmL": Vector3(-85, 0, 0),
					"lean": Vector3(-6, 0, 0), "Chest": Vector3(-12, 0, 0), "Head": Vector3(-8, 0, 0), "step": Vector3(0, -0.04, 0.12), "LegL": Vector3(-20, 0, 0), "ShinL": Vector3(15, 0, 0), "LegR": Vector3(14, 0, 0)},
			"keys": [
			[0.16, {"ArmR": Vector3(-176, 0, -12), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(90, 0, 0), "ArmL": Vector3(-160, 0, 28), "ForearmL": Vector3(-88, 0, 0),
					"lean": Vector3(-7, 0, 0), "Chest": Vector3(-14, 0, 0), "Head": Vector3(-8, 0, 0), "step": Vector3(0, -0.04, 0.12), "LegL": Vector3(-20, 0, 0), "ShinL": Vector3(15, 0, 0), "LegR": Vector3(14, 0, 0)}],
			[0.3, {"ArmR": Vector3(-62, 0, -10), "ForearmR": Vector3(-5, 0, 0), "WeapR": Vector3(110, 0, 0), "ArmL": Vector3(-55, 0, 32), "ForearmL": Vector3(-15, 0, 0),
					"lean": Vector3(22, 0, 0), "Head": Vector3(10, 0, 0), "step": Vector3(0, -0.1, -0.25), "dash": 0.6, "LegL": Vector3(-45, 0, 0), "ShinL": Vector3(50, 0, 0), "LegR": Vector3(25, 0, 0), "ShinR": Vector3(30, 0, 0)}],
			[0.58, {"ArmR": Vector3(-56, 0, -12), "ForearmR": Vector3(-8, 0, 0), "WeapR": Vector3(116, 0, 0), "ArmL": Vector3(-52, 0, 34), "ForearmL": Vector3(-18, 0, 0),
					"lean": Vector3(24, 0, 0), "Head": Vector3(12, 0, 0), "step": Vector3(0, -0.125, -0.27), "dash": 0.6, "LegL": Vector3(-48, 0, 0), "ShinL": Vector3(56, 0, 0), "LegR": Vector3(27, 0, 0), "ShinR": Vector3(34, 0, 0)}],
			[0.9, {"ArmR": Vector3(-35, 0, 10), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(20, 0, 0), "ArmL": Vector3(-40, 0, 10), "ForearmL": Vector3(-30, 0, 0),
					"lean": Vector3(6, 0, 0), "step": Vector3(0, -0.04, -0.1), "dash": 0.3}],
			[1.15, {"ArmR": Vector3(-20, 0, 8), "ForearmR": Vector3(-20, 0, 0), "ArmL": Vector3(-25, 0, 5), "ForearmL": Vector3(-20, 0, 0), "lean": Vector3(2, 0, 0), "dash": 0.1}],
		]},
		"Crusader's Edge": {"hits": [
			# a forehand cut stepping in...
			KN_CUT_RL_EDGE,
			# ...a backhand cross cut...
			KN_CUT_LR_FAST,
			# ...then a crouch, a leap with the sword overhead, and down onto
			# one knee driving it into the enemy; up again
			{"len": 1.0, "impact": 0.5, "trail": true, "ghost": true, "keys": [
				[0.18, {"lean": Vector3(12, 0, 0), "step": Vector3(0, -0.16, 0), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(55, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(55, 0, 0),
						"ArmR": Vector3(-165, 0, 5), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(80, 0, 0), "ArmL": Vector3(-110, 0, 20), "ForearmL": Vector3(-50, 0, 0)}],
				[0.36, {"lean": Vector3(-6, 0, 0), "Chest": Vector3(-10, 0, 0), "step": Vector3(0, 0.75, 0), "dash": 0.6, "LegL": Vector3(-60, 0, 0), "ShinL": Vector3(75, 0, 0), "LegR": Vector3(-10, 0, 0), "ShinR": Vector3(60, 0, 0),
						"ArmR": Vector3(-178, 0, 0), "ForearmR": Vector3(-80, 0, 0), "WeapR": Vector3(90, 0, 0), "ArmL": Vector3(-150, 0, 25), "ForearmL": Vector3(-70, 0, 0), "Head": Vector3(-6, 0, 0)}],
				[0.5, {"lean": Vector3(14, 0, 0), "step": Vector3(0, -0.25, 0), "dash": 0.9, "LegL": Vector3(-82, 0, -4), "ShinL": Vector3(82, 0, 0), "LegR": Vector3(6, 0, 4), "ShinR": Vector3(92, 0, 0),
						"ArmR": Vector3(-55, 0, -5), "ForearmR": Vector3(-5, 0, 0), "WeapR": Vector3(110, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-30, 0, 0), "Head": Vector3(8, 0, 0)}],
				[0.72, {"lean": Vector3(16, 0, 0), "step": Vector3(0, -0.27, -0.03), "dash": 0.9, "LegL": Vector3(-84, 0, -4), "ShinL": Vector3(86, 0, 0), "LegR": Vector3(8, 0, 4), "ShinR": Vector3(95, 0, 0),
						"ArmR": Vector3(-52, 0, -7), "ForearmR": Vector3(-8, 0, 0), "WeapR": Vector3(114, 0, 0), "ArmL": Vector3(-38, 0, 22), "ForearmL": Vector3(-34, 0, 0), "Head": Vector3(10, 0, 0)}],
				[0.88, {"lean": Vector3(4, 0, 0), "step": Vector3(0, -0.08, 0), "dash": 0.9, "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(8, 0, 0), "ShinR": Vector3(25, 0, 0),
						"ArmR": Vector3(-30, 0, 10), "ForearmR": Vector3(-25, 0, 0), "WeapR": Vector3(20, 0, 0)}],
			]},
		]},
	},
}


## Wyr's three cuts (Thiago, 29 Nov): right to left (forehand, from over
## the right shoulder down across the body), left to right (backhand, from
## the left shoulder down and out to the right), overhead (straight down);
## and a rising backhand for Double Slash. Each with a quicker version for
## the double moves.
const KN_CUT_RL := {"len": 0.52, "impact": 0.22, "trail": true, "keys": [
	[0.12, {"ArmR": Vector3(-155, 0, 44), "ForearmR": Vector3(-56, 0, 0), "WeapR": Vector3(50, 0, 0), "ArmL": Vector3(-48, -14, 14), "ForearmL": Vector3(-42, 0, 0),
			"Chest": Vector3(-4, -14, 0), "lean": Vector3(-3, -12, 0), "Head": Vector3(2, 10, 0),
			"LegL": Vector3(-10, 0, -4), "ShinL": Vector3(14, 0, 0), "LegR": Vector3(16, 0, 4), "ShinR": Vector3(18, 0, 0), "step": Vector3(0, -0.04, 0.06)}],
	[0.22, {"ArmR": Vector3(-85, 0, -18), "ForearmR": Vector3(-4, 0, 0), "WeapR": Vector3(102, 0, -16), "ArmL": Vector3(-28, -8, 20), "ForearmL": Vector3(-36, 0, 0),
			"Chest": Vector3(4, 8, 0), "lean": Vector3(5, 8, 0), "Head": Vector3(4, -4, 0),
			"LegL": Vector3(-30, 0, -4), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(24, 0, 4), "ShinR": Vector3(14, 0, 0), "step": Vector3(0, -0.07, -0.22)}],
	[0.35, {"ArmR": Vector3(-42, 0, -54), "ForearmR": Vector3(-16, 0, 0), "WeapR": Vector3(108, 0, -28), "ArmL": Vector3(-22, -6, 22), "ForearmL": Vector3(-38, 0, 0),
			"Chest": Vector3(6, 14, 0), "lean": Vector3(7, 12, 0), "Head": Vector3(4, -8, 0),
			"LegL": Vector3(-34, 0, -4), "ShinL": Vector3(36, 0, 0), "LegR": Vector3(26, 0, 4), "ShinR": Vector3(16, 0, 0), "step": Vector3(0, -0.09, -0.24)}],
]}
const KN_CUT_LR := {"len": 0.52, "impact": 0.22, "trail": true, "keys": [
	[0.12, {"ArmR": Vector3(-92, 72, 0), "ForearmR": Vector3(-104, 0, 0), "WeapR": Vector3(18, 0, 42), "ArmL": Vector3(-26, -6, 6), "ForearmL": Vector3(-40, 0, 0),
			"Chest": Vector3(-2, 14, 0), "lean": Vector3(-3, 12, 0), "Head": Vector3(2, -10, 0),
			"LegL": Vector3(14, 0, -4), "ShinL": Vector3(16, 0, 0), "LegR": Vector3(-10, 0, 4), "ShinR": Vector3(14, 0, 0), "step": Vector3(0, -0.04, 0.06)}],
	[0.22, {"ArmR": Vector3(-84, 0, 18), "ForearmR": Vector3(-4, 0, 0), "WeapR": Vector3(100, 0, 16), "ArmL": Vector3(-48, -16, 18), "ForearmL": Vector3(-38, 0, 0),
			"Chest": Vector3(4, -8, 0), "lean": Vector3(5, -8, 0), "Head": Vector3(4, 4, 0),
			"LegL": Vector3(-28, 0, -4), "ShinL": Vector3(28, 0, 0), "LegR": Vector3(22, 0, 4), "ShinR": Vector3(14, 0, 0), "step": Vector3(0, -0.07, -0.22)}],
	[0.35, {"ArmR": Vector3(-48, 0, 58), "ForearmR": Vector3(-16, 0, 0), "WeapR": Vector3(106, 0, 28), "ArmL": Vector3(-52, -18, 20), "ForearmL": Vector3(-40, 0, 0),
			"Chest": Vector3(6, -14, 0), "lean": Vector3(7, -12, 0), "Head": Vector3(4, 8, 0),
			"LegL": Vector3(-32, 0, -4), "ShinL": Vector3(34, 0, 0), "LegR": Vector3(24, 0, 4), "ShinR": Vector3(16, 0, 0), "step": Vector3(0, -0.09, -0.24)}],
]}
const KN_CUT_OVER := {"len": 0.54, "impact": 0.24, "trail": true, "keys": [
	[0.14, {"ArmR": Vector3(-168, 0, 6), "ForearmR": Vector3(-44, 0, 0), "WeapR": Vector3(78, 0, 0), "ArmL": Vector3(-68, -18, 18), "ForearmL": Vector3(-44, 0, 0),
			"lean": Vector3(-6, -4, 0), "Chest": Vector3(-8, -4, 0), "Head": Vector3(-8, 0, 0),
			"LegL": Vector3(-14, 0, -4), "ShinL": Vector3(16, 0, 0), "LegR": Vector3(14, 0, 4), "ShinR": Vector3(18, 0, 0), "step": Vector3(0, -0.02, 0.08)}],
	[0.24, {"ArmR": Vector3(-78, 0, -6), "ForearmR": Vector3(-4, 0, 0), "WeapR": Vector3(94, 0, 0), "ArmL": Vector3(-34, -10, 18), "ForearmL": Vector3(-34, 0, 0),
			"lean": Vector3(15, 4, 0), "Head": Vector3(6, 0, 0),
			"LegL": Vector3(-34, 0, -4), "ShinL": Vector3(36, 0, 0), "LegR": Vector3(24, 0, 4), "ShinR": Vector3(18, 0, 0), "step": Vector3(0, -0.08, -0.22)}],
	[0.38, {"ArmR": Vector3(-52, 0, -6), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(102, 0, 0), "ArmL": Vector3(-30, -8, 20), "ForearmL": Vector3(-36, 0, 0),
			"lean": Vector3(16, 6, 0), "Head": Vector3(7, 0, 0),
			"LegL": Vector3(-38, 0, -4), "ShinL": Vector3(42, 0, 0), "LegR": Vector3(26, 0, 4), "ShinR": Vector3(20, 0, 0), "step": Vector3(0, -0.10, -0.25)}],
]}
const KN_CUT_RISE := {"len": 0.48, "impact": 0.18, "trail": true, "keys": [
	[0.08, {"ArmR": Vector3(-24, 0, -52), "ForearmR": Vector3(-34, 0, 0), "WeapR": Vector3(102, 0, -10), "ArmL": Vector3(-38, -10, 16), "ForearmL": Vector3(-34, 0, 0),
			"Chest": Vector3(6, 14, 0), "lean": Vector3(8, 10, 0),
			"LegL": Vector3(-28, 0, -4), "ShinL": Vector3(34, 0, 0), "LegR": Vector3(20, 0, 4), "ShinR": Vector3(20, 0, 0), "step": Vector3(0, -0.09, -0.15)}],
	[0.18, {"ArmR": Vector3(-114, 0, 16), "ForearmR": Vector3(-8, 0, 0), "WeapR": Vector3(78, 0, 10), "ArmL": Vector3(-32, -8, 12), "ForearmL": Vector3(-30, 0, 0),
			"Chest": Vector3(0, -6, 0), "lean": Vector3(2, -4, 0),
			"LegL": Vector3(-22, 0, -4), "ShinL": Vector3(20, 0, 0), "LegR": Vector3(16, 0, 4), "ShinR": Vector3(12, 0, 0), "step": Vector3(0, -0.03, -0.22)}],
	[0.32, {"ArmR": Vector3(-154, 0, 42), "ForearmR": Vector3(-22, 0, 0), "WeapR": Vector3(48, 0, 0), "ArmL": Vector3(-30, -6, 10), "ForearmL": Vector3(-28, 0, 0),
			"Chest": Vector3(-6, -14, 0), "lean": Vector3(-5, -10, 0), "Head": Vector3(-5, 0, 0),
			"LegL": Vector3(-16, 0, -4), "ShinL": Vector3(12, 0, 0), "LegR": Vector3(12, 0, 4), "ShinR": Vector3(10, 0, 0), "step": Vector3(0, -0.01, -0.25)}],
]}
const KN_CUT_RL_FAST := {"len": 0.4, "impact": 0.18, "trail": true, "keys": [
	[0.1, KN_CUT_RL["keys"][0][1]], [0.18, KN_CUT_RL["keys"][1][1]], [0.27, KN_CUT_RL["keys"][2][1]]]}
const KN_CUT_LR_FAST := {"len": 0.4, "impact": 0.18, "trail": true, "keys": [
	[0.1, KN_CUT_LR["keys"][0][1]], [0.18, KN_CUT_LR["keys"][1][1]], [0.27, KN_CUT_LR["keys"][2][1]]]}
const KN_CUT_OVER_FAST := {"len": 0.42, "impact": 0.2, "trail": true, "keys": [
	[0.11, KN_CUT_OVER["keys"][0][1]], [0.2, KN_CUT_OVER["keys"][1][1]], [0.29, KN_CUT_OVER["keys"][2][1]]]}
## Crusader's Edge's opening cut: the forehand, dashing in.
const KN_CUT_RL_EDGE := {"len": 0.5, "impact": 0.25, "trail": true, "keys": [
	[0.12, KN_CUT_RL["keys"][0][1]],
	[0.25, {"ArmR": Vector3(-85, 0, -15), "ForearmR": Vector3(-5, 0, 0), "WeapR": Vector3(100, 0, -15), "ArmL": Vector3(-35, 0, 15), "ForearmL": Vector3(-30, 0, 0),
			"Chest": Vector3(0, 8, 0), "lean": Vector3(4, 6, 0), "Head": Vector3(5, 0, 0), "dash": 0.3}],
	[0.38, {"ArmR": Vector3(-45, 0, -50), "ForearmR": Vector3(-15, 0, 0), "WeapR": Vector3(105, 0, -25), "ArmL": Vector3(-35, 0, 15), "ForearmL": Vector3(-30, 0, 0),
			"Chest": Vector3(0, 14, 0), "lean": Vector3(6, 10, 0), "dash": 0.3}],
]}


## The Cleric's key poses and cuts (Thiago, 30 Nov: reworked), measured with
## a search over her arm and staff angles (the staff tip and butt, the left
## hand on the shaft within a few cm): a staff is long both ways from the
## hand, and planting it slides the grip up it (GripR).
const CL_CUT_FORE := {"len": 0.5, "impact": 0.2, "trail": true, "build": {"ArmR": Vector3(-30, 0, 15), "ForearmR": Vector3(-120, 0, 0), "WeapR": Vector3(-20, 0, -30), "Chest": Vector3(0, -14, 0), "lean": Vector3(-2, -10, 0), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.1, {"ArmR": Vector3(-30, 0, 15), "ForearmR": Vector3(-120, 0, 0), "WeapR": Vector3(-20, 0, -30), "Chest": Vector3(0, -14, 0), "lean": Vector3(-2, -10, 0), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.2, {"ArmR": Vector3(-15, 0, -60), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(100, 0, 0), "Chest": Vector3(0, 8, 0), "lean": Vector3(4, 6, 0), "step": Vector3(0, -0.04, -0.15), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.32, {"ArmR": Vector3(-15, 40, -30), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(120, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(6, 10, 0), "step": Vector3(0, -0.04, -0.15), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
		]}
const CL_CUT_BACK := {"len": 0.5, "impact": 0.2, "trail": true, "build": {"ArmR": Vector3(-45, 40, -15), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(40, 0, 60), "Chest": Vector3(0, 14, 0), "lean": Vector3(-2, 10, 0), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.1, {"ArmR": Vector3(-45, 40, -15), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(40, 0, 60), "Chest": Vector3(0, 14, 0), "lean": Vector3(-2, 10, 0), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.2, {"ArmR": Vector3(15, 40, 75), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(120, 0, -30), "Chest": Vector3(0, -8, 0), "lean": Vector3(4, -6, 0), "step": Vector3(0, -0.04, -0.15), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.32, {"ArmR": Vector3(15, 0, -30), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(60, 0, -60), "Chest": Vector3(0, -14, 0), "lean": Vector3(6, -10, 0), "step": Vector3(0, -0.04, -0.15), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
		]}
const CL_CUT_OVER := {"len": 0.5, "impact": 0.2, "trail": true, "build": {"ArmR": Vector3(-135, -40, -30), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(60, 0, -30), "lean": Vector3(-5, 0, 0), "Chest": Vector3(-6, 0, 0), "Head": Vector3(-6, 0, 0), "step": Vector3(0, 0, 0.05), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.1, {"ArmR": Vector3(-135, -40, -30), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(60, 0, -30), "lean": Vector3(-5, 0, 0), "Chest": Vector3(-6, 0, 0), "Head": Vector3(-6, 0, 0), "step": Vector3(0, 0, 0.05), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.2, {"ArmR": Vector3(-30, 0, -60), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(100, 0, -30), "lean": Vector3(12, 0, 0), "Head": Vector3(6, 0, 0), "step": Vector3(0, -0.05, -0.18), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.32, {"ArmR": Vector3(-30, 40, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(140, 0, -30), "lean": Vector3(12, 0, 0), "Head": Vector3(6, 0, 0), "step": Vector3(0, -0.05, -0.18), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
		]}
const CL_CUT_FORE_FAST := {"len": 0.4, "impact": 0.15, "trail": true, "build": {"ArmR": Vector3(-30, 0, 15), "ForearmR": Vector3(-120, 0, 0), "WeapR": Vector3(-20, 0, -30), "Chest": Vector3(0, -14, 0), "lean": Vector3(-2, -10, 0), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}, "keys": [
			[0.08, {"ArmR": Vector3(-30, 0, 15), "ForearmR": Vector3(-120, 0, 0), "WeapR": Vector3(-20, 0, -30), "Chest": Vector3(0, -14, 0), "lean": Vector3(-2, -10, 0), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.15, {"ArmR": Vector3(-15, 0, -60), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(100, 0, 0), "Chest": Vector3(0, 8, 0), "lean": Vector3(4, 6, 0), "step": Vector3(0, -0.04, -0.15), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.25, {"ArmR": Vector3(-15, 40, -30), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(120, 0, 0), "Chest": Vector3(0, 14, 0), "lean": Vector3(6, 10, 0), "step": Vector3(0, -0.04, -0.15), "ArmL": Vector3(-28, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
		]}


## Abilities with their own animation (played when used; FigureAnim
## "cast"), by class. Same format as DATA; "dash" goes toward the target.
const ABILITIES := {
	"monk": {
		# Beckons twice with one hand, then thumps his chest.
		"Provoke": {"len": 1.3, "impact": 0.3, "keys": [
			[0.15, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-70, 0, 10), "ForearmR": Vector3(-20, 0, 0), "lean": Vector3(0, -10, 0)}],
			[0.3, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-70, 0, 10), "ForearmR": Vector3(-110, 0, 0), "lean": Vector3(0, -10, 0)}],
			[0.42, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-70, 0, 10), "ForearmR": Vector3(-20, 0, 0), "lean": Vector3(0, -10, 0)}],
			[0.55, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-70, 0, 10), "ForearmR": Vector3(-110, 0, 0), "lean": Vector3(0, -10, 0)}],
			[0.66, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-90, 0, -60), "ForearmR": Vector3(-50, 0, 0), "lean": Vector3(0, -10, 0)}],
			[0.76, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-45, -15, -82), "ForearmR": Vector3(-40, 0, 0), "lean": Vector3(-8, 0, 0), "Head": Vector3(-10, 0, 0)}],
			[0.84, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-35, -15, -82), "ForearmR": Vector3(-40, 0, 0), "lean": Vector3(-8, 0, 0), "Head": Vector3(-10, 0, 0)}],
			[0.92, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-45, -15, -82), "ForearmR": Vector3(-40, 0, 0), "lean": Vector3(-8, 0, 0), "Head": Vector3(-10, 0, 0)}],
			[1.02, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-100, 0, -60), "ForearmR": Vector3(-50, 0, 0), "lean": Vector3(-8, 0, 0), "Head": Vector3(-10, 0, 0)}],
			[1.16, {"LegL": Vector3(-20, 0, -12), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 12), "ShinR": Vector3(30, 0, 0), "step": Vector3(0, -0.12, 0), "ArmL": Vector3(-80, 0, 20), "ForearmL": Vector3(-70, 0, 0), "ArmR": Vector3(-80, 20, -5), "ForearmR": Vector3(-70, 0, 0), "lean": Vector3(0, -20, 0)}],
		]},
		# A low grappler's crouch, arms wide, waiting.
		"Suplex": {"len": 1.3, "impact": 0.25, "keys": [
			[0.25, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-60, 0, -50), "ForearmL": Vector3(-40, 0, 0), "ArmR": Vector3(-60, 0, 50), "ForearmR": Vector3(-40, 0, 0), "lean": Vector3(18, 0, 0), "Head": Vector3(-10, 0, 0)}],
			[0.6, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-60, 0, -50), "ForearmL": Vector3(-40, 0, 0), "ArmR": Vector3(-60, 0, 50), "ForearmR": Vector3(-40, 0, 0), "lean": Vector3(18, 8, 0), "Head": Vector3(-10, 0, 0)}],
			[0.95, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-60, 0, -50), "ForearmL": Vector3(-40, 0, 0), "ArmR": Vector3(-60, 0, 50), "ForearmR": Vector3(-40, 0, 0), "lean": Vector3(18, -8, 0), "Head": Vector3(-10, 0, 0)}],
			[1.2, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-60, 0, -50), "ForearmL": Vector3(-40, 0, 0), "ArmR": Vector3(-60, 0, 50), "ForearmR": Vector3(-40, 0, 0), "lean": Vector3(18, 0, 0), "Head": Vector3(-10, 0, 0)}],
		]},
		# Arms rise as he breathes in; pressed down as he breathes out.
		"Deep Breath": {"len": 1.5, "impact": 0.75, "keys": [
			[0.5, {"ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-60, 0, 0), "ArmR": Vector3(-70, 0, -15), "ForearmR": Vector3(-60, 0, 0), "lean": Vector3(-6, 0, 0), "Head": Vector3(-12, 0, 0), "step": Vector3(0, 0.03, 0)}],
			[0.75, {"ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-60, 0, 0), "ArmR": Vector3(-70, 0, -15), "ForearmR": Vector3(-60, 0, 0), "lean": Vector3(-6, 0, 0), "Head": Vector3(-12, 0, 0), "step": Vector3(0, 0.03, 0)}],
			[1.15, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-35, 0, -15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-35, 0, 15), "ForearmR": Vector3(-50, 0, 0), "lean": Vector3(4, 0, 0), "Head": Vector3(6, 0, 0)}],
			[1.4, {"LegL": Vector3(-30, 0, -18), "ShinL": Vector3(45, 0, 0), "LegR": Vector3(25, 0, 18), "ShinR": Vector3(45, 0, 0), "step": Vector3(0, -0.25, 0), "ArmL": Vector3(-35, 0, -15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-35, 0, 15), "ForearmR": Vector3(-50, 0, 0), "lean": Vector3(4, 0, 0), "Head": Vector3(6, 0, 0)}],
		]},
	},
	"assassin": {
		# A dagger flung out on its cord (GripR past the hand: FigureAnim's
		# cord) and yanked back.
		"Hook": {"len": 1, "impact": 0.3, "keys": [
			[0.12, {"lean": Vector3(0, 25, 0), "ArmR": Vector3(20, 0, 25), "ForearmR": Vector3(-70, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}],
			[0.2, {"lean": Vector3(4, -15, 0), "step": Vector3(0, 0, -0.1), "ArmR": Vector3(-80, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-90, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}],
			[0.3, {"lean": Vector3(4, -15, 0), "step": Vector3(0, 0, -0.1), "ArmR": Vector3(-80, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-90, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0), "GripR": Vector3(-2.4, 0, 0)}],
			[0.45, {"lean": Vector3(-6, 20, 0), "step": Vector3(0, 0, 0.08), "ArmR": Vector3(-40, 0, 20), "ForearmR": Vector3(-110, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0), "GripR": Vector3(-1.2, 0, 0)}],
			[0.6, {"lean": Vector3(-6, 20, 0), "step": Vector3(0, 0, 0.08), "ArmR": Vector3(-40, 0, 20), "ForearmR": Vector3(-110, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}],
			[0.8, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "lean": Vector3(0, 20, 0), "ArmL": Vector3(-70, 0, 15), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-30, 0, 25), "ForearmR": Vector3(-120, 0, 0), "Head": Vector3(0, -15, 0)}],
		]},
		# The fist pointed at the target, then drawn across his own throat.
		"Death Sentence": {"len": 1.3, "impact": 0.4, "keys": [
			[0.22, {"lean": Vector3(4, -15, 0), "step": Vector3(0, 0, -0.1), "ArmR": Vector3(-80, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-90, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}],
			[0.4, {"lean": Vector3(4, -15, 0), "step": Vector3(0, 0, -0.1), "ArmR": Vector3(-80, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-90, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}],
			[0.58, {"lean": Vector3(4, -15, 0), "step": Vector3(0, 0, -0.1), "ArmR": Vector3(-80, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(-90, 0, 0), "ArmL": Vector3(-40, 0, 20), "ForearmL": Vector3(-80, 0, 0)}],
			[0.68, {"ArmR": Vector3(-90, -20, -60), "ForearmR": Vector3(-60, 0, 0), "ArmL": Vector3(-30, 0, 15), "ForearmL": Vector3(-60, 0, 0)}],
			[0.78, {"ArmR": Vector3(-70, 0, -60), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-30, 0, 15), "ForearmL": Vector3(-60, 0, 0)}],
			[0.86, {"ArmR": Vector3(-90, -20, -50), "ForearmR": Vector3(-40, 0, 0), "ArmL": Vector3(-30, 0, 15), "ForearmL": Vector3(-60, 0, 0)}],
			[0.94, {"ArmR": Vector3(-50, 20, 10), "ForearmR": Vector3(-100, 0, 0), "ArmL": Vector3(-30, 0, 15), "ForearmL": Vector3(-60, 0, 0)}],
			[1.1, {"ArmR": Vector3(-50, 20, 10), "ForearmR": Vector3(-100, 0, 0), "ArmL": Vector3(-30, 0, 15), "ForearmL": Vector3(-60, 0, 0)}],
		]},
		# Both blades crossed in front of his face, head bowed; then opened out.
		"Shadow Cloak": {"len": 1.2, "impact": 0.45, "keys": [
			[0.25, {"ArmR": Vector3(-50, 0, -20), "ForearmR": Vector3(-40, 0, 0), "ArmL": Vector3(-60, 0, 20), "ForearmL": Vector3(-40, 0, 0), "WeapR": Vector3(-180, 0, 60), "WeapL": Vector3(-180, 0, -60), "Head": Vector3(12, 0, 0)}],
			[0.45, {"ArmR": Vector3(-50, 0, -20), "ForearmR": Vector3(-40, 0, 0), "ArmL": Vector3(-60, 0, 20), "ForearmL": Vector3(-40, 0, 0), "WeapR": Vector3(-180, 0, 60), "WeapL": Vector3(-180, 0, -60), "Head": Vector3(12, 0, 0)}],
			[0.75, {"ArmR": Vector3(-50, 0, -20), "ForearmR": Vector3(-40, 0, 0), "ArmL": Vector3(-60, 0, 20), "ForearmL": Vector3(-40, 0, 0), "WeapR": Vector3(-180, 0, 60), "WeapL": Vector3(-180, 0, -60), "Head": Vector3(16, 0, 0)}],
			[0.95, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-25, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(15, 0, 0), "ShinR": Vector3(30, 0, 0), "ArmR": Vector3(-80, 0, 70), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-80, 0, -70), "ForearmL": Vector3(-10, 0, 0)}],
		]},
		# Down in a crouch, the hood pulled low.
		"Vanish": {"len": 0.9, "impact": 0.3, "keys": [
			[0.15, {"step": Vector3(0, -0.15, 0), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(50, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(50, 0, 0), "lean": Vector3(8, 0, 0), "Head": Vector3(15, 0, 0), "ArmL": Vector3(-160, 40, 20), "ForearmL": Vector3(0, 0, 0), "ArmR": Vector3(-30, 0, 15), "ForearmR": Vector3(-60, 0, 0)}],
			[0.3, {"step": Vector3(0, -0.15, 0), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(50, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(50, 0, 0), "lean": Vector3(8, 0, 0), "Head": Vector3(15, 0, 0), "ArmL": Vector3(-160, 40, 20), "ForearmL": Vector3(0, 0, 0), "ArmR": Vector3(-30, 0, 15), "ForearmR": Vector3(-60, 0, 0)}],
			[0.62, {"step": Vector3(0, -0.15, 0), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(50, 0, 0), "LegR": Vector3(-20, 0, 0), "ShinR": Vector3(50, 0, 0), "lean": Vector3(8, 0, 0), "Head": Vector3(15, 0, 0), "ArmL": Vector3(-160, 40, 20), "ForearmL": Vector3(0, 0, 0), "ArmR": Vector3(-30, 0, 15), "ForearmR": Vector3(-60, 0, 0)}],
		]},
	},
	"cleric": {
		# Thiago, 30 Nov: each its own look.
		# A prayer (the staff upright, head bowed), then the staff pointed at
		# the ally, the free hand open to them.
		"Healing": {"len": 1.2, "impact": 0.45, "keys": [
			[0.2, {"ArmR": Vector3(-40, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(40, 0, 30), "ArmL": Vector3(-80, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(18, 0, 0)}],
			[0.45, {"ArmR": Vector3(-50, 0, -10), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-75, 0, -10), "ForearmL": Vector3(-25, 0, 0), "Head": Vector3(-3, 0, 0), "step": Vector3(0, -0.02, -0.06)}],
			[0.85, {"ArmR": Vector3(-50, 0, -10), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-75, 0, -10), "ForearmL": Vector3(-25, 0, 0), "Head": Vector3(-3, 0, 0), "step": Vector3(0, -0.02, -0.06)}],
		]},
		# The staff lifted level over her head in both hands: the shields
		# spread out.
		"Shielding": {"len": 1.2, "impact": 0.35, "keys": [
			[0.18, {"ArmR": Vector3(-40, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(40, 0, 30), "ArmL": Vector3(-80, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(10, 0, 0)}],
			[0.35, {"ArmR": Vector3(-160, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(0, 0, 90), "ArmL": Vector3(-150, 0, 10), "ForearmL": Vector3(-40, 0, 0), "Head": Vector3(-10, 0, 0), "step": Vector3(0, 0.04, 0)}],
			[0.85, {"ArmR": Vector3(-160, 0, 0), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(0, 0, 90), "ArmL": Vector3(-150, 0, 10), "ForearmL": Vector3(-40, 0, 0), "Head": Vector3(-12, 0, 0), "step": Vector3(0, 0.03, 0)}],
		]},
		# A quick twirl in the hand, then a snap point at the ally.
		"Haste": {"len": 1.0, "impact": 0.45, "keys": [
			[0.12, {"ArmR": Vector3(-80, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(60, 0, 0), "ArmL": Vector3(-30, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.34, {"ArmR": Vector3(-80, 0, -10), "ForearmR": Vector3(-60, 0, 0), "WeapR": Vector3(420, 0, 0), "ArmL": Vector3(-30, 0, 10), "ForearmL": Vector3(-35, 0, 0)}],
			[0.45, {"ArmR": Vector3(-50, 0, -10), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-75, 0, -10), "ForearmL": Vector3(-25, 0, 0), "lean": Vector3(5, 0, 0), "step": Vector3(0, -0.02, -0.08)}],
			[0.8, {"ArmR": Vector3(-50, 0, -10), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-75, 0, -10), "ForearmL": Vector3(-25, 0, 0), "lean": Vector3(5, 0, 0), "step": Vector3(0, -0.02, -0.08)}],
		]},
		# Both arms raised with the staff high; then down toward the ally,
		# the hand open.
		"Full Cure": {"len": 1.5, "impact": 0.7, "keys": [
			[0.3, {"ArmR": Vector3(-130, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-150, 20, 70), "ForearmL": Vector3(0, 0, 0), "Head": Vector3(-22, 0, 0), "lean": Vector3(-5, 0, 0)}],
			[0.55, {"ArmR": Vector3(-130, 0, -20), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(120, 0, 0), "ArmL": Vector3(-150, 20, 70), "ForearmL": Vector3(0, 0, 0), "Head": Vector3(-25, 0, 0), "lean": Vector3(-6, 0, 0), "step": Vector3(0, 0.04, 0)}],
			[0.7, {"ArmR": Vector3(-50, 0, -10), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(140, 0, 0), "ArmL": Vector3(-75, 0, -10), "ForearmL": Vector3(-25, 0, 0), "Head": Vector3(6, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.04, -0.08)}],
			[1.1, {"ArmR": Vector3(-50, 0, -10), "ForearmR": Vector3(-40, 0, 0), "WeapR": Vector3(140, 0, 0), "ArmL": Vector3(-75, 0, -10), "ForearmL": Vector3(-25, 0, 0), "Head": Vector3(6, 0, 0), "lean": Vector3(6, 0, 0), "step": Vector3(0, -0.04, -0.08)}],
		]},
		# A crouch and a sprint, the staff trailing; a hand on the ally.
		"Lifeline": {"len": 0.7, "impact": 0.2, "ghost": true, "keys": [
			[0.1, {"step": Vector3(0, -0.15, 0.1), "lean": Vector3(20, 0, 0), "ArmL": Vector3(40, 0, 0), "ArmR": Vector3(40, 0, 0), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(-40, 0, 0), "ForearmL": Vector3(-30, 0, 0)}],
			[0.2, {"lean": Vector3(25, 0, 0), "step": Vector3(0, 0, -0.3), "ArmL": Vector3(50, 0, 0), "ForearmL": Vector3(-40, 0, 0), "ArmR": Vector3(50, 0, 0), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(-50, 0, 0)}],
			[0.45, {"lean": Vector3(5, 0, 0), "ArmL": Vector3(-85, 0, -5), "ForearmL": Vector3(-15, 0, 0), "ArmR": Vector3(-20, 0, 0), "ForearmR": Vector3(-20, 0, 0), "WeapR": Vector3(20, 0, 0)}],
		]},
	},
	"mage": {
		# Thiago, 30 Nov.
		# The staff planted (the grip slid up it), both hands on it, head
		# bowed; then the left hand raised over her: the dome.
		"Arcane Barrier": {"len": 1.3, "impact": 0.25, "keys": [
			[0.25, {"ArmR": Vector3(-20, 0, -30), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(10, 0, 30), "GripR": Vector3(0.4, 0, 0), "ArmL": Vector3(-45, 0, 60), "ForearmL": Vector3(-20, 0, 0), "Head": Vector3(14, 0, 0)}],
			[0.5, {"ArmR": Vector3(-20, 0, -30), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(10, 0, 30), "GripR": Vector3(0.4, 0, 0), "ArmL": Vector3(-160, 0, -15), "ForearmL": Vector3(-15, 0, 0), "Head": Vector3(-10, 0, 0)}],
			[1.0, {"ArmR": Vector3(-20, 0, -30), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(10, 0, 30), "GripR": Vector3(0.4, 0, 0), "ArmL": Vector3(-160, 0, -15), "ForearmL": Vector3(-15, 0, 0), "Head": Vector3(-12, 0, 0)}],
		]},
		# The staff upright before her, the left hand circling over the
		# crystal, then swept out to the party.
		"Enchant": {"len": 1.2, "impact": 0.25, "keys": [
			[0.2, {"ArmR": Vector3(-40, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(40, 0, 30), "ArmL": Vector3(-120, 0, 40), "ForearmL": Vector3(-60, 0, 0), "Head": Vector3(-8, 0, 0)}],
			[0.4, {"ArmR": Vector3(-40, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(40, 0, 30), "ArmL": Vector3(-120, 0, 15), "ForearmL": Vector3(-70, 0, 0), "Head": Vector3(-8, 0, 0)}],
			[0.6, {"ArmR": Vector3(-40, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(40, 0, 30), "ArmL": Vector3(-120, 0, 40), "ForearmL": Vector3(-60, 0, 0), "Head": Vector3(-8, 0, 0)}],
			[0.85, {"ArmR": Vector3(-40, 0, -40), "ForearmR": Vector3(0, 0, 0), "WeapR": Vector3(40, 0, 30), "ArmL": Vector3(-80, 0, -70), "ForearmL": Vector3(-10, 0, 0), "Chest": Vector3(0, 10, 0), "Head": Vector3(0, 10, 0)}],
		]},
		# A crouch, arms drawn in; a spin up into the blink.
		"Teleport": {"len": 0.9, "impact": 0.15, "keys": [
			[0.15, {"ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-70, 0, 0), "WeapR": Vector3(15, 0, 0), "step": Vector3(0, -0.15, 0), "Chest": Vector3(12, 0, 0), "ArmL": Vector3(-40, 0, 40), "ForearmL": Vector3(-90, 0, 0)}],
			[0.4, {"ArmR": Vector3(-60, 0, 40), "ForearmR": Vector3(-30, 0, 0), "WeapR": Vector3(15, 0, 0), "lean": Vector3(0, -360, 0), "step": Vector3(0, 0.15, 0), "ArmL": Vector3(-100, 0, -60), "ForearmL": Vector3(-10, 0, 0)}],
			[0.6, {"lean": Vector3(0, -360, 0)}],
		]},
	},
	"archer": {
		"Jump": {"len": 1.0, "impact": 0.3, "keys": [
			# a crouch, a tucked leap, a landing that bends the knees
			[0.15, {"step": Vector3(0, -0.25, 0), "LegL": Vector3(-40, 0, 0), "LegR": Vector3(-40, 0, 0), "lean": Vector3(14, 0, 0), "ArmL": Vector3(20, 0, -10), "ArmR": Vector3(20, 0, 10)}],
			[0.4, {"step": Vector3(0, 1.0, 0), "LegL": Vector3(-80, 0, 0), "LegR": Vector3(-70, 0, 0), "lean": Vector3(-8, 0, 0), "ArmL": Vector3(-120, 0, -30), "ArmR": Vector3(-120, 0, 30)}],
			[0.7, {"step": Vector3(0, -0.2, 0), "LegL": Vector3(-35, 0, 0), "LegR": Vector3(-35, 0, 0), "lean": Vector3(12, 0, 0), "ArmL": Vector3(-30, 0, -30), "ArmR": Vector3(-30, 0, 30)}],
		]},
		# An arrow from the quiver (abilities start from wherever she stands:
		# no build-up), a slow, steady draw, then the arrow that drains.
		"Siphon Shot": {"len": 1.2, "impact": 0.78, "keys": [
			[0.14, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
			[0.2, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(1, 0, 0)}],
			[0.34, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, 60, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.62, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-20, 105, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(4, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
			[0.78, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(-17, 108, 90), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(4, 90, 0), "Nock": Vector3(1, 0, 0), "Draw": Vector3(1, 0, 0)}],
			[0.81, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(0, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[0.95, {"LegL": Vector3(0, 0, -10), "LegR": Vector3(0, 0, 10), "lean": Vector3(0, -95, 0), "ArmL": Vector3(-60, 40, -40), "WeapL": Vector3(60, 75, -60), "ArmR": Vector3(0, 60, 100), "ForearmR": Vector3(-105, 0, 0), "Head": Vector3(6, 90, 0), "Nock": Vector3(0, 0, 0), "Draw": Vector3(0, 0, 0)}],
			[1.1, {"lean": Vector3(0, -40, 0), "ArmL": Vector3(-35, 10, -10), "WeapL": Vector3(35, 0, 0), "ArmR": Vector3(-190, 15, -30), "ForearmR": Vector3(-60, 0, 0), "Head": Vector3(0, -10, 0), "Nock": Vector3(0, 0, 0)}],
		]},
		# A hand shading her eyes, scanning left to right; then a point.
		"True Sight": {"len": 1.5, "impact": 0.45, "keys": [
			[0.22, {"ArmR": Vector3(-100, 0, -60), "ForearmR": Vector3(-65, 0, 0), "lean": Vector3(-2, 22, 0), "Head": Vector3(-8, 18, 0), "Chest": Vector3(0, 6, 0)}],
			[0.45, {"ArmR": Vector3(-100, 0, -60), "ForearmR": Vector3(-65, 0, 0), "lean": Vector3(-2, 22, 0), "Head": Vector3(-8, 22, 0), "Chest": Vector3(0, 6, 0)}],
			[0.85, {"ArmR": Vector3(-100, 0, -60), "ForearmR": Vector3(-65, 0, 0), "lean": Vector3(-2, -22, 0), "Head": Vector3(-8, -18, 0), "Chest": Vector3(0, -6, 0)}],
			[1, {"ArmR": Vector3(-100, 0, -60), "ForearmR": Vector3(-65, 0, 0), "lean": Vector3(-2, -22, 0), "Head": Vector3(-8, -22, 0), "Chest": Vector3(0, -6, 0)}],
			[1.18, {"ArmR": Vector3(-100, 0, -60), "ForearmR": Vector3(-65, 0, 0), "lean": Vector3(-2, 0, 0), "Head": Vector3(-6, 0, 0)}],
			[1.32, {"ArmR": Vector3(-80, 0, 8), "ForearmR": Vector3(-10, 0, 0), "Head": Vector3(4, 0, 0), "lean": Vector3(2, 0, 0)}],
		]},
		# Bouncing on her toes, then a shake out of her arms.
		"Agility": {"len": 1.15, "impact": 0.35, "keys": [
			[0.1, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-12, 0, 0), "ShinL": Vector3(22, 0, 0), "LegR": Vector3(-12, 0, 0), "ShinR": Vector3(22, 0, 0), "ArmL": Vector3(-15, 0, -18), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-15, 0, 18), "ForearmR": Vector3(-30, 0, 0)}],
			[0.22, {"step": Vector3(0, 0.2, 0), "LegL": Vector3(-4, 0, 0), "ShinL": Vector3(8, 0, 0), "LegR": Vector3(4, 0, 0), "ShinR": Vector3(14, 0, 0), "ArmL": Vector3(-25, 0, -22), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-25, 0, 22), "ForearmR": Vector3(-30, 0, 0)}],
			[0.34, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-12, 0, 0), "ShinL": Vector3(22, 0, 0), "LegR": Vector3(-12, 0, 0), "ShinR": Vector3(22, 0, 0), "ArmL": Vector3(-15, 0, -18), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-15, 0, 18), "ForearmR": Vector3(-30, 0, 0)}],
			[0.46, {"step": Vector3(0, 0.2, 0), "LegL": Vector3(-4, 0, 0), "ShinL": Vector3(8, 0, 0), "LegR": Vector3(4, 0, 0), "ShinR": Vector3(14, 0, 0), "ArmL": Vector3(-25, 0, -22), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-25, 0, 22), "ForearmR": Vector3(-30, 0, 0)}],
			[0.58, {"step": Vector3(0, -0.08, 0), "LegL": Vector3(-12, 0, 0), "ShinL": Vector3(22, 0, 0), "LegR": Vector3(-12, 0, 0), "ShinR": Vector3(22, 0, 0), "ArmL": Vector3(-15, 0, -18), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-15, 0, 18), "ForearmR": Vector3(-30, 0, 0)}],
			[0.68, {"ArmL": Vector3(5, 0, -30), "ForearmL": Vector3(-5, 0, 0), "ArmR": Vector3(-10, 0, 20), "ForearmR": Vector3(-55, 0, 0), "lean": Vector3(0, 6, 0)}],
			[0.76, {"ArmL": Vector3(-10, 0, -20), "ForearmL": Vector3(-55, 0, 0), "ArmR": Vector3(5, 0, 30), "ForearmR": Vector3(-5, 0, 0), "lean": Vector3(0, -6, 0)}],
			[0.84, {"ArmL": Vector3(5, 0, -30), "ForearmL": Vector3(-5, 0, 0), "ArmR": Vector3(-10, 0, 20), "ForearmR": Vector3(-55, 0, 0), "lean": Vector3(0, 6, 0)}],
			[0.92, {"ArmL": Vector3(-5, 0, -14), "ForearmL": Vector3(-20, 0, 0), "ArmR": Vector3(-5, 0, 14), "ForearmR": Vector3(-20, 0, 0), "Head": Vector3(-4, 0, 0)}],
		]},
	},
	"knight": {
		"Light Heal": {"len": 1.4, "impact": 0.55, "keys": [
			# the sword's point set down in front, the hand on its pommel; the
			# shield hand over the heart, head bowed; then the arms open
			[0.3, {"ArmR": Vector3(-28, 0, -8), "ForearmR": Vector3(-12, 0, 0), "WeapR": Vector3(150, 0, 0), "ArmL": Vector3(-35, 0, 40), "ForearmL": Vector3(-115, 0, 0),
					"Head": Vector3(20, 0, 0), "Chest": Vector3(8, 0, 0), "LegL": Vector3(-8, 0, 0), "ShinL": Vector3(8, 0, 0)}],
			[0.8, {"ArmR": Vector3(-28, 0, -8), "ForearmR": Vector3(-12, 0, 0), "WeapR": Vector3(150, 0, 0), "ArmL": Vector3(-37, 0, 42), "ForearmL": Vector3(-118, 0, 0),
					"Head": Vector3(22, 0, 0), "Chest": Vector3(9, 0, 0), "LegL": Vector3(-8, 0, 0), "ShinL": Vector3(8, 0, 0)}],
			[1.05, {"ArmR": Vector3(-30, 0, 22), "ForearmR": Vector3(-25, 0, 0), "WeapR": Vector3(40, 0, 0), "ArmL": Vector3(-55, 0, -40), "ForearmL": Vector3(-20, 0, 0),
					"Head": Vector3(-10, 0, 0), "Chest": Vector3(-5, 0, 0)}],
		]},
		"Brace": {"len": 1.2, "impact": 0.25, "keys": [
			# feet wide, low, shield up and sword tucked behind it
			[0.2, {"LegL": Vector3(-30, 0, -10), "LegR": Vector3(30, 0, 10), "step": Vector3(0, -0.15, 0), "ArmL": Vector3(-80, 35, 10), "ArmR": Vector3(-35, 0, 25), "lean": Vector3(10, 0, 0), "Head": Vector3(8, 0, 0)}],
			[0.85, {"LegL": Vector3(-30, 0, -10), "LegR": Vector3(30, 0, 10), "step": Vector3(0, -0.15, 0), "ArmL": Vector3(-82, 35, 10), "ArmR": Vector3(-35, 0, 25), "lean": Vector3(10, 0, 0), "Head": Vector3(8, 0, 0)}],
		]},
		"Shield Bash": {"len": 0.85, "impact": 0.34, "charge": true, "keys": [
			# Timed to the charge (battle_arena: 0.12 s wind-up, 0.22 s run):
			# crouch behind the shield, lean into the run, the shield
			# shoved out on arrival, then settle.
			[0.12, {"ArmL": Vector3(-45, 20, -10), "ArmR": Vector3(-20, 0, 20), "lean": Vector3(4, -20, 0), "step": Vector3(0, -0.1, 0.06), "LegL": Vector3(-25, 0, 0), "LegR": Vector3(20, 0, 0), "Head": Vector3(10, 0, 0)}],
			[0.24, {"ArmL": Vector3(-80, 30, 5), "ArmR": Vector3(-25, 0, 25), "lean": Vector3(20, 5, 0), "step": Vector3(0, -0.05, 0), "LegL": Vector3(-50, 0, 0), "LegR": Vector3(35, 0, 0), "Head": Vector3(5, 0, 0)}],
			[0.34, {"ArmL": Vector3(-100, 25, 25), "ArmR": Vector3(-25, 0, 25), "lean": Vector3(22, 25, 0), "step": Vector3(0, -0.04, -0.15), "LegL": Vector3(-45, 0, 0), "LegR": Vector3(40, 0, 0), "Head": Vector3(0, 0, 0)}],
			[0.5, {"ArmL": Vector3(-95, 25, 20), "ArmR": Vector3(-20, 0, 20), "lean": Vector3(14, 20, 0), "step": Vector3(0, -0.04, -0.1), "LegL": Vector3(-30, 0, 0), "LegR": Vector3(25, 0, 0)}],
		]},
		"Taunt": {"len": 1.3, "impact": 0.3, "keys": [
			# sword banged on the shield twice, then pointed at the enemy
			[0.15, {"ArmR": Vector3(-80, 0, -45), "ArmL": Vector3(-70, 30, 10)}],
			[0.25, {"ArmR": Vector3(-60, 0, -65), "ArmL": Vector3(-70, 30, 10)}],
			[0.38, {"ArmR": Vector3(-85, 0, -40), "ArmL": Vector3(-70, 30, 10)}],
			[0.48, {"ArmR": Vector3(-60, 0, -65), "ArmL": Vector3(-70, 30, 10)}],
			[0.75, {"ArmR": Vector3(-95, 0, 10), "WeapR": Vector3(60, 0, 0), "ArmL": Vector3(-30, 0, 0), "Head": Vector3(-10, 0, 0), "lean": Vector3(-6, 0, 0)}],
			[1.05, {"ArmR": Vector3(-95, 0, 10), "WeapR": Vector3(60, 0, 0), "ArmL": Vector3(-30, 0, 0), "Head": Vector3(-10, 0, 0), "lean": Vector3(-6, 0, 0)}],
		]},
	},
}


## An Ability's own animation, or {} (the generic cast).
static func ability(class_id: String, skill_name: String) -> Dictionary:
	return (ABILITIES.get(class_id, {}) as Dictionary).get(skill_name, {})


## Which look each move with several took last: key -> index.
static var _picks := {}


## The sequence for this hit of this move, or {} (the class's basic swing).
static func sequence(class_id: String, move_name: String, hit: int, fresh := true) -> Dictionary:
	var by_class: Dictionary = DATA.get(class_id, {})
	if not by_class.has(move_name):
		return {}
	var entry: Dictionary = by_class[move_name]
	var key := class_id + "/" + move_name
	# A move with several looks takes them in turn ("variants": one per use)
	# or picks one set ("combos": a sequence per hit) at its first hit. A
	# fresh first hit is a new use; otherwise (the same swing asked for
	# again, a later hit) the last pick holds.
	if entry.has("variants") or entry.has("combos"):
		var pick: int = _picks.get(key, -1)
		if hit == 0 and fresh or pick < 0:
			var n: int = (entry["variants"] if entry.has("variants") else entry["combos"]).size()
			pick = (pick + 1) % n if entry.has("variants") else randi() % n
			_picks[key] = pick
		pick = maxi(pick, 0)
		if entry.has("variants"):
			return entry["variants"][pick]
		var combo: Array = entry["combos"][pick]
		return combo[mini(hit, combo.size() - 1)]
	if entry.has("hits"):
		var list: Array = entry["hits"]
		return list[mini(hit, list.size() - 1)]
	return entry
