local unitscan = UnitscanTurtleHC
local PAGE_SIZE = 7
local scan_checkbox
local minimap_button
local minimap_icon

local function update_scan_controls()
	local enabled = unitscan_settings.enabled
	if scan_checkbox then scan_checkbox:SetChecked(enabled and 1 or 0) end
	if minimap_icon then
		local brightness = enabled and 1 or 0.45
		minimap_icon:SetVertexColor(brightness, brightness, brightness)
	end
end

function unitscan.set_scan_enabled(enabled)
	unitscan_settings.enabled = enabled
	if not enabled then
		unitscan.clear_alerts()
		unitscan.stop_flash()
	end
	update_scan_controls()
end

local function label(parent, text, x, y, font)
	local widget = parent:CreateFontString(nil, 'OVERLAY', font or 'GameFontNormal')
	widget:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, y)
	widget:SetText(text)
	return widget
end

local function button(parent, text, x, y, width, on_click)
	local widget = CreateFrame('Button', nil, parent, 'UIPanelButtonTemplate')
	widget:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, y)
	widget:SetWidth(width)
	widget:SetHeight(24)
	widget:SetText(text)
	widget:SetScript('OnClick', on_click)
	return widget
end

local function input(parent, name, x, y, width, limit)
	local widget = CreateFrame('EditBox', name, parent, 'InputBoxTemplate')
	widget:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, y)
	widget:SetWidth(width)
	widget:SetHeight(24)
	widget:SetMaxLetters(limit)
	widget:SetAutoFocus(false)
	widget:SetScript('OnEscapePressed', function() this:ClearFocus() end)
	return widget
end

local function checkbox(parent, text, y, on_click)
	local widget = CreateFrame('CheckButton', nil, parent)
	widget:SetPoint('TOPLEFT', parent, 'TOPLEFT', 18, y)
	widget:SetWidth(26)
	widget:SetHeight(26)
	widget:SetNormalTexture([[Interface\Buttons\UI-CheckBox-Up]])
	widget:SetPushedTexture([[Interface\Buttons\UI-CheckBox-Down]])
	widget:SetHighlightTexture([[Interface\Buttons\UI-CheckBox-Highlight]], 'ADD')
	widget:SetCheckedTexture([[Interface\Buttons\UI-CheckBox-Check]])
	label(parent, text, 50, y - 6)
	widget:SetScript('OnClick', on_click)
	return widget
end

