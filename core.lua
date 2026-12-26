local ADDON_NAME = ...;
local Addon = LibStub("AceAddon-3.0"):NewAddon(select(2, ...), ADDON_NAME, "AceConsole-3.0", "AceEvent-3.0", "AceTimer-3.0", "LibSink-2.0")

local GetNumFactions = C_Reputation.GetNumFactions
local GetFactionDataByIndex = C_Reputation.GetFactionDataByIndex
local GetFactionDataByID = C_Reputation.GetFactionDataByID
local ExpandAllFactionHeaders = C_Reputation.ExpandAllFactionHeaders
local ExpandFactionHeader = C_Reputation.ExpandFactionHeader
local CollapseFactionHeader = C_Reputation.CollapseFactionHeader
local GetWatchedFactionData = C_Reputation.GetWatchedFactionData
local SetWatchedFactionByID = C_Reputation.SetWatchedFactionByID
local GetFactionParagonInfo = C_Reputation.GetFactionParagonInfo
local IsMajorFaction = C_Reputation.IsMajorFaction
local IsFactionParagon = C_Reputation.IsFactionParagon
local IsFactionParagonForCurrentPlayer = C_Reputation.IsFactionParagonForCurrentPlayer
local IsFactionActive = C_Reputation.IsFactionActive
local GetFriendshipReputation = C_GossipInfo.GetFriendshipReputation
local GetFriendshipReputationRanks = C_GossipInfo.GetFriendshipReputationRanks
local GetMajorFactionIDs = C_MajorFactions.GetMajorFactionIDs
local GetMajorFactionData = C_MajorFactions.GetMajorFactionData
local HasMaximumRenown = C_MajorFactions.HasMaximumRenown
local GetRenownLevels = C_MajorFactions.GetRenownLevels
local GetMajorFactionRenownInfo = C_MajorFactions.GetMajorFactionRenownInfo
local GetDelvesFactionForSeason = C_DelvesUI.GetDelvesFactionForSeason
local GetCurrencyInfo = C_CurrencyInfo.GetCurrencyInfo
local GetCurrencyInfoFromLink = C_CurrencyInfo.GetCurrencyInfoFromLink
local IsDelveInProgress = C_PartyInfo.IsDelveInProgress
local IsDelveComplete = C_PartyInfo.IsDelveComplete
local GetBestMapForUnit = C_Map.GetBestMapForUnit
local MAJOR_FACTION_REPUTATION_REWARD_ICON_FORMAT = {
    [9] = [[Interface\Icons\UI_MajorFaction_%s]],
    [10] = [[Interface\Icons\UI_MajorFactions_%s]],
}

local Debug = Addon.DEBUG
local Const = Addon.CONST
local Tags = Addon.TAGS
local Bars = Addon.Bars
local Options

local factionPanelFix = true
local lastNumFactions -- Reputation panel rows after the last setupFactions (headers restored)
local guildname
local private = {}
local icons = {}
local factions = {}
local factionsIDMap = {}
local delveFaction = {
    currencyID = 3068,
    currencyAltID = 2803,
    maps = {
        [2339] = true -- Dornogal
    }
}

Addon.Factions = factions

local AddonDB_Defaults = {
    profile = {
        Enabled = true,
        Reputation = {
            pattern = "[name] ([c_standing]): [c_change]/[c_session] ([currentPercent]) [bar]",
            barChar = "||",
            barLength = 20,
            barSolidWidth = 50,
            barSolidHeight = 10,
            barSolidTexture = "Blizzard",
            barSolidOffset = 0,
            showParagonCount = true,
            shortCharCount = 1,
            iconHeight = 0,
            iconStyle = "default",
            signTextPositive = "increased",
            signTextNegative = "decreased",
            paragonColorOverride = false,
            patternChatFrame = "[name] ([c_standing]): [c_change]/[c_session] ([currentPercent]) [bar]",
            patternChatFrameOverride = false,
            threshold = 0, -- no message for changes smaller than this (gains and losses alike), 0 = all
        },
        Bars = {
            enabled = true,
            locked = false,
            texture = "Blizzard",
            width = 300,
            height = 18,
            posx = 100,
            posy = -100,
            icon = false,
            font = "2002",
            fontSize = 11,
            fontOutline = "OUTLINE",
            alpha = 0.8,
            sort = "session",
            growUp = false,
            tooltipAnchor = "RIGHT",
            removeAfter = 0,
            paragonColorOverride = true,
            patternLeft = "[nc_name][{ |}renownLevelNoParagon{|}][{ x}paragonLevel] ([current] / [next])",
            patternRight = "[c_session]",
        },
        Broker = {
            textMode = "faction", -- "faction" (watched or last changed) or "status" (Enabled/Disabled)
            textPattern = "[c_name] - [c_standing] [c_bar]",
            euiBar = true, -- bar under the text in EllesmereUI's data bars
            showList = true,
            grouping = "headers", -- "headers" (Reputation panel, expansions on retail) or "none"
            favoritesGroup = true,
            changedFirst = true,
            hideInactive = true,
            ignored = "dim", -- ignored factions in the list: "normal", "dim" or "hide"
            hideHidden = true, -- factions that are not in the Reputation panel
            hideMaxed = false,
            rowPattern = "[icon] [c_name][coll][c_standing][col][current] / [next][col][c_barTexture]",
            collapsed = {}, -- group name -> true/false, nil = default (first group open)
            sessionShow = true,
            sessionPosition = "top",
            sessionSort = "session",
            sessionWindow = 0, -- seconds since the last change, 0 = whole session
            sessionFavorites = false,
            sessionPattern = "[icon] [nc_name][col][c_session]",
            maxHeight = 600,
        },
        Test = {
            faction = "Darkmoon Faire",
            change = 100,
        },
        Colors = Const.REP_COLORS.wowproColors,
        ColorsPreset = "wowpro",
        ColorRenownLow  = {},
        ColorRenownHigh = {},
        ColorFriendLow  = {},
        ColorFriendHigh = {},
        ColorParagon    = {},
        minimapIcon = { hide = true, minimapPos = 220, radius = 80, },
        AddonCompartment = { hide = false },
        Track = false,
        TrackPositive = false,
        TrackGuild = false,
        TooltipSort = "value",
        sink20OutputSink = "ChatFrame",
        sinkChat = false,
        sinkChatFrames = {"ChatFrame1"},
        Splash = false,
        Debug = false,
        -- read these two lists through Addon:GetFavorites() / Addon:GetIgnored(): a character can have its own
        FavoriteFactions = {},
        IgnoreHeaderFactions = true, -- also ignore pure Reputation panel headers (groups without a reputation of their own)
        IgnoredFactions = {},-- no messages, bars or splash for these (their session gains are still counted)
    },
    char = {
        -- true: this character uses its own list (db.char.<list>, created on first use) in every profile
        OwnLists = { FavoriteFactions = false, IgnoredFactions = false },
    },
}

