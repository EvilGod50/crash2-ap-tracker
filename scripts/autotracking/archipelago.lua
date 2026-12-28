ScriptHost:LoadScript("scripts/autotracking/item_mapping.lua")
ScriptHost:LoadScript("scripts/autotracking/location_mapping.lua")
ScriptHost:LoadScript("scripts/autotracking/slot_options.lua")

CUR_INDEX = -1

-- Used for debugging tables only
function dump_table(o, depth)
    if depth == nil then
        depth = 0
    end
    if type(o) == 'table' then
        local tabs = ('	'):rep(depth)
        local tabs2 = ('	'):rep(depth + 1)
        local s = '{\n'
        for k, v in pairs(o) do
            if type(k) ~= 'number' then
                k = '"' .. k .. '"'
            end
            s = s .. tabs2 .. '[' .. k .. '] = ' .. dump_table(v, depth + 1) .. ',\n'
        end
        return s .. tabs .. '}'
    else
        return tostring(o)
    end
end

if Highlight then
    HintStatus = {
		[40] = Highlight.None,
		[0] = Highlight.Unspecified,
		[20] = Highlight.Avoid,
        [10] = Highlight.NoPriority,
        [30] = Highlight.Priority,
    }
end

function onClear(slotdata)

    CUR_INDEX = -1
	
    -- reset locations
    for _, slotdata in pairs(LOCATION_MAPPING) do
        for _, loc in pairs(slotdata) do
            if loc then
                local loc_obj = Tracker:FindObjectForCode(loc)
                if loc_obj then
                    if loc:sub(1, 1) == "@" then
                        loc_obj.AvailableChestCount = loc_obj.ChestCount
                    else
                        loc_obj.Active = false
					end
				else
					print ("onClear: could not find location object for code %s", loc)
                end
            end
        end
    end
	
    -- reset items to fresh run default settings
	Tracker:FindObjectForCode("Crystal").AcquiredCount = 0
	Tracker:FindObjectForCode("BlueGem").Active = false
	Tracker:FindObjectForCode("RedGem").Active = false
	Tracker:FindObjectForCode("GreenGem").Active = false
	Tracker:FindObjectForCode("YellowGem").Active = false
	Tracker:FindObjectForCode("PurpleGem").Active = false
	Tracker:FindObjectForCode("Polar").Active = true
	Tracker:FindObjectForCode("Jetpack").Active = true
	Tracker:FindObjectForCode("Jetboard").Active = true
	Tracker:FindObjectForCode("Fireflies").Active = true
	Tracker:FindObjectForCode("Crawl").Active = true
	Tracker:FindObjectForCode("Slide").Active = true
	Tracker:FindObjectForCode("GroundSpin").Active = true
	Tracker:FindObjectForCode("SlideSpin").Active = true
	Tracker:FindObjectForCode("JumpSpin").Active = true
	Tracker:FindObjectForCode("HighJumpSpin").Active = true
	Tracker:FindObjectForCode("Slam").Active = true
	Tracker:FindObjectForCode("CrouchJump").Active = true
	Tracker:FindObjectForCode("SlideJump").Active = true
	Tracker:FindObjectForCode("Dig").Active = true
	
	-- reset options
	Tracker:FindObjectForCode("levelexitlocations").Active = false
	Tracker:FindObjectForCode("redgemearly").Active = false
	Tracker:FindObjectForCode("roadtoruingem").Active = false
	Tracker:FindObjectForCode("ruinationskipgreen").Active = false
	Tracker:FindObjectForCode("fruitsanity").AcquiredCount = 0
	Tracker:FindObjectForCode("excludedifficultwumpas").Active = false
	Tracker:FindObjectForCode("lifesanity").Active = false
	Tracker:FindObjectForCode("randomizewarpdestinations").Active = false
	Tracker:FindObjectForCode("gimmicklock").Active = false
	Tracker:FindObjectForCode("jetpacklocklogic").AcquiredCount = 0
	Tracker:FindObjectForCode("jetboardlocklogic").AcquiredCount = 0
	Tracker:FindObjectForCode("polarlocklogic").AcquiredCount = 0
	Tracker:FindObjectForCode("fireflylocklogic").AcquiredCount = 0
	Tracker:FindObjectForCode("abilitylock").Active = false
	Tracker:FindObjectForCode("abilitylocklogic").AcquiredCount = 0
	
	connected = true
	slot_options(slotdata)
	warp_room_destinations(slotdata)
	lifes = slotdata["life_count_checks"]
	
	playerid = Archipelago.PlayerNumber or -1
	teamnum = Archipelago.TeamNumber or -1
	if AutoTracker:GetConnectionState("AP") == 3 or teamnum ~= nil or teamnum ~= -1 or playerid ~= nil or playerid ~= -1 then
		hintkeys = { string.format("_read_hints_%s_%s", teamnum, playerid) }
	end
	Archipelago:SetNotify(hintkeys)
	Archipelago:Get(hintkeys)