local function create_options()
	local panel = CreateFrame('Frame', 'UnitscanTurtleHCOptions', UIParent)
	panel:Hide()
	panel:SetPoint('CENTER', UIParent, 'CENTER',
		tonumber(unitscan_settings.optionsX) or 0, tonumber(unitscan_settings.optionsY) or 0)
	panel:SetMovable(true)
	panel:SetClampedToScreen(true)
	panel:SetWidth(420)
	panel:SetHeight(494)
	panel:SetFrameStrata('DIALOG')
	panel:EnableMouse(true)
	panel:SetBackdrop({
		bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]],
		edgeFile = [[Interface\DialogFrame\UI-DialogBox-Border]],
		tile = true, tileSize = 32, edgeSize = 32,
		insets = {left = 10, right = 10, top = 10, bottom = 10},
	})
	local close = CreateFrame('Button', nil, panel, 'UIPanelCloseButton')
	close:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -5, -5)
	tinsert(UISpecialFrames, panel:GetName())

	local settings = CreateFrame('Frame', nil, panel)
	settings:SetAllPoints(panel)
	label(settings, 'UnitScan Turtle-HC', 22, -22, 'GameFontNormalLarge')

	scan_checkbox = checkbox(settings, 'Enable scanning', -52, function()
		unitscan.set_scan_enabled(this:GetChecked() and true or false)
	end)
	local attack_warning = label(settings,
		'Scanning pauses during Auto Shot, wand Shoot, and melee Auto Attack.',
		22, -81, 'GameFontHighlightSmall')
	attack_warning:SetWidth(376)
	attack_warning:SetJustifyH('LEFT')
	attack_warning:SetTextColor(1, 0.82, 0.25)
	local model = checkbox(settings, 'Show character model', -100, function()
		unitscan_settings.showModel = this:GetChecked() and true or false
		if not unitscan_settings.showModel then unitscan.hide_model() end
	end)
	local flash = checkbox(settings, 'Screen flash', -124, function()
		unitscan_settings.flash = this:GetChecked() and true or false
		if not unitscan_settings.flash then unitscan.stop_flash() end
	end)

	local play_sound = checkbox(settings, 'Play warning sound', -148, function()
		unitscan_settings.playSound = this:GetChecked() and true or false
	end)

	label(settings, 'Warning sound (MPQ path, blank = default)', 22, -178)
	local sound = input(settings, 'UnitscanTurtleHCSound', 27, -198, 365, 255)
	label(settings, 'Alert scale (0.5 to 2)', 22, -231)
	local scale = input(settings, 'UnitscanTurtleHCScale', 262, -225, 110, 12)
	label(settings, 'Minimum display time (seconds)', 22, -263)
	local minimum = input(settings, 'UnitscanTurtleHCMinimum', 262, -257, 110, 12)
	label(settings, 'Snooze duration (minutes)', 22, -295)
	local snooze = input(settings, 'UnitscanTurtleHCSnooze', 262, -289, 110, 3)
	local status = label(settings, '', 22, -357, 'GameFontHighlightSmall')

	local function apply()
		local new_scale = tonumber(scale:GetText())
		local new_minimum = tonumber(minimum:GetText())
		if not new_scale or not (new_scale >= 0.5 and new_scale <= 2) then
			status:SetText('Enter an alert scale from 0.5 to 2.')
			return
		end
		if not new_minimum or new_minimum < 0 or new_minimum - new_minimum ~= 0 then
			status:SetText('Enter a non-negative number of seconds.')
			return
		end
		local minutes = tonumber(snooze:GetText())
		if not minutes or minutes < 1 or minutes > 999 or math.floor(minutes) ~= minutes then
			status:SetText('Enter a snooze duration from 1 to 999 minutes.')
			return
		end
		local path = unitscan.trim(sound:GetText())
		if path == '' then path = unitscan.defaults.sound end
		unitscan_settings.sound = path
		unitscan_settings.scale = new_scale
		unitscan_settings.minimum = new_minimum
		unitscan_settings.snoozeMinutes = minutes
		unitscan.anchor:SetScale(new_scale)
		sound:SetText(path)
		sound:ClearFocus()
		scale:ClearFocus()
		minimum:ClearFocus()
		snooze:ClearFocus()
		status:SetText('Settings saved.')
	end

	button(settings, 'Apply', 22, -323, 85, apply)
	sound:SetScript('OnEnterPressed', apply)
	scale:SetScript('OnEnterPressed', apply)
	minimum:SetScript('OnEnterPressed', apply)
	snooze:SetScript('OnEnterPressed', apply)

	local ignored = CreateFrame('Frame', nil, panel)
	ignored:SetAllPoints(panel)
	ignored:Hide()
	label(ignored, 'Ignored Mobs', 22, -22, 'GameFontNormalLarge')
	label(ignored, 'Enter a mob name as it appears in game.', 22, -55, 'GameFontHighlightSmall')
	local name_input = input(ignored, 'UnitscanTurtleHCIgnoreName', 27, -73, 276, 100)
	local page_label = label(ignored, '', 183, -409, 'GameFontHighlightSmall')
	local rows = {}
	local page = 1
	local refresh

	local function remove()
		local saved, message = unitscan.save_mob_entry(this.key, nil)
		if not saved then unitscan.print(message) end
		refresh()
	end

	for i = 1, PAGE_SIZE do
		local y = -111 - (i - 1) * 40
		local name = label(ignored, '', 22, y - 5, 'GameFontHighlight')
		name:SetWidth(280)
		name:SetHeight(16)
		name:SetJustifyH('LEFT')
		local zone = label(ignored, '', 22, y - 21, 'GameFontHighlightSmall')
		zone:SetWidth(280)
		zone:SetHeight(16)
		zone:SetJustifyH('LEFT')
		rows[i] = {name = name, zone = zone, remove = button(ignored, 'Remove', 318, y, 80, remove)}
	end

	local previous = button(ignored, 'Previous', 105, -402, 72, function()
		page = page - 1
		refresh()
	end)
	local next_page = button(ignored, 'Next', 252, -402, 65, function()
		page = page + 1
		refresh()
	end)
	local empty = label(ignored, 'No ignored mobs.', 22, -121, 'GameFontHighlight')

	refresh = function()
		local keys = {}
		for key in pairs(unitscan_settings.ignored) do tinsert(keys, key) end
		local zones = unitscan_settings.ignoredZones or {}
		sort(keys, function(a, b)
			local zone_a = zones[a] and strupper(zones[a])
			local zone_b = zones[b] and strupper(zones[b])
			if zone_a == zone_b then return a < b end
			if not zone_a then return false end
			if not zone_b then return true end
			return zone_a < zone_b
		end)
		local count = table.getn(keys)
		local pages = math.max(1, math.ceil(count / PAGE_SIZE))
		page = math.min(math.max(page, 1), pages)
		page_label:SetText(page .. ' / ' .. pages)
		if page > 1 then previous:Enable() else previous:Disable() end
		if page < pages then next_page:Enable() else next_page:Disable() end
		if count == 0 then empty:Show() else empty:Hide() end
		for i = 1, PAGE_SIZE do
			local row = rows[i]
			local key = keys[(page - 1) * PAGE_SIZE + i]
			row.remove.key = key
			if key then
				row.name:SetText(unitscan_settings.ignored[key])
				row.zone:SetText(zones[key] or 'Unknown zone')
				row.zone:Show()
				row.name:Show()
				row.remove:Show()
			else
				row.zone:Hide()
				row.name:Hide()
				row.remove:Hide()
			end
		end
	end

	local function add()
		local name = unitscan.trim(name_input:GetText())
		if name == '' then return end
		if not unitscan.ignore(name) then return end
		name_input:SetText('')
		name_input:ClearFocus()
		refresh()
	end

	button(ignored, 'Add', 318, -73, 80, add)
	name_input:SetScript('OnEnterPressed', add)
	button(ignored, 'Back', 22, -402, 70, function()
		name_input:ClearFocus()
		ignored:Hide()
		settings:Show()
	end)
	button(settings, 'Ignored Mobs', 22, -384, 120, function()
		sound:ClearFocus()
		scale:ClearFocus()
		minimum:ClearFocus()
		snooze:ClearFocus()
		settings:Hide()
		ignored:Show()
		refresh()
	end)

	local add_mob = CreateFrame('Frame', nil, panel)
	add_mob:SetAllPoints(panel)
	add_mob:Hide()
	label(add_mob, 'Add Mob', 22, -22, 'GameFontNormalLarge')
	label(add_mob, 'Mob name', 22, -62)
	local mob_name = input(add_mob, 'UnitscanTurtleHCAddMobName', 27, -82, 365, 100)
	label(add_mob, 'Zone name', 22, -122)
	local zone_name = input(add_mob, 'UnitscanTurtleHCAddMobZone', 27, -142, 365, 100)
	local add_status = label(add_mob, '', 22, -216, 'GameFontHighlightSmall')
	add_status:SetWidth(376)
	add_status:SetJustifyH('LEFT')

	local command_help = label(add_mob,
		'Select a mob and type |cffffffff/unitscan add|r in chat to add it to your current zone.',
		22, -270, 'GameFontHighlightSmall')
	command_help:SetWidth(376)
	command_help:SetJustifyH('LEFT')

	local function save_mob()
		local added, message = unitscan.add_zone_mob(mob_name:GetText(), zone_name:GetText())
		add_status:SetText(message)
		if added then
			mob_name:SetText('')
			mob_name:ClearFocus()
			zone_name:ClearFocus()
		end
	end

	button(add_mob, 'Add', 22, -182, 85, save_mob)
	mob_name:SetScript('OnEnterPressed', save_mob)
	zone_name:SetScript('OnEnterPressed', save_mob)
	button(add_mob, 'Back', 22, -384, 70, function()
		mob_name:ClearFocus()
		zone_name:ClearFocus()
		add_mob:Hide()
		settings:Show()
	end)
	button(settings, 'Add Mob', 150, -384, 100, function()
		sound:ClearFocus()
		scale:ClearFocus()
		minimum:ClearFocus()
		snooze:ClearFocus()
		mob_name:SetText('')
		zone_name:SetText(GetZoneText() or '')
		add_status:SetText('')
		settings:Hide()
		add_mob:Show()
	end)

	local added_mobs = CreateFrame('Frame', nil, panel)
	added_mobs:SetAllPoints(panel)
	added_mobs:Hide()
	label(added_mobs, 'Added Mobs', 22, -22, 'GameFontNormalLarge')
	local added_status = label(added_mobs, '', 22, -353, 'GameFontHighlightSmall')
	local added_page_label = label(added_mobs, '', 183, -391, 'GameFontHighlightSmall')
	local added_rows, entries = {}, {}
	local added_page = 1
	local refresh_added

	for i = 1, PAGE_SIZE do
		local y = -58 - (i - 1) * 41
		local name = label(added_mobs, '', 22, y, 'GameFontHighlight')
		local zone = label(added_mobs, '', 22, y - 16, 'GameFontHighlightSmall')
		name:SetWidth(280)
		name:SetHeight(16)
		name:SetJustifyH('LEFT')
		zone:SetWidth(280)
		zone:SetHeight(16)
		zone:SetJustifyH('LEFT')
		local row = {name = name, zone = zone}
		row.remove = button(added_mobs, 'Remove', 318, y, 80, function()
			local entry = row.entry
			local saved, message = unitscan.save_mob_entry(entry.key, nil, entry.zone)
			if saved then
				unitscan.load_zonetargets()
				added_status:SetText('')
				refresh_added()
			else
				added_status:SetText(message)
			end
		end)
		added_rows[i] = row
	end

	local added_previous = button(added_mobs, 'Previous', 105, -384, 72, function()
		added_page = added_page - 1
		refresh_added()
	end)
	local added_next = button(added_mobs, 'Next', 252, -384, 65, function()
		added_page = added_page + 1
		refresh_added()
	end)
	local added_empty = label(added_mobs, 'No added mobs.', 22, -58, 'GameFontHighlight')

	refresh_added = function()
		entries = {}
		for zone, names in pairs(unitscan_settings.zoneMobs) do
			for key, name in pairs(names) do
				table.insert(entries, {zone = zone, key = key, name = name})
			end
		end
		table.sort(entries, function(a, b)
			if a.zone == b.zone then return a.key < b.key end
			return a.zone < b.zone
		end)
		local count = table.getn(entries)
		local pages = math.max(1, math.ceil(count / PAGE_SIZE))
		added_page = math.min(math.max(added_page, 1), pages)
		added_page_label:SetText(added_page .. ' / ' .. pages)
		if added_page > 1 then added_previous:Enable() else added_previous:Disable() end
		if added_page < pages then added_next:Enable() else added_next:Disable() end
		if count == 0 then added_empty:Show() else added_empty:Hide() end
		for i, row in ipairs(added_rows) do
			local entry = entries[(added_page - 1) * PAGE_SIZE + i]
			row.entry = entry
			if entry then
				row.name:SetText(entry.name)
				row.zone:SetText(entry.zone)
				row.name:Show()
				row.zone:Show()
				row.remove:Show()
			else
				row.name:Hide()
				row.zone:Hide()
				row.remove:Hide()
			end
		end
	end

	button(added_mobs, 'Back', 22, -384, 70, function()
		added_mobs:Hide()
		settings:Show()
	end)
	button(settings, 'Added Mobs', 258, -384, 120, function()
		sound:ClearFocus()
		scale:ClearFocus()
		minimum:ClearFocus()
		snooze:ClearFocus()
		added_status:SetText('')
		refresh_added()
		settings:Hide()
		added_mobs:Show()
	end)

	local combat_pause = checkbox(settings, 'Pause scanning throughout combat', -414, function()
		unitscan_settings.pauseThroughoutCombat = this:GetChecked() and true or false
	end)

	local danger = CreateFrame('Frame', nil, panel)
	danger:SetAllPoints(panel)
	danger:Hide()
	label(danger, 'Dangerous Mobs', 22, -22, 'GameFontNormalLarge')
	label(danger, 'Mob name', 22, -54)
	local danger_name = input(danger, 'UnitscanDangerName', 27, -70, 180, 100)
	label(danger, 'Zone name', 222, -54)
	local danger_zone = input(danger, 'UnitscanDangerZone', 227, -70, 165, 100)
	local danger_status = label(danger, '', 22, -116, 'GameFontHighlightSmall')
	danger_status:SetWidth(376)
	danger_status:SetJustifyH('LEFT')
	label(danger, 'Danger warning sound (MPQ path, empty = default)', 22, -140)
	local danger_sound = input(danger, 'UnitscanDangerSound', 27, -158, 270, 255)
	local function save_danger_sound()
		local path = unitscan.trim(danger_sound:GetText())
		if path == '' then path = unitscan.defaults.dangerSound end
		unitscan_settings.dangerSound = path
		danger_sound:SetText(path)
		danger_sound:ClearFocus()
		danger_status:SetText('Sound saved.')
	end
	button(danger, 'Apply', 310, -158, 82, save_danger_sound)
	danger_sound:SetScript('OnEnterPressed', save_danger_sound)
	local danger_rows, danger_entries = {}, {}
	local danger_page = 1
	local refresh_danger
	local function save_danger()
		local ok, message = unitscan.set_dangerous_mob(danger_name:GetText(), danger_zone:GetText())
		danger_status:SetText(message)
		if ok then danger_name:SetText(''); refresh_danger() end
		danger_name:ClearFocus()
		danger_zone:ClearFocus()
	end
	button(danger, 'Add', 22, -94, 82, save_danger)
	label(danger, '/unitscan danger adds your current target.', 112, -99, 'GameFontHighlightSmall')
	danger_name:SetScript('OnEnterPressed', save_danger)
	danger_zone:SetScript('OnEnterPressed', save_danger)
	for i = 1, 6 do
		local y = -200 - (i - 1) * 38
		local name = label(danger, '', 22, y, 'GameFontHighlight')
		local zone = label(danger, '', 22, y - 16, 'GameFontHighlightSmall')
		name:SetWidth(280)
		name:SetHeight(16)
		name:SetJustifyH('LEFT')
		zone:SetWidth(280)
		zone:SetHeight(16)
		zone:SetJustifyH('LEFT')
		local row = {name = name, zone = zone}
		row.remove = button(danger, 'Remove', 310, y, 82, function()
			local entry = row.entry
			local ok, message = unitscan.set_dangerous_mob(entry.name, entry.zone, true)
			danger_status:SetText(message)
			if ok then refresh_danger() end
		end)
		danger_rows[i] = row
	end
	local danger_page_label = label(danger, '', 183, -451, 'GameFontHighlightSmall')
	local previous_danger = button(danger, 'Previous', 105, -444, 72, function()
		danger_page = danger_page - 1
		refresh_danger()
	end)
	local next_danger = button(danger, 'Next', 252, -444, 65, function()
		danger_page = danger_page + 1
		refresh_danger()
	end)
	refresh_danger = function()
		danger_entries = {}
		for zone, names in pairs(unitscan_settings.dangerousMobs) do
			for key, name in pairs(names) do
				table.insert(danger_entries, {zone = zone, key = key, name = name})
			end
		end
		table.sort(danger_entries, function(a, b)
			if a.zone == b.zone then return a.key < b.key end
			return a.zone < b.zone
		end)
		local pages = math.max(1, math.ceil(table.getn(danger_entries) / 6))
		danger_page = math.min(math.max(danger_page, 1), pages)
		danger_page_label:SetText(danger_page .. ' / ' .. pages)
		if danger_page > 1 then previous_danger:Enable() else previous_danger:Disable() end
		if danger_page < pages then next_danger:Enable() else next_danger:Disable() end
		for i, row in ipairs(danger_rows) do
			row.entry = danger_entries[(danger_page - 1) * 6 + i]
			if row.entry then
				row.name:SetText(row.entry.name)
				row.zone:SetText(row.entry.zone)
				row.name:Show()
				row.zone:Show()
				row.remove:Show()
			else
				row.name:Hide()
				row.zone:Hide()
				row.remove:Hide()
			end
		end
	end
	button(danger, 'Back', 22, -444, 70, function()
		danger_name:ClearFocus()
		danger_zone:ClearFocus()
		danger_sound:ClearFocus()
		danger:Hide()
		settings:Show()
	end)
	button(settings, 'Dangerous Mobs', 22, -446, 145, function()
		sound:ClearFocus()
		scale:ClearFocus()
		minimum:ClearFocus()
		snooze:ClearFocus()
		unitscan.load_dangerous_mobs()
		unitscan.load_zonetargets()
		danger_name:SetText('')
		danger_zone:SetText(GetZoneText() or '')
		danger_sound:SetText(unitscan_settings.dangerSound)
		danger_status:SetText('')
		refresh_danger()
		settings:Hide()
		danger:Show()
	end)

	local title_bar = CreateFrame('Frame', nil, panel)
	title_bar:SetPoint('TOPLEFT', panel, 'TOPLEFT', 14, -12)
	title_bar:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -42, -12)
	title_bar:SetHeight(36)
	title_bar:EnableMouse(true)
	title_bar:RegisterForDrag('LeftButton')

	local moving
	local function save_position()
		if not moving then return end
		moving = nil
		panel:StopMovingOrSizing()
		local x, y = panel:GetCenter()
		local parent_x, parent_y = UIParent:GetCenter()
		if not x or not y or not parent_x or not parent_y then return end

		unitscan_settings.optionsX = x - parent_x
		unitscan_settings.optionsY = y - parent_y
		panel:ClearAllPoints()
		panel:SetPoint('CENTER', UIParent, 'CENTER',
			unitscan_settings.optionsX, unitscan_settings.optionsY)
	end

	title_bar:SetScript('OnDragStart', function()
		moving = true
		panel:StartMoving()
	end)
	title_bar:SetScript('OnDragStop', save_position)
	panel:SetScript('OnHide', save_position)

	panel:SetScript('OnShow', function()
		danger:Hide()
		added_mobs:Hide()
		ignored:Hide()
		add_mob:Hide()
		settings:Show()
		update_scan_controls()
		combat_pause:SetChecked(unitscan_settings.pauseThroughoutCombat and 1 or 0)
		flash:SetChecked(unitscan_settings.flash and 1 or 0)
		play_sound:SetChecked(unitscan_settings.playSound and 1 or 0)
		model:SetChecked(unitscan_settings.showModel and 1 or 0)
		sound:SetText(unitscan_settings.sound)
		scale:SetText(tostring(unitscan_settings.scale))
		minimum:SetText(tostring(unitscan_settings.minimum))
		snooze:SetText(tostring(unitscan_settings.snoozeMinutes))
		status:SetText('')
	end)
	return panel