function private.saveRepHeaders()
    local parse = true -- make it an option?
    local collapsed = {}
    if not parse then
        ExpandAllFactionHeaders()
        return collapsed
    end

    local lastName
    local i = 1
    while true do
        local factionData = GetFactionDataByIndex(i)
        if not factionData or not factionData.name or (factionData.name == lastName and factionData.name ~= GUILD) then break end
        if (factionData.factionID == nil) then factionData.factionID = factionData.name	end
        if factionData.isHeader and factionData.isCollapsed then
            ExpandFactionHeader(i)
            collapsed[factionData.factionID] = true
        end
        lastName = factionData.name
        i = i + 1
    end
    ExpandAllFactionHeaders() -- to be sure every header is expanded
    return collapsed
end

function private.restoreRepHeaders(collapsed)
    if next(collapsed) == nil then
        return
    end
	for i = GetNumFactions(), 1, -1 do
        local factionData = GetFactionDataByIndex(i)
        if factionData then -- the list can change under us (panel or another addon collapsing headers)
            if (factionData.factionID == nil) then factionData.factionID = factionData.name end

            if factionData.isHeader and collapsed[factionData.factionID] then
                CollapseFactionHeader(i)
            end
        end
	end
end

-- faction icons from optional addons, first source wins: FactionAddict (retail), Rep Rewards (Forever)
function private.addIcons(factionData)
    if type(factionData) ~= "table" then return end
    for factionID, data in pairs(factionData) do
        if type(data) == "table" and data.icon and not icons[factionID] then
            icons[factionID] = data.icon
        end
    end
end

function private.setupIcons()
    private.addIcons(FactionAddictGT and FactionAddictGT.FactionData)
    private.addIcons(RepRewards_Data and RepRewards_Data.factions)
end

function private.setupFaction(factionData)
    if factionData and factionData.name and factionData.factionID and factionData.factionID ~= 0 then
        if not factionsIDMap[factionData.factionID] then
            factionsIDMap[factionData.factionID] = factionData.name
        end
        if not factions[factionData.name] then
            factions[factionData.name] = { id = factionData.factionID, session = 0}
        end
        if not factions[factionData.name].id then
            factions[factionData.name].id = factionData.factionID
        end
        if not factions[factionData.name].session then
            factions[factionData.name].session = 0
        end
        if not factions[factionData.name].info then
            local info = {}
            info["faction"] = factionData.name
            info["factionID"] = factionData.factionID
            info["change"] = 0
            info["session"] = factions[factionData.name].session
            info["expansionID"] = factionData.expansionID
            factions[factionData.name].info = private.getRepInfo(info)
        end
    end
end

function private.setupFactions()
    if IsInGuild() then
        guildname = GetGuildInfo("player")
    end
    -- load icons from FactionAddict / Rep Rewards
    if next(icons) == nil then private.setupIcons() end
    do -- itterate major factions reputations
        for _, factionId in ipairs(GetMajorFactionIDs()) do
            private.setupFaction(GetMajorFactionData(factionId))
        end
    end
    do -- itterate Reputation panel reputations
        local collapsedHeaders = private.saveRepHeaders() -- pretty please make all factions visible
        local topHeader -- top-level panel header (on retail these are the expansions), used by the broker tooltip
        for i=1, GetNumFactions() do
            local factionData = GetFactionDataByIndex(i)
            if factionData and factionData.isHeader and not factionData.isChild then
                topHeader = factionData.name
            end
            private.setupFaction(factionData)
            local faction = factionData and factionData.name and factions[factionData.name]
            if faction then
                faction.order = i
                faction.header = topHeader
                faction.isHeader = factionData.isHeader and not factionData.isHeaderWithRep -- pure header, no reputation
                faction.inactive = IsFactionActive and not IsFactionActive(i) or false
            end
        end
        private.restoreRepHeaders(collapsedHeaders) -- restore collapsed faction headers
        lastNumFactions = GetNumFactions()
    end
    do -- delves
        local info = GetCurrencyInfo(delveFaction.currencyID)
        if info then
            local factionId = GetDelvesFactionForSeason()
            delveFaction.factionID = factionId
            delveFaction.name = info.name
            private.setupFaction(delveFaction)
            if factions[delveFaction.name] then
                factions[delveFaction.name].special = true -- not in the Reputation panel, but a real one
            end
        end
    end
    do -- "WTF why is Blizz not listing all factions in Reputation panel" temporary onetime FIX
        if factionPanelFix then
            factionPanelFix = false
            for factionID=1, 5000 do
                local factionData = GetFactionDataByID(factionID)
                if factionData and factionData.name and not factions[factionData.name] then
                    private.setupFaction(factionData)
                    if factions[factionData.name] then
                        factions[factionData.name].blizzFix = true
                    end
                end
            end
        end
    end
    Debug:Table("Factions", factions)
    Debug:Table("FactionsIDMap", factionsIDMap)
end

