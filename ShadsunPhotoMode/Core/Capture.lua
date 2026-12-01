-- =============================================================================
-- Shadsun Photo Mode — Core/Capture.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Touche « Prendre la photo » : masque tout (si besoin), retire la grille,
--      appelle la capture du jeu (Screenshot, sans Impr. écran ni Windows),
--      puis remet tout comme avant. Format et qualité de capture. Carnet des
--      photos (date, zone, coordonnées, personnage) pour toute capture réussie.
-- EN : "Take photo" key, capture format/quality, photo journal.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local C = {}
ns.Capture = C

C.FORMATS = { "png", "jpeg", "tga" }
C.FORMAT_LABELS = { png = "PNG", jpeg = "JPG", tga = "TGA" }
C.EXT = { png = "png", jpeg = "jpg", tga = "tga" }
C.QUALITIES = { 3, 6, 8, 10 }
C.MAX_JOURNAL = 200
C.busy = false

function C.Format()
    local f = (ns.Photo.GetCV("screenshotFormat") or "jpeg"):lower()
    if f == "jpg" then f = "jpeg" end
    return f
end

function C.Quality() return tonumber(ns.Photo.GetCV("screenshotQuality")) or 10 end

function C.SetFormat(f) pcall(SetCVar, "screenshotFormat", f) end
function C.SetQuality(q) pcall(SetCVar, "screenshotQuality", tostring(q)) end

local function finish(ok)
    if not C.busy then return end
    C.busy = false
    ns.Effects.AfterShot()
    if C.enteredForShot then
        C.enteredForShot = false
        ns.Photo.Leave("shot")
    end
    if ok then ns.Photo.Sound("shot") end
    ns.Fire("STATE_CHANGED", ns.Photo.IsActive())
end

-- Prend la photo : le mode photo est activé le temps de la capture s'il ne
-- l'était pas, avec le profil de la touche principale.
function C.Shot(source)
    if C.busy then return end
    if not Screenshot then U.Print(TR("capture indisponible sur ce client.")) return end
    C.busy = true
    C.enteredForShot = false
    if not ns.Photo.IsActive() then
        ns.Photo.Enter("shot")
        C.enteredForShot = true
    end
    ns.Effects.HideForShot()
    C.ownShot = true
    C.token = (C.token or 0) + 1
    local token = C.token
    -- Deux images de rendu pour que l'écran soit à jour avant la capture.
    -- Let a couple of frames render before capturing.
    C_Timer.After(0.15, function()
        if token ~= C.token or not C.busy then return end
        local ok = pcall(Screenshot)
        if not ok then C.ownShot = false; finish(false) end
    end)
    C_Timer.After(3, function() if token == C.token then finish(false) end end)  -- sécurité / safety net
end

-- -----------------------------------------------------------------------------
-- Carnet des photos / photo journal
-- -----------------------------------------------------------------------------
function C.Record()
    local db = ns.db
    local e = { t = time(), char = UnitName and UnitName("player") or "?",
                realm = GetRealmName and GetRealmName() or "",
                zone = GetZoneText and GetZoneText() or "", sub = GetSubZoneText and GetSubZoneText() or "",
                profile = db.activeProfile or (C.ownShot and ns.Profiles.Main()) or nil,
                file = "WoWScrnShot_" .. date("%m%d%y_%H%M%S") .. "." .. (C.EXT[C.Format()] or "jpg") }
    if C_Map and C_Map.GetBestMapForUnit then
        local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
        if ok and map then
            e.map = map
            local okp, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
            if okp and pos then
                local x, y = pos.x, pos.y
                if pos.GetXY then x, y = pos:GetXY() end
                if type(x) == "number" and type(y) == "number" then
                    e.x, e.y = math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10
                end
            end
        end
    end
    table.insert(db.journal, 1, e)
    while #db.journal > C.MAX_JOURNAL do table.remove(db.journal) end
    ns.Fire("JOURNAL_CHANGED")
    return e
end

-- Nom donné par le joueur (facultatif) / player-given name (optional)
function C.Rename(e, name)
    if type(e) ~= "table" then return false end
    name = type(name) == "string" and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
    e.name = (name ~= "") and name or nil
    ns.Fire("JOURNAL_CHANGED")
    return true
end

function C.Line(e)
    local where = e.zone ~= "" and e.zone or "?"
    if e.name then
        return "|cffe6c066" .. e.name .. "|r · " .. date("%Y-%m-%d %H:%M", e.t) .. " · " .. where
            .. ((e.x and e.y) and string.format(" (%.1f, %.1f)", e.x, e.y) or "")
    end
    if e.sub and e.sub ~= "" and e.sub ~= e.zone then where = where .. " – " .. e.sub end
    local pos = (e.x and e.y) and string.format(" (%.1f, %.1f)", e.x, e.y) or ""
    return date("%Y-%m-%d %H:%M", e.t) .. " · " .. where .. pos .. " · " .. tostring(e.char)
end

function C.Export()
    local out = { ns.title .. " — " .. TR("Carnet de photos") }
    for i, e in ipairs(ns.db.journal) do
        local line = C.Line(e):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        out[#out + 1] = string.format("%d. %s · %s", i, line, e.file or "")
    end
    if #ns.db.journal == 0 then out[#out + 1] = TR("Aucune photo enregistrée.") end
    return table.concat(out, "\n")
end

-- Repère TomTom vers le lieu d'une photo / TomTom waypoint to a photo spot
function C.Waypoint(e)
    if not (e and e.map and e.x and e.y) then
        U.Print(TR("position inconnue pour cette photo."))
        return false
    end
    if TomTom and TomTom.AddWaypoint then
        local ok = pcall(TomTom.AddWaypoint, TomTom, e.map, e.x / 100, e.y / 100,
            { title = "Photo : " .. (e.name or (e.sub ~= "" and e.sub) or e.zone), persistent = false })
        if ok then U.Print(TR("repère TomTom placé.")) return true end
    end
    if C_Map and C_Map.SetUserWaypoint and UiMapPoint then
        local ok = pcall(function()
            C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(e.map, e.x / 100, e.y / 100))
        end)
        if ok then U.Print(TR("repère placé sur la carte.")) return true end
    end
    U.Print(TR("impossible de placer un repère."))
    return false
end

function C.Clear() wipe(ns.db.journal); ns.Fire("JOURNAL_CHANGED") end

-- Retire une photo du carnet (le fichier n'est pas touché) / remove one entry
function C.Remove(index)
    if type(index) == "number" and ns.db.journal[index] then
        table.remove(ns.db.journal, index)
        ns.Fire("JOURNAL_CHANGED")
        return true
    end
    return false
end

ns.RegisterEvent("SCREENSHOT_SUCCEEDED", function()
    C.Record()
    C.ownShot = false
    finish(true)
end)
ns.RegisterEvent("SCREENSHOT_FAILED", function()
    C.ownShot = false
    finish(false)
    U.Print(TR("la capture a échoué."))
end)