end

local options
function unitscan.toggle_options()
	if not unitscan_settings then return end
	if not options then options = create_options() end
	if options:IsShown() then options:Hide() else options:Show() end
end

local BUTTON_NAME = 'UnitscanTurtleHCMinimapButton'

local function is_bagged()
	for _, name in ipairs(MBB_Buttons or {}) do
		if name == BUTTON_NAME then return true end
	end
	return false
end

local function register_with_button_bag()
	if type(MBB_Include) ~= 'table' then return end
	local included
	for _, name in ipairs(MBB_Include) do
		if name == BUTTON_NAME then included = true; break end
	end
	if not included then table.insert(MBB_Include, BUTTON_NAME) end
	if type(MBB_CallBack) == 'table' and not MBB_CallBack[BUTTON_NAME] then
		MBB_CallBack[BUTTON_NAME] = function()
			minimap_button:RegisterForClicks('LeftButtonUp', 'RightButtonDown')
		end
	end
end

local function show_minimap_tooltip()
	GameTooltip:SetOwner(minimap_button, 'ANCHOR_LEFT')
	GameTooltip:AddLine('UnitScan Turtle-HC')
	if unitscan_settings.enabled then
		GameTooltip:AddLine('Scanning enabled', 0.4, 1, 0.4)
	else
		GameTooltip:AddLine('Scanning disabled', 1, 0.45, 0.45)
	end
	GameTooltip:AddLine('Left-click to toggle settings', 1, 1, 1)
	GameTooltip:AddLine('Right-click to toggle scanning', 1, 1, 1)
	if is_bagged() then
		GameTooltip:AddLine('Ctrl-right-click to unbag', 1, 1, 1)
	else
		GameTooltip:AddLine('Left-drag to move', 1, 1, 1)
	end
	GameTooltip:Show()