function private.trackFaction(info)
    if not info then return end
    local watchedFactionData = GetWatchedFactionData()
    if watchedFactionData and info.faction == watchedFactionData.name then return end
    if ((info.faction == GUILD) or (info.faction == guildname)) and not Options.TrackGuild then return end
    if info.negative and Options.TrackPositive then return end
    if factions[info.faction] and factions[info.faction].id and factions[info.faction].id ~= delveFaction.factionID then
        SetWatchedFactionByID(factions[info.faction].id)
    end
end

local SEX = UnitSex("player")
function private.getFactionLabel(standingId)
	if standingId == "paragon" then
		return "Paragon"
	end
	if (standingId == "renown") then
		return "Renown"
	end
	return GetText("FACTION_STANDING_LABEL" .. standingId, SEX)
end

function private.rgbToHsv(colRGB)
    -- missing components (empty or broken colour setting) count as 0
    local r, g, b = colRGB and colRGB.r or 0, colRGB and colRGB.g or 0, colRGB and colRGB.b or 0
    local max, min = math.max(r, g, b), math.min(r, g, b)
    local h, v = 0, max
    local d = max - min
    local s = max == 0 and 0 or d / max

    if max ~= min then
        if max == r then
            h = (g - b) / d + (g < b and 6 or 0)
        elseif max == g then
            h = (b - r) / d + 2
        elseif max == b then
            h = (r - g) / d + 4
        end
        h = h / 6
    end

    return {h = h * 360, s = s, v = v}
end

function private.hsvToRgb(colHSV)
    -- grey fallback when h is not a number (NaN from a 0/0 factor), so r/g/b are never nil
    local r, g, b = colHSV.v, colHSV.v, colHSV.v

    local i = math.floor(colHSV.h / 60) % 6
    local f = (colHSV.h / 60) - math.floor(colHSV.h / 60)
    local p = colHSV.v * (1 - colHSV.s)
    local q = colHSV.v * (1 - f * colHSV.s)
    local t = colHSV.v * (1 - (1 - f) * colHSV.s)

    if i == 0 then r, g, b = colHSV.v, t, p
    elseif i == 1 then r, g, b = q, colHSV.v, p
    elseif i == 2 then r, g, b = p, colHSV.v, t
    elseif i == 3 then r, g, b = p, q, colHSV.v
    elseif i == 4 then r, g, b = t, p, colHSV.v
    elseif i == 5 then r, g, b = colHSV.v, p, q
    end

    return {r = r, g = g, b = b }
end

function private.interpolateColors(colRGB1, colRGB2, factor)
    if factor ~= factor or factor == math.huge or factor == -math.huge then factor = 0 end -- NaN/inf (0/0, x/0)
    local colHSV1 = private.rgbToHsv(colRGB1)
    local colHSV2 = private.rgbToHsv(colRGB2)
    local h
    if math.abs(colHSV1.h - colHSV2.h) > 180 then
        if colHSV1.h > colHSV2.h then
            h = colHSV1.h + factor * ((colHSV2.h + 360) - colHSV1.h)
        else
            h = colHSV1.h - factor * ((colHSV1.h + 360) - colHSV2.h)
        end
    else
        h = colHSV1.h + factor * (colHSV2.h - colHSV1.h)
    end
    h = h % 360

    local s = colHSV1.s + factor * (colHSV2.s - colHSV1.s)
    local v = colHSV1.v + factor * (colHSV2.v - colHSV1.v)

    return private.hsvToRgb({ h = h, s = s, v = v})
end

function Addon:GetFactionColors(info, bar)
    local reputationColors = Options.Colors
    if (info.factionID and info.factionID ~= 0) then
        local factionData = GetFactionDataByID(info.factionID)
        if not factionData and info.factionID ~= delveFaction.factionID then return reputationColors[5], reputationColors[5] end
        local level = info.level and info.level > 0 and info.level or 1
        local maxLevel = info.maxLevel and info.maxLevel > level and info.maxLevel or level
        if (IsMajorFaction(info.factionID)) then
            local colorLow = Options.ColorRenownLow
            local colorHigh = Options.ColorRenownHigh
            local colorParagon = Options.ColorParagon
            local paragonOverride = bar and Options.Bars.paragonColorOverride or Options.Reputation.paragonColorOverride
            if paragonOverride and IsFactionParagon(info.factionID) and IsFactionParagonForCurrentPlayer(info.factionID) then
                return colorParagon, colorParagon
            end
            if level and maxLevel and maxLevel > 1 then
                local color = private.interpolateColors(colorLow, colorHigh, (level-1)/(maxLevel-1))
                local colorNext = color
                if level < maxLevel then
                    colorNext = private.interpolateColors(colorLow, colorHigh, (level)/(maxLevel-1))
                end
                return color, colorNext
            end
            return colorLow, colorLow
		end

		if (IsFactionParagon(info.factionID) and IsFactionParagonForCurrentPlayer(info.factionID)) then
            local colorParagon = Options.ColorParagon
			return colorParagon, colorParagon
		end

		local friendInfo = GetFriendshipReputation(info.factionID)
		if (friendInfo.friendshipFactionID and friendInfo.friendshipFactionID ~= 0) then
            local colorLow = Options.ColorFriendLow
            local colorHigh = Options.ColorFriendHigh
            if level and maxLevel and maxLevel > 1 then
                local color = private.interpolateColors(colorLow, colorHigh, (level-1)/(maxLevel-1))
                local colorNext = color
                if level < maxLevel then
                    colorNext = private.interpolateColors(colorLow, colorHigh, (level)/(maxLevel-1))
                end
                return color, colorNext
            end
            return colorLow, colorLow
		end

        if not factionData or (factionData.reaction == nil) then
            return {r = 1, b = 0, g = 0}, {r = 1, b = 0, g = 0}
		end

        local color = reputationColors[factionData.reaction] or reputationColors[5]
        local colorNext = factionData.reaction == 8 and color or reputationColors[factionData.reaction + 1] or reputationColors[5]
        return color, colorNext
	end
    return nil
end

