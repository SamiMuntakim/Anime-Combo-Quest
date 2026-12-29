--!strict
-- Story enemies that are faster or slower than most, by grade (StatGrades.VALUES). All the
-- others have a B: one turn a round.

local StatGrades = require("./StatGrades")

local SPEEDS: { [string]: StatGrades.Grade } = {
	redwake_viper = "A",
	redwake_corsair = "A",
	redwake_brute = "C",
	redwake_guard = "D",
	redwake_headsman = "C",
	redwake_captain = "A",

	duskveil_smoke = "A",
	duskveil_twin = "A",
	duskveil_boulder = "D",
	duskveil_umbra = "A",

	palebell_officer = "A",
	palebell_ringer = "C",
	palebell_porter = "D",
	palebell_judge = "A",

	railway_passenger = "C",
	railway_trunk = "D",
	railway_bat = "S",
	railway_stoker = "C",
	railway_conductor = "A",

	cursebound_pupil = "C",
	cursebound_note = "A",
	cursebound_vending = "D",
	cursebound_coach = "A",
	cursebound_headmaster = "A",

	rampart_scout = "S",
	rampart_brick = "D",
	rampart_stomper = "D",
	rampart_peeper = "D",
	rampart_breaker = "D",
	rampart_commander = "A",

	capeline_zip = "S",
	capeline_boing = "A",
	capeline_kettle = "C",
	capeline_first = "A",

	cloudpeak_charger = "D",
	cloudpeak_pusher = "C",
	cloudpeak_ping = "A",
	cloudpeak_pong = "A",
	cloudpeak_granny = "C",
	cloudpeak_flick = "A",
	cloudpeak_comet = "S",
	cloudpeak_master = "A",

	eclipse_bones = "A",
	eclipse_armor = "D",
	eclipse_knight = "C",
	eclipse_rust = "C",
	eclipse_king = "A",

	blank_eraser = "C",
	blank_border = "D",
	blank_blot = "A",
	blank_redpen = "A",
	blank_editor = "A",
}

return table.freeze(SPEEDS)