end

local screen_anchor

local function place_minimap_button(x, y)
	local scale = UIParent:GetEffectiveScale()
	local screen = WorldFrame or UIParent
	local screen_scale = screen:GetEffectiveScale()
	local left = (screen:GetLeft() or 0) * screen_scale - (UIParent:GetLeft() or 0) * scale
	local bottom = (screen:GetBottom() or 0) * screen_scale - (UIParent:GetBottom() or 0) * scale
	local half_width = minimap_button:GetWidth() * scale / 2
	local half_height = minimap_button:GetHeight() * scale / 2
	local right = left + screen:GetWidth() * screen_scale
	local top = bottom + screen:GetHeight() * screen_scale
	x = math.max(left + half_width, math.min(right - half_width, x))
	y = math.max(bottom + half_height, math.min(top - half_height, y))

	screen_anchor:ClearAllPoints()
	screen_anchor:SetPoint('CENTER', UIParent, 'BOTTOMLEFT', x / scale, y / scale)
	minimap_button:ClearAllPoints()
	minimap_button:SetPoint('CENTER', screen_anchor, 'CENTER', 0, 0)
	return x, y
end

local function position_minimap_button()
	if is_bagged() then return end
	local position = unitscan_settings.minimapPosition
	minimap_button:SetParent(UIParent)
	minimap_button:SetScale(1)
	if type(position) == 'table' and type(position.x) == 'number' and type(position.y) == 'number' then
		local x, y = position.x, position.y
		if position.space == 'screenFraction' then
			x, y = x * UIParent:GetWidth(), y * UIParent:GetHeight()
		end
		if position.space ~= 'screenPixels' then
			local scale = UIParent:GetEffectiveScale()
			x, y = x * scale, y * scale
		end
		place_minimap_button(x, y)
	else
		minimap_button:ClearAllPoints()
		minimap_button:SetPoint('TOP', Minimap, 'BOTTOM', 0, -8)
	end
	minimap_button:Show()