function private.getRepInfo(info)
    local showParagonCount = Options.Reputation.showParagonCount
    local processed = false
    if (info.factionID and info.factionID ~= 0) then
        if info.factionID == delveFaction.factionID then
            local data = GetMajorFactionRenownInfo(info.factionID)
            if not data then return info end
            local levels = GetRenownLevels(info.factionID)
            info["maxLevel"] = 0
            if levels then
                for _, levelInfo in ipairs(levels) do
                    if levelInfo.level > info["maxLevel"] then
                        info["maxLevel"] = levelInfo.level
                    end
                end
            end
            info["bottom"] = (data.renownLevel - 1) * data.renownLevelThreshold
            info["top"] = data.renownLevel * data.renownLevelThreshold
            info["current"] = data.renownReputationEarned or 0
            info["maximum"] = data.renownLevelThreshold
            info["standingText"] = ("Stage " .. data.renownLevel)
            info["renown"] = data.renownLevel
            info["level"] = data.renownLevel
            info["standingTextNext"] = "Stage " .. (data.renownLevel + 1)
            info["standingId"] = 10
            info["standingIdNext"] = 10
            info["name"] = delveFaction.name
            info["paragon"] = ""
            info["reward"] = ""
            processed = true
        end
        local factionData = GetFactionDataByID(info.factionID)
        if not processed then
            if not factionData then return info end
            info["standingId"] = factionData.reaction
            info["name"] = factionData.name
            info["bottom"] = factionData.currentReactionThreshold
            info["top"] = factionData.nextReactionThreshold
            info["paragon"] = ""
            info["renown"] = ""
            info["standingTextNext"] = ""
            info["reward"] = ""
        end
        if icons and icons[info.factionID] then
            info["icon"] = icons[info.factionID]
        end

        if not processed and (IsMajorFaction(info.factionID)) then
            info["isRenown"] = true
			local data = GetMajorFactionData(info.factionID)
			local isCapped = HasMaximumRenown(info.factionID)
            local isParagon = IsFactionParagon(info.factionID) and IsFactionParagonForCurrentPlayer(info.factionID)
            local levels = GetRenownLevels(info.factionID)
            info["maxLevel"] = 0
            if levels then
                for _, levelInfo in ipairs(levels) do
                    if levelInfo.level > info["maxLevel"] then
                        info["maxLevel"] = levelInfo.level
                    end
                end
            end
            if data then
                info["bottom"] = (data.renownLevel - 1) * data.renownLevelThreshold
                info["top"] = data.renownLevel * data.renownLevelThreshold
                info["current"] = isCapped and data.renownLevelThreshold or data.renownReputationEarned or 0
                info["maximum"] = data.renownLevelThreshold
                info["standingText"] = RENOWN_LEVEL_LABEL:format(data.renownLevel)
                info["renown"] = data.renownLevel
                info["level"] = data.renownLevel
                info["standingTextNext"] =  RENOWN_LEVEL_LABEL:format(data.renownLevel+1)
                info["standingId"] = 10
                info["standingIdNext"] = 10
                if not info["icon"] and data.expansionID then
                    local mf_string = MAJOR_FACTION_REPUTATION_REWARD_ICON_FORMAT[data.expansionID] or MAJOR_FACTION_REPUTATION_REWARD_ICON_FORMAT[10]
                    info["icon"] = mf_string:format(data.textureKit)
                    -- fix for Dream Wardens icon (and possibly more in the future)
                    info["icon"] = Const.MAJOR_FACTON_ICONS_OVERRIDE[info.factionID] and mf_string:format(Const.MAJOR_FACTON_ICONS_OVERRIDE[info.factionID]) or info["icon"]
                end
                if isCapped and isParagon then
                    local currentValue, threshold, _, hasRewardPending = GetFactionParagonInfo(info.factionID)
                    local paragonLevel = (currentValue - (currentValue % threshold))/threshold
                    if showParagonCount and paragonLevel > 0 then
                        info["paragon"] =  info["paragon"] .. paragonLevel
                    end
                    info["standingTextNext"] = private.getFactionLabel("paragon") .. " " .. (paragonLevel + 1)
                    info["standingId"] = 9
                    info["standingIdNext"] = 9
                    if hasRewardPending then
                        local reward = "|A:ParagonReputation_Bag:0:0|a"
                        info["reward"] = reward
                        info["paragon"] = info["paragon"] .. reward
                        if not showParagonCount then
                            info["standingText"] = info["standingText"] .. " " .. reward
                        end
                    end
                    info["current"] = mod(currentValue, threshold)
                    info["maximum"] = threshold
                    info["bottom"] = info["bottom"] + paragonLevel * threshold
                    info["top"] = info["bottom"] + threshold
                end
            else
                info["current"] = 0
                info["maximum"] = 0
                info["standingText"] = RENOWN_LEVEL_LABEL
            end
            processed = true
		end

		if not processed and (factionData.reaction == nil) then
            info["current"] = 0
            info["maximum"] = 0
            info["color"] = {r = 1, b = 0, g = 0}
            info["standingText"] = "??? - " .. (info.factionID .. "?")
            info["bottom"] = 0
            info["top"] = 0
            processed = true
        end

		if not processed and (IsFactionParagon(info.factionID) and IsFactionParagonForCurrentPlayer(info.factionID)) then
			local currentValue, threshold, _, hasRewardPending = GetFactionParagonInfo(info.factionID);
            if currentValue then
                local paragonLevel = (currentValue - (currentValue % threshold))/threshold
                info["standingText"] = private.getFactionLabel("paragon")
                if showParagonCount and paragonLevel > 0 then
                    info["paragon"] =  info["paragon"] .. paragonLevel
                end
                info["standingTextNext"] = private.getFactionLabel("paragon") .. " " .. (paragonLevel + 1)
                info["standingId"] = 9
                info["standingIdNext"] = 9
                if hasRewardPending then
                    local reward = "|A:ParagonReputation_Bag:0:0|a"
                    info["reward"] = reward
                    info["paragon"] =  info["paragon"] .. reward
                    if not showParagonCount then
                        info["standingText"] = info["standingText"] .. " " .. reward
                    end
                end
                info["current"] = mod(currentValue, threshold)
                info["maximum"] = threshold
                info["bottom"] = info["top"] + paragonLevel * threshold
                info["top"] = info["bottom"] + threshold
                processed = true
            end
		end

		local friendInfo = GetFriendshipReputation(info.factionID)
        local rankInfo = GetFriendshipReputationRanks(info.factionID)
		if not processed and (friendInfo.friendshipFactionID and friendInfo.friendshipFactionID ~= 0) then
            info["current"] = 1
			info["maximum"] = 1
            info["bottom"] = friendInfo.reactionThreshold
            info["top"] = friendInfo.reactionThreshold
			info["standingText"] = friendInfo.reaction
            info["level"] = rankInfo.currentLevel
            info["maxLevel"] = rankInfo.maxLevel
            if (friendInfo.nextThreshold) then
                info["current"] = friendInfo.standing - friendInfo.reactionThreshold
				info["maximum"] = friendInfo.nextThreshold - friendInfo.reactionThreshold
                info["top"] = friendInfo.nextThreshold
			end
            processed = true
		end

        if not processed and factionData then
            info["current"] = factionData.currentStanding - info.bottom
            info["maximum"] = info.top - info.bottom
            info["standingText"] = private.getFactionLabel(factionData.reaction)
            info["standingTextNext"] = (info.negative and factionData.reaction > 1 and _G["FACTION_STANDING_LABEL".. factionData.reaction - 1]) or (not info.negative and factionData.reaction < 8 and _G["FACTION_STANDING_LABEL".. factionData.reaction + 1]) or ""
            info["standingIdNext"] = (info.negative and factionData.reaction > 1 and (factionData.reaction - 1)) or (not info.negative and factionData.reaction < 8 and (factionData.reaction + 1))
        end

        Addon:SetInfoColors(info)
	end
    return info
