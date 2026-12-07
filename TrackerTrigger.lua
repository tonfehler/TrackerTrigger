-- TrackerTrigger: automatically enables the Minerals or Herbs minimap tracking after login.
local ADDON_NAME      = "TrackerTrigger"
local MINING_KEYWORDS = { "mineral", "mining" }      -- "Minerals" (EN) / "Mineralien" (DE)
local HERB_KEYWORDS   = { "herb", "kr\195\164uter" } -- "Herbs" (EN) / "Kräuter" (DE)
local PREFERRED       = "mining"                     -- Used when both are available: "mining" or "herbs"
local MAX_ATTEMPTS    = 5                            -- How often to retry if the tracking list is not ready
local RETRY_DELAY     = 2                            -- Seconds between retries
local START_DELAY     = 3                            -- Seconds to wait after login before the first attempt

-- Print a message to the chat frame with the addon prefix
local function Msg(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99[" .. ADDON_NAME .. "]|r " .. text)
end

-- Returns true if the name contains any of the keywords (case-insensitive, plain match)
local function MatchesAny(name, keywords)
    if not name then return false end
    name = string.lower(name)
    for _, kw in ipairs(keywords) do
        if string.find(name, kw, 1, true) then
            return true
        end
    end
    return false
end

-- Number of tracking types, using the new C_Minimap API if available, otherwise the legacy global
local function GetNumTracking()
    if C_Minimap and C_Minimap.GetNumTrackingTypes then
        return C_Minimap.GetNumTrackingTypes()
    end
    return GetNumTrackingTypes and GetNumTrackingTypes() or 0
end

-- Returns name, texture and active state of a tracking entry
local function GetTrackingEntry(i)
    if C_Minimap and C_Minimap.GetTrackingInfo then
        local info = C_Minimap.GetTrackingInfo(i)
        if info then
            return info.name, info.texture, info.active
        end
        return nil
    end
    return GetTrackingInfo(i)
end

-- Activates a tracking entry by index
local function SetTrackingIndex(i)
    if C_Minimap and C_Minimap.SetTracking then
        C_Minimap.SetTracking(i, true)
    else
        SetTracking(i)
    end
end

-- Finds the first tracking entry whose name matches the keywords
-- Returns index, name, active; or nil if not found
local function FindTracking(keywords)
    for i = 1, GetNumTracking() do
        local name, _, active = GetTrackingEntry(i)
        if MatchesAny(name, keywords) then
            return i, name, active
        end
    end
    return nil
end

-- Activates the right tracking entry.
-- Returns true if at least one of the two was found.
local function ApplyTracking(preferred)
    local miningI, miningName = FindTracking(MINING_KEYWORDS)
    local herbI,   herbName   = FindTracking(HERB_KEYWORDS)

    if not miningI and not herbI then
        return false
    end

    local i, name
    if miningI and herbI then
        -- Both available: only one can be active at a time, so pick the preferred one
        if preferred == "herbs" then
            i, name = herbI, herbName
        else
            i, name = miningI, miningName
        end
        Msg("Mineralien und Kräuter verfügbar, aber nur eine Suche kann gleichzeitig aktiv sein. Aktiv: " .. name .. " (wechseln mit /herbs oder /mining).")
    else
        i    = miningI or herbI
        name = miningName or herbName
    end

    local _, _, active = GetTrackingEntry(i)
    if not active then
        SetTrackingIndex(i)
    end
    if not (miningI and herbI) then
        Msg("Tracking aktiv: " .. name)
    end
    return true
end

-- Retries ApplyTracking until it succeeds or MAX_ATTEMPTS is reached
local function TryApply(preferred, attempt)
    attempt = attempt or 1
    if ApplyTracking(preferred) then
        return
    elseif attempt < MAX_ATTEMPTS then
        C_Timer.After(RETRY_DELAY, function() TryApply(preferred, attempt + 1) end)
    else
        Msg("Weder Mineralien- noch Kräutersuche gefunden. Hast du den passenden Beruf und Zauber?")
    end
end

-- Run automatically after login and UI reload, not on every zone change
local wasDead = false   -- Set on death, cleared once tracking was re-applied after death

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_DEAD")      -- Player died
frame:RegisterEvent("PLAYER_ALIVE")     -- Spirit released or resurrected (also fires on login)
frame:RegisterEvent("PLAYER_UNGHOST")   -- No longer a ghost (also fires after releasing)
frame:SetScript("OnEvent", function(self, event, isInitialLogin, isReloadingUi)
    if event == "PLAYER_ENTERING_WORLD" then
        if isInitialLogin or isReloadingUi then
            C_Timer.After(START_DELAY, function() TryApply(PREFERRED, 1) end)
        end
    elseif event == "PLAYER_DEAD" then
        wasDead = true
    elseif wasDead then
        -- Alive again after death: re-enable tracking once, which may have been reset.
        -- wasDead is cleared right away so the second event (ALIVE/UNGHOST) is ignored.
        wasDead = false
        C_Timer.After(RETRY_DELAY, function() TryApply(PREFERRED, 1) end)
    end
end)

-- Manual commands: /mining and /herbs
SLASH_TRACKERTRIGGER1 = "/mining"
SLASH_TRACKERTRIGGER2 = "/herbs"
SlashCmdList["TRACKERTRIGGER"] = function(msg, editBox)
    -- The typed command is read from the chat edit box
    local cmd = (editBox and editBox:GetText() or ""):lower()
    if cmd:find("herbs") then
        TryApply("herbs", 1)
    else
        TryApply("mining", 1)
    end
end
