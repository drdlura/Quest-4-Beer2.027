class_name Daylight
extends RefCounted
## Maps the hidden clock to a world tint. There is no clock in the UI, so this
## is the only way the player reads the time of day. Night stays playable:
## the darkest tint still keeps everything clearly visible without lights.

## [hour, tint]. Colors blend linearly between neighbors, wrapping at 24.
## Four 6-hour phases; Morning and Evening are split in halves so the change
## between dark and bright reads clearly. Each half holds a steady level with a
## short crossfade:
##   Night 00-06 | Early morning 06-09, Late morning 09-12 | Day 12-18
##   | Golden evening 18-21, Dusk 21-24
const NIGHT := Color(0.42, 0.45, 0.66)          # darkest, cold blue, still playable
const EARLY_MORNING := Color(0.60, 0.60, 0.76)  # dark but clearly visible
const LATE_MORNING := Color(0.84, 0.84, 0.88)
const DAY := Color(1.0, 1.0, 1.0)
const GOLDEN := Color(1.0, 0.86, 0.70)
const DUSK := Color(0.68, 0.54, 0.64)
const FADE := 0.5  # crossfade length in in-game hours

const KEYFRAMES := [
	[0.0, NIGHT], [6.0 - FADE, NIGHT],
	[6.0, EARLY_MORNING], [9.0 - FADE, EARLY_MORNING],
	[9.0, LATE_MORNING], [12.0 - FADE, LATE_MORNING],
	[12.0, DAY], [18.0 - FADE, DAY],
	[18.0, GOLDEN], [21.0 - FADE, GOLDEN],
	[21.0, DUSK], [24.0 - FADE, DUSK],
	[24.0, NIGHT],
]

## Indoors is lamp-lit, with only a slight darkening at night.
const INDOOR_DAY := Color(1.0, 0.95, 0.88)
const INDOOR_NIGHT := Color(0.85, 0.75, 0.66)


static func outdoor_tint(hour: float) -> Color:
	hour = fposmod(hour, 24.0)
	for i in range(KEYFRAMES.size() - 1):
		var a: Array = KEYFRAMES[i]
		var b: Array = KEYFRAMES[i + 1]
		if hour <= b[0]:
			var t: float = (hour - a[0]) / maxf(b[0] - a[0], 0.001)
			return (a[1] as Color).lerp(b[1], t)
	return KEYFRAMES[0][1]


static func indoor_tint(hour: float) -> Color:
	var outside := outdoor_tint(hour)
	return INDOOR_NIGHT.lerp(INDOOR_DAY, inverse_lerp(0.42, 1.0, outside.r))