end

-- Fresh reputation info for display (broker), without touching the stored info: splash mode finds changes
-- by comparing against the stored values, so they must only change when a change is processed
-- factionID is used when the faction isn't scanned yet (e.g. the watched faction right after discovering it)
function Addon:GetFreshInfo(name, factionID)
    local faction = factions[name] or {}
    factionID = faction.id or factionID
    if not factionID then return nil end
    local stored = faction.info or {}
    local info = {
        faction = name,
        factionID = factionID,
        change = stored.change or 0,
        negative = stored.negative,
        session = faction.session or 0,
        lastUpdated = faction.lastChange,
        expansionID = stored.expansionID,
    }
    info = private.getRepInfo(info)
    if not info.name or not info.standingColor then return nil end
    return info
end

function Addon:GetDelveFactionID()
    return delveFaction.factionID
end

-- (Re)compute the standing colours stored in info, e.g. after colour settings changed
function Addon:SetInfoColors(info)
    info["color"], info["colorNext"] = Addon:GetFactionColors(info)
    if info.color then
        info["standingColor"] = ("|cff%.2x%.2x%.2x"):format(info.color.r*255, info.color.g*255, info.color.b*255)
    else
        info["standingColor"] = ""
    end
    if info.colorNext then
        info["standingColorNext"] = ("|cff%.2x%.2x%.2x"):format(info.colorNext.r*255, info.colorNext.g*255, info.colorNext.b*255)
    else
        info["standingColorNext"] = ""
    end
end

function private.getFactionSession(info)
    return factions[info.faction] and (factions[info.faction].session + (info.change * ((info.negative and -1 or 1)))) or 0
end

function private.getFactionInfo(info)
    if factions[info.faction] then
        local factionID = factions[info.faction].id
        info["factionID"] = factionID
        local session = private.getFactionSession(info)
        factions[info.faction].session = session
        factions[info.faction].lastChange = time() -- unlike info.lastUpdated, the bars never reset this
        info["lastUpdated"] = time()
        info["session"] = session
        info.test, info.testOf = nil, nil -- a real change replaces a running test
        Debug:Table("Info_BeforeUpdate_"..info.faction, info)
        if Options.Enabled then
            factions[info.faction].info = private.getRepInfo(info)
        end
    end
    return info
end

function Addon:ConstructMessage(info, pattern)
    if info == nil or info.name == nil then
        if info and info.faction and info.change then
            Debug:Info("Faction not found", tostring(info.faction) .. " [change: " .. (info.negative and "-" or "+") .. tostring(info.change) .. "]")
        end
        Debug:Table("NotFound", info)
        return ""
    end

    local definitions = Tags.Definition

    local message = pattern:gsub("%[([^%[].-)%]", function(text)
        info.prefix = text:match("^%b{}") or ""
        if info.prefix ~= "" then info.prefix = info.prefix:sub(2, -2) end
        info.suffix = text:match("%b{}$") or ""
        if info.suffix ~= "" then info.suffix = info.suffix:sub(2, -2) end
        local key = text:gsub("%{(.-)%}", "")
        if not definitions[key] or not definitions[key].value then
            return "[" .. text .. "]"
        end
        return definitions[key].value(info)
    end)
    return message
end

-- The active list (faction name -> true): the character's own one when it opted in, else the profile's
function private.getFactionList(list)
    local char = Addon.db.char
    return char.OwnLists[list] and char[list] or Addon.db.profile[list]
end

function Addon:GetFavorites()
    return private.getFactionList("FavoriteFactions")
end

function Addon:GetIgnored()
    return private.getFactionList("IgnoredFactions")
end

function Addon:HasOwnList(list)
    return Addon.db.char.OwnLists[list]
end

-- list: "FavoriteFactions" or "IgnoredFactions". The first time, the character's list starts as a copy of the
-- profile's; turning it off keeps it for the next time.
function Addon:SetOwnList(list, enabled)
    local char = Addon.db.char
    if enabled and not char[list] then
        local own = {}
        for name, value in pairs(Addon.db.profile[list]) do
            if value then own[name] = true end
        end
        char[list] = own
    end
    char.OwnLists[list] = enabled
end

