--!strict
-- Calendar math and text formatting shared by client and server.
-- A date is { day = 1..28, season = 1..4, year = 1.. }.

local Config = require(script.Parent.Parent.Config)

local T = Config.Time

export type Date = { day: number, season: number, year: number }

local Calendar = {}

function Calendar.seasonName(season: number): string
	return T.Seasons[season]
end

-- 1 = Mon ... 7 = Sun. Day 1 of every season is a Monday.
function Calendar.weekday(day: number): number
	return (day - 1) % 7 + 1
end

function Calendar.weekdayName(day: number): string
	return T.Weekdays[Calendar.weekday(day)]
end

-- Days since the start of the game (Spring 1, Year 1 = 1).
function Calendar.totalDays(d: Date): number
	return (d.year - 1) * 4 * T.DaysPerSeason + (d.season - 1) * T.DaysPerSeason + d.day
end

function Calendar.nextDay(d: Date): Date
	local day, season, year = d.day + 1, d.season, d.year
	if day > T.DaysPerSeason then
		day = 1
		season += 1
		if season > #T.Seasons then
			season = 1
			year += 1
		end
	end
	return { day = day, season = season, year = year }
end

-- "6:10 am" style clock text for minutes since midnight (may exceed 24h).
function Calendar.formatTime(minutes: number): string
	local m = minutes % (24 * 60)
	local h = m // 60
	local mm = m % 60
	local suffix = if h < 12 then "am" else "pm"
	local h12 = h % 12
	if h12 == 0 then
		h12 = 12
	end
	return string.format("%d:%02d %s", h12, mm, suffix)
end

function Calendar.formatDate(d: Date): string
	return `{Calendar.weekdayName(d.day)}. {d.day}`
end

function Calendar.formatLong(d: Date): string
	return `{T.Seasons[d.season]} {d.day}, Year {d.year}`
end

return Calendar