end

-- Setup Warp Room Rando
function warp_room_destinations(slotdata)
	if slotdata["warp_room_destinations"] ~= nil then
		local warp = slotdata["warp_room_destinations"]
		warproom1 = {warp[5], warp[4], warp[3], warp[2], warp[1]}
		warproom2 = {warp[10], warp[9], warp[8], warp[7], warp[6]}
		warproom3 = {warp[15], warp[14], warp[13], warp[12], warp[11]}
		warproom4 = {warp[20], warp[19], warp[18], warp[17], warp[16]}
		warproom5 = {warp[25], warp[24], warp[23], warp[22], warp[21]}
	end
end

function onItem(index, item_id, item_name, player_number)
    if index <= CUR_INDEX then
        return
    end
	
    CUR_INDEX = index;
	local itemnospace = item_name:gsub("%s", "")
	local itemtracker = Tracker:FindObjectForCode(itemnospace)
	if itemtracker ~= nil then
		if itemtracker.Type == "toggle" then
			itemtracker.Active = true
		elseif itemtracker.Type == "consumable" then
			itemtracker.AcquiredCount = itemtracker.AcquiredCount + itemtracker.Increment
		end
	else
		print ("onItem: could not find item mapping for id %s", itemnospace)
	end	
end

function onLocation(location_id, location_name)	
    local l = LOCATION_MAPPING[location_id]
    if not l or not l[1] then
        print ("onLocation: could not find location mapping for id %s", location_id)
        return
    end

    for _, location in pairs(l) do
        local locationobj = Tracker:FindObjectForCode(location)
        if locationobj then
            if location:sub(1, 1) == "@" then
                locationobj.AvailableChestCount = locationobj.AvailableChestCount - 1
            else
                locationobj.Active = false
            end
        else
            print ("onLocation: could not find object for code %s", location)
        end
    end
end

function onHintsUpdate(key, value, oldvalue)
    if value ~= nil and value ~= 0 then
        updateHint(value)
	end
end
function updateHint(hints)
	if not Highlight then
		return 
	end
    
    for _, locations in pairs(LOCATION_MAPPING) do
        for _, location in pairs(locations) do
            if location:sub(1, 1) == "@" then
                local obj = Tracker:FindObjectForCode(location)
                obj.Highlight = 0
            end
        end
    end
    
    for _, hint in ipairs(hints) do
        if hint.finding_player == playerid then
            local mapping = LOCATION_MAPPING[hint.location]
            val = HintStatus[hint.status]
            local locations = (type(mapping) == "table") and mapping or { mapping }
            for _, location in ipairs(locations) do
                if location:sub(1, 1) == "@" then
                    local obj = Tracker:FindObjectForCode(location)
                    if hint.found == false then
                        obj.Highlight = val
                    end
                end
            end
        end
    end
end
	   
Archipelago:AddClearHandler("clear handler", onClear)
Archipelago:AddItemHandler("item handler", onItem)
Archipelago:AddLocationHandler("location handler", onLocation)

Archipelago:AddRetrievedHandler("retrieved handler", onHintsUpdate)
Archipelago:AddSetReplyHandler("set reply handler", onHintsUpdate)