-- a pure Reputation panel header (Alliance, ...) while "Ignore header factions" is on
function Addon.IsIgnoredHeader(name)
    local faction = factions[name]
    return Options.IgnoreHeaderFactions and faction and faction.isHeader or false
end

-- ignored on the Ignored tab, or an ignored header
function Addon.IsIgnored(name)
    return Addon:GetIgnored()[name] or Addon.IsIgnoredHeader(name)
end

function private.printReputation(info)
    if not Options.Enabled then return end
    if Addon.IsIgnored(info.faction) and not info.test then return end
    -- below the threshold: no message, but tracking, bars and session gains go on (info.change is already absolute)
    local threshold = Options.Reputation.threshold or 0
    local message = (info.test or (info.change or 0) >= threshold) and Addon:ConstructMessage(info, Options.Reputation.pattern)
    if message and message ~= "" then
        Addon:Pour(message, 1, 1, 1)
        if Options.sinkChat and (Options.sink20OutputSink ~= "ChatFrame") then
            if  Options.Reputation.patternChatFrameOverride then
                message = Addon:ConstructMessage(info, Options.Reputation.patternChatFrame)
            end
            for _, v in pairs(Options.sinkChatFrames) do
                _G[v]:AddMessage(message)
            end
        end
    end

    if Options.Track and not Options.Splash and not info.test then
        private.trackFaction(info)
    end

    if Options.Debug then
        info.prefix = ""
        info.suffix = ""
        Debug:Table("Info_"..tostring(info.faction), info)
        local debug = {}
        local tkeys = {}
        for k in pairs(Tags.Definition) do table.insert(tkeys, k) end
        table.sort(tkeys)
        for _, k in ipairs(tkeys) do
            debug[k] = Tags.Definition[k].value(info)
        end
        Debug:Table("Tags_"..tostring(info.faction), debug)
    end
end

function Addon:SetBarsOptions()
    if not Bars then
        Bars = Addon.Bars
    end
    if Options.Bars.enabled then
        if not Bars:IsEnabled() then Bars:Enable() end
    else
        if Bars:IsEnabled() then Bars:Disable() end
    end

    if Options.Enabled and Options.Bars.enabled then
        if not Bars:IsEnabled() then Bars:Enable() end
    end

    if not Options.Enabled then
        if Bars:IsEnabled() then Bars:Disable() end
    end

    Bars:SetOptions()
end

function Addon:UpdateBars()
    if not Bars then
        Bars = Addon.Bars
    end

    Bars:Update()
    Addon:UpdateDataBrokerText()
end

function private.processAllFactions(factionInfo)
    -- OK, need to run even if Options.Enabled is false to avoid wrong session gains
    local startTime = Options.Debug and debugprofilestop() -- ms timestamp; doesn't reset the shared profiler like debugprofilestart
    local checked = 0
    local trackFaction
    for _, v in pairs(factions) do
        if v.id ~= delveFaction.factionID then
            checked = checked + 1
            local currentOld = (v.info.current or 0) + (v.info.bottom or 0)
            local info = private.getRepInfo(v.info)
            local change = (info.current or 0) + (info.bottom or 0) - currentOld
            if factionInfo.new and (change == 0) and (v.info.faction == factionInfo.faction) and (factionInfo.change ~= 0) then
                change = factionInfo.change * ((factionInfo.negative and -1) or 1)
            end
            if change ~= 0 then
                Debug:Info("ProcessAllFactions", tostring(v.id) .. " name: " .. tostring(v.info.faction) .. " change: " .. change)
                info.change = math.abs(change)
                info.negative = change < 0
                local session = private.getFactionSession(info)
                factions[info.faction].session = session
                factions[info.faction].lastChange = time()
                info.session = session
                info.lastUpdated = time()
                info.test, info.testOf = nil, nil -- a real change replaces a running test
                private.printReputation(info)
                -- ignored: counted in the session, but not tracked
                if not Addon.IsIgnored(info.faction) and (not trackFaction or trackFaction.change < info.change) then
                    trackFaction = info
                end
            end
        end
    end
    if trackFaction then private.trackFaction(trackFaction) end
    Debug:Table("Factions", factions)
    if startTime then
        Debug:Info("ProcessAllFactions", ("%d factions checked in %.1f ms"):format(checked, debugprofilestop() - startTime))
    end
end

function private.processFaction(faction, change)
    if faction == GUILD and IsInGuild() then
        faction = guildname or GetGuildInfo("player")
    end
    if not faction then return end
    local info = {}
    Debug:Info("Event", ((faction == nil and "N/A") or faction) .. ": " .. ((change == nil and "N/A") or change))
    info["faction"] = faction

    if type(change) == "number" then
        info["change"] = math.abs(change)
        if tonumber(change) < 0 then
            info["negative"] = true
        end
    else
        info["change"] = 0
    end

    info["new"] = (factions[info.faction] == nil)
    if not Options.Splash then
        if info.new then
            C_Timer.After(0.3, function()
                private.setupFactions()
                info = private.getFactionInfo(info)
                private.printReputation(info)
                Addon:UpdateBars()
                if factions[info.faction] then
                    Debug:Info("New Faction", tostring(info.faction) .. ((factions[info.faction].id and " found") or " not found"))
                else
                    Debug:Info("New Faction", tostring(info.faction) .. " not initialized")
                end
            end)
        elseif (info.faction == delveFaction.name) and factions[delveFaction.name].info then
            C_Timer.After(0.5, function()
                Debug:Info("ProcessFaction", "Processing Delve's Journey changes")
                private.precessDelveFaction()
            end)
        else
            C_Timer.After(0.5, function()
                if info["change"] == 0 then
                    local currentInfo = factions[info.faction] and factions[info.faction].info
                    if currentInfo == nil then
                        Debug:Info("Faction Info Missing", "No reputation info found for " .. tostring(info.faction))
                        return
                    end
                    local currentOld = (currentInfo.current or 0) + (currentInfo.bottom or 0)
                    info = private.getRepInfo(currentInfo)
                    change = (info.current or 0) + (info.bottom or 0) - currentOld
                    info["change"] = math.abs(change)
                    -- info is the stored faction table, so set the flag both ways (a stale true showed later gains as losses)
                    info["negative"] = change < 0
                end
                info = private.getFactionInfo(info)
                -- no change (duplicate event, capped friendship, collected paragon reward): keep the data, skip the "+0" message
                if info.change and info.change ~= 0 then
                    private.printReputation(info)
                end
                Addon:UpdateBars()
            end)
        end
    else
        C_Timer.After(0.3, function()
            -- the full scan expands and re-collapses the reputation headers, so run it only for a new faction
            -- or when the Reputation panel gained rows (a faction discovered through a splash)
            if info.new or GetNumFactions() ~= lastNumFactions then private.setupFactions() end
            private.processAllFactions(info)
            Addon:UpdateBars()
        end)
    end
