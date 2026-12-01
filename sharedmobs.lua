local unitscan = UnitscanTurtleHC
local filename = 'UnitScanTurtleHC_Mobs'
local supported = type(ImportFile) == 'function' and type(ExportFile) == 'function'

local function encode(value)
	return (string.gsub(value, '[%%|%c]', function(char)
		return string.format('%%%02X', string.byte(char))
	end))
end

local function decode(value)
	return (string.gsub(value, '%%(%x%x)', function(hex)
		return string.char(tonumber(hex, 16))
	end))
end

local function read_lists()
	local ok, data = pcall(ImportFile, filename)
	if not ok then return end
	local ignored, zones, ignored_zones = {}, {}, {}
	if data == nil or data == false then return ignored, zones, ignored_zones end
	if type(data) ~= 'string' or string.sub(data, 1, 5) ~= 'USM1\n'
		or string.sub(data, -4) ~= 'END\n' then return end

	local cursor = 6
	while cursor <= string.len(data) - 4 do
		local first, last, line = string.find(data, '([^\n]+)\n', cursor)
		if first ~= cursor then return end
		cursor = last + 1
		local _, _, name = string.find(line, '^I|([^|]+)$')
		local ignored_zone
		if not name then
			local _, _, parsed_name, zone = string.find(line, "^I|([^|]+)|([^|]+)$")
			name, ignored_zone = parsed_name, zone
		end
		if name then
			name = decode(name)
			local key = strupper(name)
			ignored[key] = name
			ignored_zones[key] = ignored_zone and decode(ignored_zone)
		else
			local _, _, zone, mob = string.find(line, '^Z|([^|]+)|([^|]+)$')
			if not zone then return end
			zone, mob = decode(zone), decode(mob)
			zones[zone] = zones[zone] or {}
			zones[zone][strupper(mob)] = mob
		end
	end
	return ignored, zones, ignored_zones
end

local function write_lists(ignored, zones, ignored_zones)
	local lines = {}
	for key, name in pairs(ignored) do
		local zone = ignored_zones[key]
		table.insert(lines, 'I|' .. encode(name) .. (zone and '|' .. encode(zone) or ''))
	end
	for zone, names in pairs(zones) do
		for _, name in pairs(names) do
			table.insert(lines, 'Z|' .. encode(zone) .. '|' .. encode(name))
		end
	end
	table.sort(lines)
	local content = 'USM1\n' .. table.concat(lines, '\n')
	if lines[1] then content = content .. '\n' end
	content = content .. 'END\n'
	local ok = pcall(ExportFile, filename, content)
	if not ok then return false end
	local read_ok, written = pcall(ImportFile, filename)
	return read_ok and written == content
end

local function load_lists()
	local ignored, zones, ignored_zones
	if supported then
		ignored, zones, ignored_zones = read_lists()
	else
		return unitscan_settings.ignored, unitscan_settings.zoneMobs, unitscan_settings.ignoredZones or {}
	end
	if not ignored then return end

	if not unitscan_settings.sharedMobsMigrated then
		local changed = false
		for key, name in pairs(unitscan_settings.ignored) do
			if not ignored[key] then
				ignored[key] = name
				ignored_zones[key] = (unitscan_settings.ignoredZones or {})[key]
				changed = true
			end
		end
		for zone, names in pairs(unitscan_settings.zoneMobs) do
			zones[zone] = zones[zone] or {}
			for key, name in pairs(names) do
				if not zones[zone][key] then zones[zone][key] = name; changed = true end
			end
		end
		if changed and not write_lists(ignored, zones, ignored_zones) then return end
		unitscan_settings.sharedMobsMigrated = true
	end
	return ignored, zones, ignored_zones
end

local file_error = 'Could not update the shared mob lists in Imports.'

function unitscan.load_shared_mobs()
	local ignored, zones, ignored_zones = load_lists()
	if ignored then
		unitscan_settings.ignored = ignored
		unitscan_settings.zoneMobs = zones
		unitscan_settings.ignoredZones = ignored_zones
	elseif supported then
		unitscan.print(file_error)
	end
end

function unitscan.save_mob_entry(key, name, zone, ignored_zone)
	local ignored, zones, ignored_zones = load_lists()
	if not ignored then return false, file_error end
	if zone then
		local names = zones[zone] or {}
		if name and names[key] then return false, names[key] .. ' is already registered for ' .. zone .. '.' end
		names[key] = name
		zones[zone] = next(names) and names or nil
	else
		ignored[key] = name
		ignored_zones[key] = name and (ignored_zone or ignored_zones[key]) or nil
	end
	if supported and not write_lists(ignored, zones, ignored_zones) then return false, file_error end
	unitscan_settings.ignored = ignored
	unitscan_settings.zoneMobs = zones
	unitscan_settings.ignoredZones = ignored_zones
	return true
end
