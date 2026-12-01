-- =============================================================================
-- Shadsun Photo Mode — Core/Diagnostics.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Compteurs, journal, capture d'erreurs, rapport copiable (/spm diag) et
--      liste des CVars réellement présentes dans le client (/spm scan).
--      Le rapport reste en français (support).
-- EN : Counters, log, error capture, copyable report and CVar scan.
-- =============================================================================
local _, ns = ...
local U = ns.U
local D = {}
ns.Diag = D

D.counters = { toggles = 0, deferred = 0, failed = 0, errors = 0 }
D.errors = {}
D.log = {}
local MAX_LOG, MAX_ERR = 40, 10

function D.Count(key) D.counters[key] = (D.counters[key] or 0) + 1 end

function D.Log(msg)
    local line = (date and date("%H:%M:%S") or "") .. " " .. tostring(msg)
    D.log[#D.log + 1] = line
    if #D.log > MAX_LOG then table.remove(D.log, 1) end
end

function D.Error(where, err)
    D.Count("errors")
    local entry = { where = where, err = tostring(err), stack = debugstack and debugstack(2, 6, 0) or "",
                    time = date and date("%H:%M:%S") or "" }
    D.errors[#D.errors + 1] = entry
    if #D.errors > MAX_ERR then table.remove(D.errors, 1) end
    if not D.announced then
        D.announced = true
        U.Print(ns.T("une erreur interne a été interceptée. Tapez /spm diag pour le rapport."))
    end
    D.Log("ERREUR " .. where .. " : " .. tostring(err))
end

-- Liste des CVars présentes dans le client / CVars present in the client
D.SCAN_DEFAULT = { "UnitName", "nameplate", "SoftTarget", "Circle", "Selection", "findYourself",
                   "floatingCombatText", "chatBubble", "Outline", "Silhouette", "graphics", "camera",
                   "weather", "screenshot", "farclip" }

function D.Scan(pattern)
    local list
    if C_Console and C_Console.GetAllCommands then
        local ok, res = pcall(C_Console.GetAllCommands)
        if ok then list = res end
    end
    if not list and ConsoleGetAllCommands then
        local ok, res = pcall(ConsoleGetAllCommands)
        if ok then list = res end
    end
    local out = {}
    if type(list) ~= "table" then
        return "Énumération des CVars indisponible sur ce client (C_Console.GetAllCommands)."
    end
    local patterns = (pattern and pattern ~= "") and { pattern } or D.SCAN_DEFAULT
    for _, info in ipairs(list) do
        local name = type(info) == "table" and (info.command or info.name) or nil
        if type(name) == "string" then
            local lname = name:lower()
            for _, p in ipairs(patterns) do
                if lname:find(p:lower(), 1, true) then
                    local v = ns.Photo.GetCV(name)
                    if v ~= nil then out[#out + 1] = name .. " = " .. v end
                    break
                end
            end
        end
    end
    table.sort(out)
    table.insert(out, 1, ns.title .. " " .. ns.version .. " — scan des CVars (" .. #out .. " trouvée(s))")
    return table.concat(out, "\n")
end

function D.Report()
    local P = ns.Photo
    local db = ns.db
    local out = {}
    local function add(s) out[#out + 1] = s end
    local version, build, _, toc = GetBuildInfo()
    add(ns.title .. " " .. ns.version .. " — rapport de diagnostic (" .. (date and date("%Y-%m-%d %H:%M") or "") .. ")")
    add("Client : " .. tostring(version) .. " build " .. tostring(build) .. " · TOC " .. tostring(toc)
        .. " · langue " .. tostring(GetLocale()) .. " · interface de l'add-on : " .. tostring(ns.Lang()))
    add(string.format("Mode photo : %s · combat : %s · UIParent visible : %s · alpha : %.2f",
        tostring(db.active), tostring(InCombatLockdown()), tostring(UIParent:IsShown()), UIParent:GetAlpha() or -1))
    local keys = {}
    for _, a in ipairs(P.ACTION_ORDER) do
        local t = P.KeyText(a)
        if #P.Keys(a) > 0 then keys[#keys + 1] = a .. "=" .. t end
    end
    add("Raccourcis : " .. (#keys > 0 and table.concat(keys, " ") or "aucun") .. " · boutons sécurisés : "
        .. tostring(P.overrideKeys or "aucun") .. " · ActionButtonUseKeyDown : " .. tostring(P.GetCV("ActionButtonUseKeyDown")))
    add("Profil principal : " .. ns.Profiles.Main() .. " · profil actif : " .. tostring(db.activeProfile or "-"))
    local prof = ns.Profiles.Get(db.activeProfile or ns.Profiles.Main())
    local hidden = {}
    for _, k in ipairs(ns.Profiles.HIDE_KEYS) do hidden[#hidden + 1] = k .. "=" .. (prof.hide[k] and "masqué" or "visible") end
    add("Éléments : " .. table.concat(hidden, " "))
    local fx = {}
    for _, k in ipairs(ns.Profiles.FX_KEYS) do fx[#fx + 1] = k .. "=" .. tostring(prof.fx[k]) end
    add("Effets : " .. table.concat(fx, " ") .. " weather=" .. tostring(prof.fx.weather))
    add("Options : Alt+Z " .. tostring(db.altz) .. " · sortie en combat " .. tostring(db.combatExit) .. " · son " .. tostring(db.sound)
        .. " · minicarte masquée " .. tostring(db.minimap.hide))
    add("Capture : format " .. tostring(P.GetCV("screenshotFormat")) .. " · qualité " .. tostring(P.GetCV("screenshotQuality"))
        .. " · photos dans le carnet " .. #db.journal .. " · Screenshot " .. tostring(Screenshot ~= nil))
    add("Effets en cours : grille " .. tostring(ns.Effects.state.gridOn) .. " · bandes " .. tostring(ns.Effects.state.letterbox)
        .. " · curseur " .. tostring(ns.Effects.state.cursor) .. " (vue à la souris : " .. tostring(ns.Effects.mouselook) .. ")"
        .. " · rotation " .. tostring(ns.Effects.state.rotate) .. " · zoom sauvegardé " .. tostring(db.savedZoom))
    add("CVar [élément] | actuelle | sauvegardée | mode photo (profil " .. (db.activeProfile or ns.Profiles.Main()) .. ")")
    for _, row in ipairs(P.CVARS) do
        local name = row[2]
        local cur = P.GetCV(name)
        local photo = P.RowValue(row, prof)
        add(string.format("  %s [%s] | %s | %s | %s", name, row[1], cur == nil and "ABSENTE" or cur,
            tostring(db.saved[name] or "-"), photo == nil and "inchangée" or tostring(photo)))
    end
    local np = 0
    for name, v in pairs(db.pending) do np = np + 1; add("En attente (combat) : " .. name .. " = " .. tostring(v)) end
    if np == 0 then add("Aucune CVar en attente.") end
    local c = D.counters
    add(string.format("Compteurs : bascules %d · différées %d · refusées %d · erreurs %d",
        c.toggles, c.deferred, c.failed, c.errors))
    if #D.errors > 0 then
        add("Erreurs récentes :")
        for i = #D.errors, math.max(1, #D.errors - 4), -1 do
            local e = D.errors[i]
            add("  [" .. e.time .. "] " .. e.where .. " : " .. e.err)
        end
    else
        add("Aucune erreur enregistrée.")
    end
    if #D.log > 0 then
        add("Journal :")
        for i = math.max(1, #D.log - 10), #D.log do add("  " .. D.log[i]) end
    end
    return table.concat(out, "\n")
end