end

function private.precessDelveFaction()
    Debug:Info("PrecessDelveFaction", "Processing Delve's Journey changes")
    Debug:Table("DelveFaction", delveFaction or {})
    Debug:Table("Faction_BeforeDelveUpdate", factions[delveFaction.name] or {})
    if not factions[delveFaction.name] then return end
    local delveInfo = factions[delveFaction.name].info
    local info = {faction = delveFaction.name}
    Debug:Table("DelveInfo_BeforeUpdate", delveInfo or {})
    if delveInfo then
        local current = delveInfo.current
        local maximum = delveInfo.maximum
        local level = delveInfo.level
        Debug:Info("DelveInfo", current, maximum, level)
        local data = GetMajorFactionRenownInfo(delveFaction.factionID)
        Debug:Table("DelveData", data or {})
        if data then
            info.change = data.renownReputationEarned - current + maximum * (data.renownLevel - level)
            Debug:Table("DelveInfo_AfterUpdate", info or {})
            if info.change and info.change > 0 then
                info = private.getFactionInfo(info)
                private.printReputation(info)
                Addon:UpdateBars()
            end
        end
    end
end

function private.CombatTextUpdated(_, messagetype)
	if messagetype == 'FACTION' then
		local faction, change = GetCurrentCombatTextEventInfo()
        private.processFaction(faction, change)
	end
end

function private.StandingUpdated(_, factionID, updatedStanding)
    Debug:Info("StandingUpdated", factionID, updatedStanding)
    if not factionID then return end
    local faction = factionsIDMap[factionID]
    if not faction then
        local factionData = GetFactionDataByID(factionID)
        if factionData then
            faction = factionData.name
        end
    end
    if faction then
        private.processFaction(faction, 0)
	end
end

-- process Delve's Journey currency looted
function private.LootToast(_, typeIdentifier, itemLink, quantity)
    if typeIdentifier == "currency" then
        local currencyInfo = GetCurrencyInfoFromLink(itemLink)
        Debug:Info("Currency", itemLink, quantity)
        Debug:Table("Currency", currencyInfo)
        if currencyInfo and ((currencyInfo.currencyID == delveFaction.currencyID) or (currencyInfo.currencyID == delveFaction.currencyAltID)) then
            C_Timer.After(0.5, function()
                Debug:Info("LoadToast", "Processing Delve's Journey changes")
                private.precessDelveFaction()
            end)
        end
    end
end

-- more Delver's Journey processing
function private.UpdateFaction()
    Addon:UpdateDataBrokerText() -- the watched faction may have changed
    local uiMapID = GetBestMapForUnit("player")
    if not IsDelveInProgress() and not IsDelveComplete() and not delveFaction.maps[uiMapID] then return end
    C_Timer.After(0.5, function()
        Debug:Info("UpdateFactions", "Processing Delve's Journey changes")
        private.precessDelveFaction()
    end)
end

function private.HideReward()
    local updateBars = false
    for _, v in pairs(factions) do
        if v.info and v.info.reward and v.info.reward ~= "" then
            local paragonLevel = 0
            if v.info.paragon then
                paragonLevel = v.info.paragon:match("^%d+")
            end
            local _, _, _, hasRewardPending = GetFactionParagonInfo(v.info.factionID)
            if not hasRewardPending then
                v.info.reward = ""
                v.info.paragon = ((not paragonLevel) and "") or paragonLevel
                v.info.lastUpdated = time()
                updateBars = true
            end
        end
    end
    if updateBars then Addon:UpdateBars() end
end

function private.UpdateReward()
    if Options.Enabled and Options.Bars.enabled then
        C_Timer.After(0.3, function() private.HideReward() end)
     end
end

function private.Initialize(_event, isInitialLogin, isReloadingUi)
    if isInitialLogin or isReloadingUi then
        local delay = isInitialLogin and 3 or 1
        C_Timer.After(
            delay,
            function()
                private.setupFactions()
                Addon:UpdateBars()
                Addon:InitializeDataBroker()
            end)
    end
end

-- Print a sample message for the test faction and show it on the bars. The test info temporarily
-- replaces the faction's info (keeping the real one in testOf); Bars:RemoveExpired puts the real
-- one back when the test bar expires. The session counter and the watched faction are not touched.
function Addon:Test()
    if not Options.Enabled then return end
    local faction, change = Options.Test.faction, tonumber(Options.Test.change) or 0
    local stored = faction and factions[faction]
    if not stored or not stored.id then
        Addon:Print("Test faction " .. tostring(faction) .. " is not known on this character.")
        return
    end
    local info = {
        faction = faction,
        factionID = stored.id,
        change = math.abs(change),
        negative = change < 0,
        session = (stored.session or 0) + change,
        lastUpdated = time(),
        test = true,
    }
    info = private.getRepInfo(info)
    private.printReputation(info)
    -- only when a test bar can show; Bars:RemoveExpired restores the real info from that bar
    if info.name and change ~= 0 and Options.Bars.enabled then
        local real = stored.info
        info.testOf = real and (real.test and real.testOf or real) -- repeated tests keep the real info
        stored.info = info
        Addon:UpdateBars()
    end
end

