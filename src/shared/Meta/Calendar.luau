--!strict
-- UTC periods. Every reset in the game happens at 00:00 UTC; weeks start Monday.

local Calendar = {}

Calendar.MINUTE = 60
Calendar.HOUR = 3600
Calendar.DAY = 86400
Calendar.WEEK = 604800

-- Days since 1970-01-01 (a Thursday).
function Calendar.day(now: number): number
	return now // Calendar.DAY
end

function Calendar.week(now: number): number
	return (Calendar.day(now) + 3) // 7
end

function Calendar.nextDay(now: number): number
	return (Calendar.day(now) + 1) * Calendar.DAY
end

-- When a week (a number from Calendar.week) begins.
function Calendar.weekStart(week: number): number
	return (week * 7 - 3) * Calendar.DAY
end

function Calendar.nextWeek(now: number): number
	return Calendar.weekStart(Calendar.week(now) + 1)
end

-- Unix time of a UTC date, for writing schedules as dates.
function Calendar.utc(year: number, month: number, day: number): number
	local y = if month <= 2 then year - 1 else year
	local era = y // 400
	local yearOfEra = y - era * 400
	local dayOfYear = (153 * ((month + 9) % 12) + 2) // 5 + day - 1
	local dayOfEra = yearOfEra * 365 + yearOfEra // 4 - yearOfEra // 100 + dayOfYear
	return (era * 146097 + dayOfEra - 719468) * Calendar.DAY
end

return table.freeze(Calendar)
