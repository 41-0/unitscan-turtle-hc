local unitscan = UnitscanTurtleHC
local filename = 'UnitScanTurtleHC_DangerousMobs'
local defaults = {
	["Silverpine Forest"] = {"Son of Arugal"},
	["Duskwood"] = {"Stitches", "Mor'Ladim", "Unseen", "Dark Rider"},
	["Alterac Mountains"] = {"Narillasanz"},
	["Loch Modan"] = {"Haren Swifthoof", "Gradok", "Thragomm"},
	["Un'Goro Crater"] = {"Devilsaur", "Ironhide Devilsaur", "Tyrant Devilsaur", "King Mosh"},
	["The Barrens"] = {"Foreman Grills", "Aean Swiftriver", "Hannah Bladeleaf", "Marcus Bel", "Thora Feathermoon"},
	["Blasted Lands"] = {"Teremus the Devourer"},
	["Eastern Plaguelands"] = {"Crimson Courier"},
	["Badlands"] = {"Zaricotl"},
	["Westfall"] = {"Vultros"},
	["Gilneas"] = {"Firstborn of Arugal"},
	["Balor"] = {"Gnaws"},
	["Felwood"] = {"Xalvic Blackclaw", "Faladar Starsplinter"},
	["Moonwhisper Coast"] = {"Larnaea"},
}

local function zone_key(zone)
	local key = strupper(unitscan.trim(zone or ''))
	if key == 'BARRENS' then return 'THE BARRENS' end
	return key
end

local function default_list()
	local list = {}
	for zone, names in pairs(defaults) do
		local entries = {}
		for _, name in ipairs(names) do entries[strupper(name)] = name end
		list[zone_key(zone)] = entries
	end
	return list
end

local function encode(value)
	return (string.gsub(value, '[%%|%c]', function(c)
		return string.format('%%%02X', string.byte(c))
	end))
end

local function decode(value)
	return (string.gsub(value, '%%(%x%x)', function(hex) return string.char(tonumber(hex, 16)) end))
end

local function read_saved_list()
	if type(ImportFile) ~= 'function' or type(ExportFile) ~= 'function' then
		return unitscan_settings.dangerousMobs or default_list(), (unitscan_settings.dangerousMobsV1603 and 3 or (unitscan_settings.dangerousMobsV1602 and 2 or 1))
	end
	local ok, data = pcall(ImportFile, filename)
	if not ok then return end
	if data == nil or data == false then return unitscan_settings.dangerousMobs or default_list(), (unitscan_settings.dangerousMobsV1603 and 3 or (unitscan_settings.dangerousMobsV1602 and 2 or 1)) end
	if type(data) ~= 'string' or string.sub(data, -4) ~= 'END\n' then return end
	local header = string.sub(data, 1, 5)
	if header ~= 'USD1\n' and header ~= 'USD2\n' and header ~= 'USD3\n' then return end
	local list, cursor = {}, 6
	while cursor <= string.len(data) - 4 do
		local first, last, zone, name = string.find(data, '([^|\n]+)|([^|\n]+)\n', cursor)
		if first ~= cursor then return end
		cursor = last + 1
		zone, name = zone_key(decode(zone)), decode(name)
		list[zone] = list[zone] or {}
		list[zone][strupper(name)] = name
	end
	return list, tonumber(string.sub(header, 4, 4))
end

local function write_list(list)
	if type(ImportFile) ~= 'function' or type(ExportFile) ~= 'function' then return true end
	local lines = {}
	for zone, names in pairs(list) do
		for _, name in pairs(names) do table.insert(lines, encode(zone) .. '|' .. encode(name)) end
	end
	table.sort(lines)
	local content = 'USD3\n'
	if lines[1] then content = content .. table.concat(lines, '\n') .. '\n' end
	content = content .. 'END\n'
	local ok = pcall(ExportFile, filename, content)
	if not ok then return false end
	local read_ok, actual = pcall(ImportFile, filename)
	return read_ok and actual == content
end

-- Upgrade existing lists once, including the shared file. Respect later removals.
local function read_list()
	local list, version = read_saved_list()
	if list and version < 3 then
		if version < 2 then
			list.FELWOOD = list.FELWOOD or {}
			list.FELWOOD['FALADAR STARSPLINTER'] = 'Faladar Starsplinter'
		end
		list['MOONWHISPER COAST'] = list['MOONWHISPER COAST'] or {}
		list['MOONWHISPER COAST'].LARNAEA = 'Larnaea' 
		if write_list(list) then
			unitscan_settings.dangerousMobsV1602 = true
			unitscan_settings.dangerousMobsV1603 = true
		else
			unitscan.print('Could not save the updated dangerous mob list.')
		end
	end
	return list
end

function unitscan.load_dangerous_mobs()
	local list = read_list()
	if list then
		unitscan_settings.dangerousMobs = list
	else
		unitscan_settings.dangerousMobs = unitscan_settings.dangerousMobs or default_list()
		unitscan.print('Could not read the dangerous mob list in Imports.')
	end
end

function unitscan.dangerous_in_zone(zone)
	return (unitscan_settings.dangerousMobs or {})[zone_key(zone)] or {}
end

function unitscan.set_dangerous_mob(name, zone, remove)
	name, zone = unitscan.trim(name or ''), zone_key(zone)
	if name == '' or zone == '' then return false, 'Enter both a mob name and a zone name.' end
	local list = read_list()
	if not list then return false, 'Could not read the dangerous mob list.' end
	-- Copy before making changes so a failed save does not alter the active list.
	local updated = {}
	for z, names in pairs(list) do
		updated[z] = {}
		for key, value in pairs(names) do updated[z][key] = value end
	end
	local entries = updated[zone] or {}
	entries[strupper(name)] = not remove and name or nil
	updated[zone] = next(entries) and entries or nil
	if not write_list(updated) then return false, 'Could not save the dangerous mob list.' end
	unitscan_settings.dangerousMobs = updated
	unitscan.load_zonetargets()
	return true, (remove and 'Removed ' or 'Marked dangerous: ') .. name .. ' (' .. zone .. ').'
end