function private.chatCmdShowConfig(input)
    local cmd = Addon:GetArgs(input)
    if not cmd or cmd == "" or cmd == "help" or cmd == "?" then
        local argStr  = "   |cff00ff00/pr %s|r - %s"
        local arg2Str = "   |cff00ff00/pr %s|r or |cff00ff00%s|r - %s"
        Addon:Print("Available Chat Command Arguments")
        print(format(argStr, "config", "Opens the options in a movable window."))
        print(format(argStr, "settings", "Opens the options in the game's settings."))
        print(format(argStr, "toggle", "Toggles showing reputation message in chat."))
        print(format(argStr, "enable", "Enables showing reputation message in chat."))
        print(format(argStr, "disable", "Disables showing reputation message in chat."))
        print(format(arg2Str, "help", "?", "Print this again."))
        print(format(argStr, "ver", "Print Addon Version"))
    elseif cmd == "config" then
        Addon:OpenOptions()
    elseif cmd == "settings" then
        Addon:OpenGameOptions()
    elseif cmd == "ver" then
        Addon:Print(("You are running version |cff1784d1%s|r."):format(Const.METADATA.VERSION))
    elseif cmd == "toggle" then
        Options.Enabled = not Options.Enabled
        Addon:OnToggle()
    elseif cmd == "enable" then
        Options.Enabled = true
        Addon:OnToggle()
    elseif cmd == "disable" then
        Options.Enabled = false
        Addon:OnToggle()
    end
end

-- Default colour for a renown/friendship/paragon setting: a copy of the standing colour at index,
-- never the same table (colour pickers edit r/g/b in place, so a shared table changed several colours at once)
function Addon:CopyStandingColor(index)
    local color = Options.Colors[index] or Const.REP_COLORS.wowproColors[index]
    return { r = color.r, g = color.g, b = color.b }
end

function private.setInterpolateColors()
    local colorIndexLow     = Const.REP_COLOR_INDEX_LOW
    local colorIndexHigh    = Const.REP_COLOR_INDEX_HIGH
    local colorIndexParagon = Const.REP_COLOR_INDEX_PARAGON
    local function isSet(color) return color and color.r and color.g and color.b end
    if not isSet(Options.ColorRenownLow)  then Options.ColorRenownLow  = Addon:CopyStandingColor(colorIndexLow)     end
    if not isSet(Options.ColorRenownHigh) then Options.ColorRenownHigh = Addon:CopyStandingColor(colorIndexHigh)    end
    if not isSet(Options.ColorFriendLow)  then Options.ColorFriendLow  = Addon:CopyStandingColor(colorIndexLow)     end
    if not isSet(Options.ColorFriendHigh) then Options.ColorFriendHigh = Addon:CopyStandingColor(colorIndexHigh)    end
    if not isSet(Options.ColorParagon)    then Options.ColorParagon    = Addon:CopyStandingColor(colorIndexParagon) end
end

-- The options in AceConfig's own window, which can be moved and resized away from the game's settings;
-- closes it when it is already open.
function Addon:OpenOptions()
    local ConfigDialog = LibStub("AceConfigDialog-3.0")
    local name = Const.METADATA.NAME
    if ConfigDialog.OpenFrames[name] then
        ConfigDialog:Close(name)
    else
        ConfigDialog:Open(name)
    end
end

-- The options in the game's settings (Options -> AddOns)
function Addon:OpenGameOptions()
    if Addon.Config and Addon.Config.categoryID then
        Settings.OpenToCategory(Addon.Config.categoryID)
    end
end

function Addon:OnToggle()
    Addon:UpdateDataBrokerText()
    Addon:SetBarsOptions()
    if Options.Enabled then
        Addon:Print(Const.MESSAGE_COLORS.POSITIVE .. "Enabled|r")
    else
        Addon:Print(Const.MESSAGE_COLORS.NEGATIVE .. "Disabled|r")
    end
end

function Addon:OnInitialize()
    Addon.db = LibStub("AceDB-3.0"):New(ADDON_NAME .. "DB", AddonDB_Defaults, true)
    Options = Addon.db.profile
    private.setInterpolateColors()

    self.db.RegisterCallback(self, "OnProfileChanged", "RefreshConfig")
    self.db.RegisterCallback(self, "OnProfileCopied", "RefreshConfig")
    self.db.RegisterCallback(self, "OnProfileReset", "RefreshConfig")

    Addon:RegisterChatCommand("pr", private.chatCmdShowConfig)
end

local activeScanPending = false
function private.OnActiveChanged()
    -- the panel reorders its rows after the toggle, so a row index can't be trusted: rescan (debounced)
    if activeScanPending then return end
    activeScanPending = true
    C_Timer.After(0.5, function()
        activeScanPending = false
        private.setupFactions()
    end)
end

function Addon:RefreshConfig()
    Options = self.db.profile
    private.setInterpolateColors()
    Addon:SetSinkStorage(Options) -- the message output
    Addon:UpdateMinimapButton()
    Addon:SetBarsOptions()
    Addon:UpdateBars()
end

function Addon:OnEnable()
    Addon:RegisterEvent("PLAYER_ENTERING_WORLD", private.Initialize)
    --Addon:RegisterEvent("COMBAT_TEXT_UPDATE", private.CombatTextUpdated)
    Addon:RegisterEvent("FACTION_STANDING_CHANGED", private.StandingUpdated)
    Addon:RegisterEvent("SHOW_LOOT_TOAST", private.LootToast)
    Addon:RegisterEvent("QUEST_TURNED_IN", private.UpdateReward)
    Addon:RegisterEvent("UPDATE_FACTION", private.UpdateFaction)
    -- the Inactive checkbox in the Reputation panel: rescan, so the broker list follows without a /reload
    for _, name in ipairs({ "SetFactionActive", "SetFactionInactive" }) do
        if C_Reputation[name] then hooksecurefunc(C_Reputation, name, private.OnActiveChanged) end
    end
end

function Addon:OnDisable()
    Addon:UnregisterAllEvents()
end