end

function unitscan.create_minimap_button()
	if minimap_button or not Minimap then return end

	local widget = CreateFrame('Button', BUTTON_NAME, UIParent)
	minimap_button = widget
	screen_anchor = CreateFrame('Frame', nil, UIParent)
	screen_anchor:SetWidth(1)
	screen_anchor:SetHeight(1)
	widget:SetWidth(31)
	widget:SetHeight(31)
	widget:SetFrameStrata('MEDIUM')
	widget:SetMovable(true)
	widget:EnableMouse(true)
	widget:SetHighlightTexture([[Interface\Minimap\UI-Minimap-ZoomButton-Highlight]], 'ADD')
	widget:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
	widget:RegisterForDrag('LeftButton')

	minimap_icon = widget:CreateTexture(nil, 'ARTWORK')
	minimap_icon:SetWidth(19)
	minimap_icon:SetHeight(19)
	minimap_icon:SetPoint('CENTER', widget, 'CENTER', -2, 0)
	minimap_icon:SetTexture([[Interface\Icons\Ability_Hunter_SniperShot]])
	minimap_icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	local border = widget:CreateTexture(nil, 'OVERLAY')
	border:SetWidth(53)
	border:SetHeight(53)
	border:SetPoint('TOPLEFT', widget, 'TOPLEFT', -2, 0)
	border:SetTexture([[Interface\Minimap\MiniMap-TrackingBorder]])

	local moving, dragged, offset_x, offset_y
	local restore_at
	local function drag_update()
		if not moving or is_bagged() then return end
		local x, y = GetCursorPosition()
		return place_minimap_button(x + offset_x, y + offset_y)
	end

	local function stop_drag()
		if not moving then return end
		local x, y = drag_update()
		if x and y then
			unitscan_settings.minimapPosition = {space = 'screenPixels', x = x, y = y}
		end
		moving = nil
		widget:SetScript('OnUpdate', nil)
		widget:SetUserPlaced(false)
	end

	widget:SetScript('OnMouseDown', function()
		if arg1 == 'LeftButton' then dragged = nil end
	end)
	widget:SetScript('OnDragStart', function()
		if is_bagged() then return end
		local center_x, center_y = widget:GetCenter()
		if not center_x or not center_y then return end
		local x, y = GetCursorPosition()
		local scale = UIParent:GetEffectiveScale()
		local button_scale = widget:GetEffectiveScale()
		offset_x = center_x * button_scale - (UIParent:GetLeft() or 0) * scale - x
		offset_y = center_y * button_scale - (UIParent:GetBottom() or 0) * scale - y
		moving, dragged = true, true
		GameTooltip:Hide()
		widget:SetScript('OnUpdate', drag_update)
	end)
	widget:SetScript('OnDragStop', stop_drag)
	widget:SetScript('OnHide', stop_drag)
	widget:SetScript('OnEnter', show_minimap_tooltip)
	widget:SetScript('OnLeave', function() GameTooltip:Hide() end)
	widget:SetScript('OnClick', function()
		if arg1 == 'RightButton' and not IsControlKeyDown() then
			unitscan.set_scan_enabled(not unitscan_settings.enabled)
			show_minimap_tooltip()
		elseif arg1 == 'LeftButton' and not dragged then
			unitscan.toggle_options()
		end
	end)
	widget:RegisterEvent('PLAYER_LOGIN')
	widget:RegisterEvent('ADDON_LOADED')
	widget:SetScript('OnEvent', function()
		register_with_button_bag()
		if event == 'PLAYER_LOGIN' then position_minimap_button() end
	end)
	local restore_frame = CreateFrame('Frame')
	restore_frame:RegisterEvent('PLAYER_ENTERING_WORLD')
	restore_frame:SetScript('OnEvent', function()
		restore_at = GetTime() + 2
		restore_frame:Show()
	end)
	restore_frame:SetScript('OnUpdate', function()
		if not restore_at or GetTime() < restore_at then return end
		restore_frame:Hide()
		restore_at = nil
		if not moving then position_minimap_button() end
	end)
	restore_frame:Hide()
	register_with_button_bag()
	position_minimap_button()
	update_scan_controls()
end
