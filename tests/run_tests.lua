-- =============================================================================
-- Shadsun Photo Mode — tests/run_tests.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Tests hors jeu sous Lua 5.1 avec le client simulé strict (wowmock.lua,
--      repris de Shadsun Gold Lens). Ce n'est PAS le jeu.
--      Usage : lua5.1 run_tests.lua [dossier ShadsunPhotoMode]
-- EN : Offline test runner (Lua 5.1, strict simulated client).
-- =============================================================================
local rprint = print
rprint(string.rep("=", 70))
rprint(" Shadsun Photo Mode — tests hors jeu / offline tests")
rprint(" Auteur : Tarak Ben Abda")
rprint(string.rep("=", 70))
local HERE = (arg[0]:match("^(.*[/\\])") or "./")
local ADDON = arg[1] or (HERE .. "../ShadsunPhotoMode")
local M = dofile(HERE .. "wowmock.lua")
local passed, failed, results = 0, 0, {}
local function check(name, cond, detail)
    if cond then passed = passed + 1; results[#results + 1] = "  OK    " .. name
    else failed = failed + 1; results[#results + 1] = "  ÉCHEC " .. name .. (detail and (" — " .. tostring(detail)) or "") end
end
local function section(t) results[#results + 1] = "-- " .. t end

-- -----------------------------------------------------------------------------
-- CVars simulées : valeurs réelles du joueur (volontairement non standard)
-- -----------------------------------------------------------------------------
local CV, DEFAULTS, REAL = {}, {}, {}
local blocked = {}
local function resetCVars()
    for k in pairs(CV) do CV[k] = nil end
    local function def(n, v) CV[n] = tostring(v); DEFAULTS[n] = tostring(v) end
    for _, n in ipairs({ "UnitNameOwn", "UnitNameNPC", "UnitNameNonCombatCreatureName", "UnitNameForceHideMinus",
        "nameplateShowFriends", "nameplateShowAll", "SoftTargetNameplateFriend", "SoftTargetIconEnemy",
        "SoftTargetIconFriend", "SoftTargetIconGameObject", "floatingCombatTextCombatHealing",
        "nameplateShowFriendlyNPCs", "SoftTargetFriend" }) do def(n, 0) end
    for _, n in ipairs({ "UnitNamePlayerGuild", "UnitNameGuildTitle", "UnitNamePlayerPVPTitle",
        "UnitNameFriendlyPlayerName", "UnitNameEnemyPlayerName", "UnitNameHostleNPC", "UnitNameInteractiveNPC",
        "UnitNameFriendlySpecialNPCName", "UnitNameFriendlyPetName", "UnitNameEnemyPetName",
        "UnitNameFriendlyGuardianName", "UnitNameEnemyGuardianName", "UnitNameFriendlyMinionName",
        "UnitNameEnemyMinionName", "UnitNameFriendlyTotemName", "UnitNameEnemyTotemName",
        "nameplateShowEnemies", "SoftTargetNameplateEnemy", "SoftTargetIconInteract", "ShowQuestUnitCircles",
        "floatingCombatTextCombatDamage", "chatBubbles", "chatBubblesParty", "nameplateShowSelf",
        "SoftTargetInteract", "SoftTargetEnemy", "ActionButtonUseKeyDown",
        "findYourselfAnywhere", "findYourselfModeCircle", "findYourselfModeOutline", "occludedSilhouettePlayer",
        "graphicsOutlineMode", "weatherDensity" }) do def(n, 1) end
    for _, n in ipairs({ "findYourselfInBG", "findYourselfInRaid", "findYourselfModeIcon", "test_cameraOverShoulder" }) do def(n, 0) end
    for n, v in pairs({ graphicsViewDistance = 5, graphicsEnvironmentDetail = 4, graphicsGroundClutter = 3,
        graphicsShadowQuality = 2, graphicsLiquidDetail = 1, graphicsParticleDensity = 2, graphicsSSAO = 1,
        graphicsDepthEffects = 0, graphicsSunshafts = 0, cameraDistanceMaxZoomFactor = 1.9,
        screenshotFormat = "jpeg", screenshotQuality = 3 }) do def(n, v) end
    -- Personnalisations / customisations ; SoftTargetNameplateInteract volontairement absente
    CV.UnitNameOwn = "1"; CV.UnitNameNPC = "1"; CV.nameplateShowFriends = "1"; CV.SoftTargetInteract = "3"
    for k in pairs(REAL) do REAL[k] = nil end
    for k, v in pairs(CV) do REAL[k] = v end
end

local bindings, overrides = {}, {}
local function installGlobals()
    M.ResetEvents()
    M.timers = {}
    M.combat = false
    _G.CreateFrame = M.CreateFrame
    _G.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
    _G.tinsert = table.insert
    _G.date = os.date
    _G.time = function() return 1763300000 end
    _G.GetTime = function() return M.time end
    _G.debugstack = function() return "(pile simulée)" end
    _G.print = function(...)
        local t = {}
        for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
        M.printed[#M.printed + 1] = table.concat(t, " ")
    end
    _G.GetLocale = function() return M.locale end
    _G.GetBuildInfo = function() return "1.60.1", "70938", "Nov 2026", 16001 end
    _G.InCombatLockdown = function() return M.combat end
    _G.IsShiftKeyDown = function() return M.shift end
    _G.IsControlKeyDown = function() return M.ctrl end
    _G.IsAltKeyDown = function() return M.alt end
    _G.GetCursorPosition = function() return 0, 0 end
    _G.C_Timer = { After = function(_, fn) table.insert(M.timers, fn) end }
    _G.GetCVar = function(n) return CV[n] end
    _G.GetCVarDefault = function(n) return DEFAULTS[n] end
    _G.GetCVarBool = function(n) return CV[n] == "1" end
    _G.SetCVar = function(n, v)
        if CV[n] == nil then return false end
        if M.combat and (n:find("^nameplate") or n:find("^SoftTarget")) then blocked[#blocked + 1] = n; return false end
        CV[n] = tostring(v); return true
    end
    _G.C_Console = { GetAllCommands = function()
        local l = {} for k in pairs(CV) do l[#l + 1] = { command = k, commandType = 0 } end return l end }
    _G.GetBindingKey = function(action)
        local out = {}
        for k, a in pairs(bindings) do if a == action then out[#out + 1] = k end end
        table.sort(out)
        return unpack(out)
    end
    _G.GetBindingAction = function(k) return bindings[k] or "" end
    _G.GetBindingText = function(k) return k end
    _G.GetBindingName = function(a) return ({ TOGGLEWORLDMAP = "Ouvrir la carte" })[a] or a end
    _G.SetBinding = function(k, a)
        if M.combat then error("mock: SetBinding bloqué en combat") end
        bindings[k] = a
        M.FireEvent("UPDATE_BINDINGS")
        return true
    end
    _G.SaveBindings = function() M.savedBindings = (M.savedBindings or 0) + 1 end
    _G.GetCurrentBindingSet = function() return 2 end
    -- Les surcharges appartiennent à un cadre propriétaire / overrides belong to an owner frame
    M.overrideOwner = {}
    _G.ClearOverrideBindings = function(owner)
        for k in pairs(overrides) do if M.overrideOwner[k] == owner then overrides[k] = nil; M.overrideOwner[k] = nil end end
    end
    _G.SetOverrideBindingClick = function(owner, _, key, btn)
        if M.combat then error("mock: SetOverrideBindingClick bloqué en combat") end
        overrides[key] = btn; M.overrideOwner[key] = owner
    end
    _G.ReloadUI = function() M.reloaded = true end
    _G.time = os.time
    M.shots, M.sounds, M.zoom, M.views, M.rotation, M.speed = 0, 0, 12, {}, nil, 0
    _G.Screenshot = function() M.shots = M.shots + 1 end
    _G.PlaySound = function() M.sounds = M.sounds + 1 end
    _G.SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 856, IG_MAINMENU_OPTION_CHECKBOX_OFF = 857 }
    _G.GetCameraZoom = function() return M.zoom end
    _G.CameraZoomOut = function(n) M.zoom = math.min(M.zoom + n, 39) end
    _G.CameraZoomIn = function(n) M.zoom = math.max(M.zoom - n, 0) end
    _G.SaveView = function(n) M.views[n] = "saved" end
    _G.SetView = function(n) M.currentView = n end
    _G.MoveViewLeftStart = function(s) M.rotation = s end
    _G.MoveViewLeftStop = function() M.rotation = nil end
    _G.GetUnitSpeed = function() return M.speed end
    M.mouselook = false
    _G.MouselookStart = function() M.mouselook = true end
    _G.MouselookStop = function() M.mouselook = false end
    _G.IsMouselooking = function() return M.mouselook end
    _G.GetZoneText = function() return "Forêt d'Elwynn" end
    _G.GetSubZoneText = function() return "Lac du Cristal" end
    _G.UnitName = function() return "Aurelia" end
    _G.GetRealmName = function() return "Forever" end
    _G.C_Map = { GetBestMapForUnit = function() return 1429 end,
        GetPlayerMapPosition = function() return { x = 0.4512, y = 0.6234 } end,
        SetUserWaypoint = function(p) M.userWaypoint = p end }
    _G.UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { m = m, x = x, y = y } end }
    _G.TomTom = { AddWaypoint = function(self, m, x, y, o) M.tomtom = { m = m, x = x, y = y, o = o } end }
    _G.WorldFrame = M.CreateFrame("Frame", "WorldFrame"); WorldFrame:SetSize(1920, 1080)
    _G.UIParent = M.CreateFrame("Frame", "UIParent")
    rawset(UIParent, "__right", 1280); rawset(UIParent, "__top", 720)
    -- UIParent protégé en combat / protected in combat
    local realShow, realHide = UIParent.Show, UIParent.Hide
    rawset(UIParent, "Show", function(self) if M.combat then blocked[#blocked + 1] = "UIParent:Show" return end realShow(self) end)
    rawset(UIParent, "Hide", function(self) if M.combat then blocked[#blocked + 1] = "UIParent:Hide" return end realHide(self) end)
    _G.Minimap = M.CreateFrame("Frame", "Minimap"); Minimap:SetSize(140, 140)
    _G.UISpecialFrames = {}
    _G.SlashCmdList = {}
    _G.GameTooltip = M.CreateFrame("GameTooltip", "GameTooltip", UIParent, "GameTooltipTemplate")
    _G.Settings = {
        RegisterCanvasLayoutCategory = function(frame, name) return { frame = frame, name = name } end,
        RegisterAddOnCategory = function(c) M.settingsCategory = c end,
    }
    _G.LibStub = nil
end

local function loadAddon(sv)
    _G.ShadsunPhotoModeDB = sv
    local ns = {}
    local toc = assert(io.open(ADDON .. "/ShadsunPhotoMode.toc")):read("*a")
    for line in toc:gmatch("[^\r\n]+") do
        if not line:match("^#") and line:match("%.lua$") then
            local path = ADDON .. "/" .. line:gsub("\\", "/")
            local chunk, err = loadfile(path)
            if not chunk then error("chargement " .. path .. " : " .. err) end
            chunk("ShadsunPhotoMode", ns)
        end
    end
    return ns
end

local function boot(sv, keepCVars)
    installGlobals()
    if not keepCVars then resetCVars() end
    M.printed = {}
    local ns = loadAddon(sv)
    M.FireEvent("ADDON_LOADED", "ShadsunPhotoMode")
    M.FireEvent("PLAYER_LOGIN")
    M.RunTimers()
    return ns
end

local function allPhoto(ns)
    local prof = ns.Profiles.Get(ns.db.activeProfile or "integral")
    for _, row in ipairs(ns.Photo.CVARS) do
        local v = ns.Photo.RowValue(row, prof)
        if v ~= nil and CV[row[2]] ~= nil and CV[row[2]] ~= tostring(v) then return false, row[2] end
    end
    return true
end
local function allReal()
    for k, v in pairs(REAL) do if CV[k] ~= v then return false, k .. "=" .. tostring(CV[k]) .. " au lieu de " .. v end end
    return true
end
local btn
local function press()
    btn:__fire("PreClick", "LeftButton", true)
    btn:__fire("PreClick", "LeftButton", false)
end

local function setCursorPos(x, y) _G.GetCursorPosition = function() return x, y end end
local function frameUpdate(f, dt) local s = f.__scripts.OnUpdate if s then s(f, dt) end end
local function integral(ns) return ns.Profiles.Get("integral") end
local function shotDone() M.RunTimers(); M.FireEvent("SCREENSHOT_SUCCEEDED") end

-- =============================================================================
-- 1. Chargement / loading
-- =============================================================================
section("Chargement")
bindings = { F11 = "SHADSUNPHOTOMODE_TOGGLE" }
local okBoot, ns = pcall(boot, nil)
check("Chargement complet (ordre du .toc, ADDON_LOADED, PLAYER_LOGIN)", okBoot, ns)
if not okBoot then for _, r in ipairs(results) do rprint(r) end os.exit(1) end
btn = _G.ShadsunPhotoModeButton
check("Bouton sécurisé principal créé (type macro)", btn and btn:GetAttribute("type") == "macro")
check("Boutons sécurisés photo et profils créés", _G.ShadsunPhotoModeButtonSHOT ~= nil and _G.ShadsunPhotoModeButtonP_CINEMA ~= nil)
check("Raccourci F11 redirigé vers le bouton sécurisé", overrides.F11 == "ShadsunPhotoModeButton")
check("Libellés des 12 raccourcis dans la liste du jeu", _G.BINDING_NAME_SHADSUNPHOTOMODE_SHOT == "Prendre la photo"
    and _G.BINDING_NAME_SHADSUNPHOTOMODE_VIEW4 ~= nil)
check("Commande /spm, Options > AddOns, minicarte, compartiment", type(SlashCmdList.SHADSUNPHOTOMODE) == "function"
    and M.settingsCategory ~= nil and _G.LibDBIcon10_ShadsunPhotoMode ~= nil and type(ShadsunPhotoMode_OnAddonCompartmentClick) == "function")
check("Six profils préenregistrés", (function() for _, id in ipairs(ns.Profiles.IDS) do if not ns.db.profiles[id] then return false end end return true end)())
check("Intégral par défaut : tout masqué, aucun effet", (function()
    local p = integral(ns)
    for _, k in ipairs(ns.Profiles.HIDE_KEYS) do if not p.hide[k] then return false end end
    for _, k in ipairs(ns.Profiles.FX_KEYS) do if p.fx[k] then return false end end
    return p.fx.weather == 0 end)())
check("Aucune erreur interne au démarrage", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)

-- =============================================================================
-- 2. Fonctionnement d'origine (touche principale) / original behaviour
-- =============================================================================
section("Touche principale (fonctionnement d'origine)")
press()
check("Une pression active le mode photo (profil Intégral)", ns.db.active and ns.db.activeProfile == "integral")
local ok, n = allPhoto(ns); check("Toutes les CVars masquées", ok, n)
check("Interface masquée", not UIParent:IsShown())
check("Repère du personnage coupé (cercle, surbrillance, silhouette)", CV.findYourselfAnywhere == "0"
    and CV.findYourselfModeCircle == "0" and CV.occludedSilhouettePlayer == "0" and CV.graphicsOutlineMode == "0")
check("Intégral : graphismes, météo, caméra inchangés", CV.graphicsViewDistance == "5" and CV.weatherDensity == "1"
    and CV.cameraDistanceMaxZoomFactor == "1.9" and M.zoom == 12)
check("Intégral : ni bandes ni grille", not _G.ShadsunPhotoModeOverlay:IsShown() and not _G.ShadsunPhotoModeGrid:IsShown())
check("/cleartarget armé", btn:GetAttribute("macrotext") == "/cleartarget")
press()
check("Deuxième pression : désactivé", not ns.db.active)
ok, n = allReal(); check("Réglages d'origine restaurés exactement", ok, n)
check("Interface réaffichée", UIParent:IsShown())
check("Son discret joué (activation et désactivation)", M.sounds >= 2)
CV.ActionButtonUseKeyDown = "0"
press(); check("Touche au relâchement : une seule bascule", ns.db.active)
press(); check("Touche au relâchement : retour", not ns.db.active); CV.ActionButtonUseKeyDown = "1"

-- =============================================================================
-- 3. Profils / profiles
-- =============================================================================
section("Profils")
bindings["CTRL-F11"] = "SHADSUNPHOTOMODE_P_CINEMA"; M.FireEvent("UPDATE_BINDINGS")
local cb = _G.ShadsunPhotoModeButtonP_CINEMA
check("Touche du profil Cinéma reprise par son bouton sécurisé", overrides["CTRL-F11"] == "ShadsunPhotoModeButtonP_CINEMA")
cb:__fire("PreClick", "LeftButton", true)
check("Profil Cinéma actif", ns.db.active and ns.db.activeProfile == "cinema")
check("Cinéma : bandes cinéma affichées", _G.ShadsunPhotoModeOverlay:IsShown())
check("Cinéma : graphismes au maximum", CV.graphicsViewDistance == "9" and CV.graphicsShadowQuality == "5")
check("Cinéma : météo réduite", CV.weatherDensity == "1" or ns.db.saved.weatherDensity == "1")
press()
check("Touche principale pendant Cinéma : passage à Intégral", ns.db.activeProfile == "integral" and not _G.ShadsunPhotoModeOverlay:IsShown())
check("Passage à Intégral : graphismes d'origine revenus", CV.graphicsViewDistance == "5")
press()
ok, n = allReal(); check("Restauration exacte après changement de profil", ok, n)
SlashCmdList.SHADSUNPHOTOMODE("profil paysage")
check("Paysage : caméra reculée au maximum", M.zoom == 39 and CV.cameraDistanceMaxZoomFactor == "2.6")
check("Paysage : météo coupée", CV.weatherDensity == "0")
SlashCmdList.SHADSUNPHOTOMODE("profil paysage")
check("Paysage : distance de caméra d'origine revenue", M.zoom == 12)
ok, n = allReal(); check("Paysage : restauration exacte", ok, n)
SlashCmdList.SHADSUNPHOTOMODE("profil balade")
check("Balade : interface visible, noms masqués", UIParent:IsShown() and CV.UnitNameHostleNPC == "0")
SlashCmdList.SHADSUNPHOTOMODE("profil balade")
local p1 = ns.Profiles.Get("perso1"); p1.fx.shoulder = true; p1.hide.ui = false
SlashCmdList.SHADSUNPHOTOMODE("profil perso1")
check("Vue par-dessus l'épaule appliquée", CV.test_cameraOverShoulder == "1.2")
SlashCmdList.SHADSUNPHOTOMODE("profil perso1")
check("Vue par-dessus l'épaule retirée", CV.test_cameraOverShoulder == "0")
ns.Profiles.Reset("perso1")
check("Réinitialiser un profil", ns.Profiles.Get("perso1").fx.shoulder == false and ns.Profiles.Get("perso1").hide.ui == true)

-- =============================================================================
-- 4. Photo / shot
-- =============================================================================
section("Photo")
bindings["F12"] = "SHADSUNPHOTOMODE_SHOT"; M.FireEvent("UPDATE_BINDINGS")
local sb = _G.ShadsunPhotoModeButtonSHOT
check("Touche photo reprise par son bouton sécurisé", overrides.F12 == "ShadsunPhotoModeButtonSHOT")
sb:__fire("PreClick", "LeftButton", true)
check("Photo : mode photo activé le temps de la capture", ns.db.active and not UIParent:IsShown())
shotDone()
check("Photo : capture du jeu appelée une fois", M.shots == 1)
check("Photo : tout est revenu après la capture", not ns.db.active and UIParent:IsShown() and allReal())
check("Photo : enregistrée dans le carnet", #ns.db.journal == 1 and ns.db.journal[1].zone == "Forêt d'Elwynn"
    and ns.db.journal[1].x == 45.1)
press()                                   -- mode photo déjà actif + grille
ns.Effects.SetGrid(true)
check("Grille affichée", _G.ShadsunPhotoModeGrid:IsShown())
SlashCmdList.SHADSUNPHOTOMODE("photo")
check("Photo : grille retirée pendant la capture", not _G.ShadsunPhotoModeGrid:IsShown())
shotDone()
check("Photo en mode actif : le mode reste actif, grille revenue", ns.db.active and _G.ShadsunPhotoModeGrid:IsShown())
press()
check("Sortie : grille retirée", not _G.ShadsunPhotoModeGrid:IsShown())
M.FireEvent("SCREENSHOT_SUCCEEDED")       -- capture Impr. écran hors add-on
check("Toute capture réussie est notée au carnet", #ns.db.journal == 3)
ns.Capture.Waypoint(ns.db.journal[1])
check("Carnet : repère TomTom à l'endroit de la photo", M.tomtom and M.tomtom.m == 1429 and math.abs(M.tomtom.x - 0.451) < 0.001)
check("Carnet : export", ns.Capture.Export():find("Lac du Cristal", 1, true) ~= nil)
ns.Capture.SetFormat("png"); ns.Capture.SetQuality(10)
check("Format et qualité de capture", CV.screenshotFormat == "png" and CV.screenshotQuality == "10")
REAL.screenshotFormat, REAL.screenshotQuality = "png", "10"   -- choix de l'utilisateur, conservés

-- =============================================================================
-- 5. Combat
-- =============================================================================
section("Combat")
press()
M.FireEvent("PLAYER_REGEN_DISABLED")       -- avant le verrouillage
check("Sortie automatique au début du combat", not ns.db.active and UIParent:IsShown() and allReal())
ns.db.combatExit = false
blocked = {}
press(); M.combat = true
M.FireEvent("PLAYER_REGEN_DISABLED")
check("Option désactivée : le mode reste actif", ns.db.active)
press()
check("Sortie en combat sans appel bloqué", not ns.db.active and #blocked == 0, table.concat(blocked, ","))
M.combat = false; M.FireEvent("PLAYER_REGEN_ENABLED")
check("Après combat : interface et réglages revenus", UIParent:IsShown() and allReal())
M.combat = true
press()
check("Entrée en combat : interface transparente, barres de vie différées", UIParent:GetAlpha() == 0 and CV.nameplateShowEnemies == "1")
M.combat = false; M.FireEvent("PLAYER_REGEN_ENABLED")
check("Après combat : masquage réel et barres de vie masquées", not UIParent:IsShown() and CV.nameplateShowEnemies == "0")
press(); ns.db.combatExit = true
ok, n = allReal(); check("Restauration complète", ok, n)

-- =============================================================================
-- 6. Curseur et rotation / cursor and rotation
-- =============================================================================
section("Curseur et rotation")
local p2 = ns.Profiles.Get("perso2"); p2.fx.rotate = true
ns.db.camera.rotateDelay = 10
SlashCmdList.SHADSUNPHOTOMODE("profil perso2")
setCursorPos(100, 100)
ns.Effects.Tick(0.1)
ns.Effects.Tick(2)
check("Curseur masqué par la vue à la souris pendant le mode photo", M.mouselook == true)
ns.Effects.Tick(9)
check("Rotation automatique après le délai", M.rotation ~= nil)
setCursorPos(300, 200); ns.Effects.Tick(0.1)
check("Souris bougée : rotation arrêtée", M.rotation == nil)
setCursorPos(300, 200); ns.Effects.Tick(0.1); M.speed = 7; ns.Effects.Tick(20)
check("Personnage en mouvement : pas de rotation", M.rotation == nil)
M.speed = 0
SlashCmdList.SHADSUNPHOTOMODE("profil perso2")
check("Sortie du mode photo : curseur revenu (fin de la vue à la souris)", M.mouselook == false)
SlashCmdList.SHADSUNPHOTOMODE("profil balade")
check("Profil Balade : curseur laissé visible", M.mouselook == false)
SlashCmdList.SHADSUNPHOTOMODE("profil balade")
ns.Profiles.Reset("perso2")

-- =============================================================================
-- 7. Fenêtre / window
-- =============================================================================
section("Fenêtre")
local mm = _G.LibDBIcon10_ShadsunPhotoMode
mm:__fire("OnClick", "LeftButton")
local f = ns.UI.Frame()
check("Clic gauche minicarte : fenêtre ouverte (onglet Général)", f and f:IsShown() and ns.UI.Pages().general:IsShown())
mm:__fire("OnClick", "RightButton"); mm:__fire("OnClick", "RightButton")
check("Clic droit minicarte : bascule aller-retour", not ns.db.active and allReal())
for _, tab in ipairs({ "profiles", "camera", "journal", "diag", "general" }) do
    local okT, errT = pcall(function() f.tabs:Select(tab) end)
    check("Onglet " .. tab .. " sans erreur", okT and ns.UI.Pages()[tab]:IsShown(), errT)
end
-- Capture d'une touche par la fenêtre : action SHOT, Ctrl+P déjà pris
bindings["CTRL-P"] = "TOGGLEWORLDMAP"
local okc = pcall(function()
    -- ligne « Prendre la photo » : 2e ligne de l'onglet Général ; on passe par l'API de capture
    f.capturing = nil
end)
ns.Photo.ClearKey("SHOT")
local okSet, replaced = ns.Photo.SetKey("SHOT", "CTRL-P")
check("Raccourci photo attribué, action remplacée signalée", okSet and bindings["CTRL-P"] == "SHADSUNPHOTOMODE_SHOT" and replaced == "Ouvrir la carte")
check("Bouton sécurisé de la photo sur la nouvelle touche", overrides["CTRL-P"] == "ShadsunPhotoModeButtonSHOT")
-- Capture réelle via le cadre de saisie
f.catcher:Show(); f.capturing = "GRID"; f.catcher:EnableKeyboard(true)
M.alt = true; f.catcher:__fire("OnKeyDown", "G"); M.alt = false
check("Saisie dans la fenêtre : Alt+G attribué à la grille", bindings["ALT-G"] == "SHADSUNPHOTOMODE_GRID" and not f.catcher:IsKeyboardEnabled())
f.catcher:Show(); f.capturing = "VIEW1"; f.catcher:__fire("OnMouseDown", "Button4")
check("Saisie : bouton 4 de la souris pour la vue 1", bindings.BUTTON4 == "SHADSUNPHOTOMODE_VIEW1")
f.catcher:Show(); f.capturing = "VIEW2"; f.catcher:__fire("OnKeyDown", "ESCAPE")
check("Saisie : Échap annule", not f.capturing and #ns.Photo.Keys("VIEW2") == 0)
ns.Effects.SaveView(1)
check("Vue 1 enregistrée (vue 2 du jeu)", M.views[2] == "saved")
ShadsunPhotoMode_Binding("VIEW1")
check("Raccourci vue 1 : la caméra revient", M.currentView == 2)
-- Modifier un élément pendant le mode photo
press()
integral(ns).hide.hostile = false; ns.Photo.Refresh()
check("Élément décoché pendant le mode : appliqué aussitôt", CV.UnitNameHostleNPC == "1" and CV.UnitNameFriendlyPlayerName == "0")
integral(ns).hide.hostile = true; ns.Photo.Refresh()
press()
ok, n = allReal(); check("Restauration après modifications", ok, n)
-- Logo de l'add-on (1.4.1) : fichiers, .toc, minicarte, fenêtre, Options > AddOns
-- Add-on logo (1.4.1): files, .toc, minimap, window, Options > AddOns
do
    local function exists(path) local h = io.open(path, "rb"); if h then h:close() return true end return false end
    local media = ADDON .. "/Media/"
    check("Logo : icône, médaillon et logo livrés (Media)", exists(media .. "icon.tga") and exists(media .. "medaillon.tga") and exists(media .. "logo.tga"))
    local h = assert(io.open(ADDON .. "/ShadsunPhotoMode.toc", "rb")); local toc = h:read("*a"); h:close()
    check("Logo : icône déclarée dans le .toc (liste des add-ons)", toc:find("## IconTexture: Interface\\AddOns\\ShadsunPhotoMode\\Media\\icon", 1, true) ~= nil)
    check("Logo : icône du bouton de minicarte", ns.icon == "Interface\\AddOns\\ShadsunPhotoMode\\Media\\icon")
    check("Logo : médaillon en haut à gauche de la fenêtre principale", f.logo ~= nil and f.logo.__tex == ns.medallion)
    local canvas = M.settingsCategory and M.settingsCategory.frame
    check("Logo : affiché dans Échap > Options > AddOns", canvas ~= nil and canvas.logo ~= nil and canvas.logo.__tex == ns.logo)
end

-- Mise en page : aucun bouton ne dépasse / layout: no button overflows
local overflow = {}
for _, r in ipairs(ns.UI.keyRows) do
    local changeLeft = 600 - 16 - 70 - 4 - 80
    if r.x + r.labelWidth + 6 + r.keyWidth > changeLeft then overflow[#overflow + 1] = r.x .. "/" .. r.labelWidth end
end
check("Lignes de raccourci : boutons alignés à droite, sans chevauchement", #overflow == 0, overflow[1])
-- Carnet : suppression une par une et effacement confirmé
f.tabs:Select("journal")
local before = #ns.db.journal
ns.UI.journalRows[1].del:Click()
check("Carnet : « Supprimer » retire une seule photo", #ns.db.journal == before - 1)
local clr = ns.UI.journalClear
clr:Click()
check("Carnet : premier clic sur « Tout effacer » demande confirmation", #ns.db.journal == before - 1 and clr.armed)
clr:Click()
check("Carnet : deuxième clic efface tout", #ns.db.journal == 0)
-- Listes déroulantes / dropdowns
f.tabs:Select("general")
local W_ = ns.W
local mainSel
for _, w in ipairs(M.allFrames) do
    if w.__type == "Button" and w.label and (w.label.__text or ""):find("^Touche principale : ") then mainSel = w end
end
check("Liste déroulante du profil de la touche principale", mainSel ~= nil)
mainSel:Click()
check("Liste déroulante : menu ouvert avec les 6 profils", W_.Menu.frame:IsShown() and W_.Menu.Find("Cinéma") ~= nil
    and W_.Menu.Find("Intégral").check:IsShown())
W_.Menu.Find("Cinéma"):Click()
check("Liste déroulante : choix appliqué en un clic, menu fermé", ns.db.mainProfile == "cinema" and not W_.Menu.frame:IsShown()
    and (mainSel.label.__text or ""):find("Cinéma", 1, true) ~= nil)
mainSel:Click(); W_.Menu.Find("Intégral"):Click()
check("Liste déroulante : retour à Intégral", ns.db.mainProfile == "integral")
-- Taille de la fenêtre / window scale
f.scaleButtons.plus:Click(); f.scaleButtons.plus:Click()
check("Taille : « + » agrandit la fenêtre (pas de 10 %)", f.__scale == 1.2 and ns.db.scale.main == 1.2)
for _ = 1, 10 do f.scaleButtons.minus:Click() end
check("Taille : minimum 70 %", f.__scale == 0.7)
f.scaleButtons.reset:Click()
check("Taille : « 100 % » rétablit la taille", f.__scale == 1)
check("Onglets plats avec repère doré (style Gold Lens), dont Diagnostic", f.tabs.buttons[1].bar ~= nil and #f.tabs.buttons == 5)
check("Petit bouton icône du mode photo à côté de « Taille »", f.toggle.__point and f.toggle.__point[2] == f.scaleButtons.label
    and f.toggle:GetWidth() == 22)
f.toggle:Click()
check("Bouton icône : active le mode, bordure verte", ns.db.active and f.toggle.active)
f.toggle:Click()
check("Bouton icône : désactive le mode", not ns.db.active and not f.toggle.active and allReal())
local heights = {}
for _, tab in ipairs({ "general", "profiles", "camera", "journal", "diag" }) do
    f.tabs:Select(tab); heights[tab] = f:GetHeight()
end
check("Taille standard identique pour tous les onglets", heights.camera == 500 and heights.profiles == 500 and heights.general == 500 and heights.journal == 500 and heights.diag == 500)
check("Plus de fenêtre de rapport séparée", _G.ShadsunPhotoModeReport == nil)
-- Renommer une photo
SlashCmdList.SHADSUNPHOTOMODE("photo"); shotDone()
f.tabs:Select("journal")
local r1 = ns.UI.journalRows[1]
r1.ren:Click()
local ed = ns.UI.journalEdit
check("Renommer : champ de saisie ouvert", ed:IsShown())
ed:SetText("  Ponton du coucher de soleil  "); ed:__fire("OnEnterPressed")
check("Renommer : nom enregistré (espaces retirés)", ns.db.journal[1].name == "Ponton du coucher de soleil" and not ed:IsShown())
check("Renommer : nom affiché dans la liste", (r1.text:GetText() or ""):find("Ponton du coucher de soleil", 1, true) ~= nil)
check("Renommer : nom repris dans l'export, sans codes de couleur", ns.Capture.Export():find("1. Ponton du coucher de soleil", 1, true) ~= nil)
ns.Capture.Waypoint(ns.db.journal[1])
check("Renommer : nom utilisé pour le repère TomTom", M.tomtom.o.title == "Photo : Ponton du coucher de soleil")
r1.ren:Click(); ed:SetText(""); ed:__fire("OnEnterPressed")
check("Renommer : nom vide = retour au nom de la zone", ns.db.journal[1].name == nil)
-- Rapport : les « | » sont doublés pour s'afficher
ns.UI.ShowReport("Rapport", "valeur a|b")
check("Rapport affiché dans l'onglet Diagnostic", ns.UI.Pages().diag:IsShown() and f:IsShown())
check("Rapport : barres verticales échappées (texte toujours visible)", ns.UI.report.box.edit:GetText() == "valeur a||b")
local long = {}
for i = 1, 565 do long[i] = "cvar" .. i .. " = " .. i end
ns.UI.ShowReport("Scan des CVars", table.concat(long, "\n"))
local rw = ns.UI.report
local _, nl = rw.box.edit:GetText():gsub("\n", "")
check("Rapport long : affiché par pages de 40 lignes", nl == 39 and rw.box.edit:GetText():find("^cvar1 = 1") ~= nil
    and rw.pageText:GetText() == "Page 1 / 15")
rw.nextB:Click()
check("Rapport : page suivante", rw.box.edit:GetText():find("^cvar41 = 41") ~= nil)
for _ = 1, 20 do rw.nextB:Click() end
check("Rapport : dernière page complète", rw.box.edit:GetText():find("cvar565 = 565", 1, true) ~= nil and not rw.nextB:IsEnabled())
_G.issecretvalue = function(v) return v == "SECRET" end
CV.UnitNameOwn = "SECRET"
check("Valeur secrète (Midnight) traitée comme absente", ns.Photo.GetCV("UnitNameOwn") == nil
    and not ns.Diag.Scan():find("SECRET", 1, true))
CV.UnitNameOwn = REAL.UnitNameOwn; _G.issecretvalue = nil
ns.UI.Editing("cinema"); f.tabs:Select("profiles")
check("Onglet Profils : profil Cinéma affiché sans erreur", ns.Diag.counters.errors == 0)

-- =============================================================================
-- 8. Rechargement, Alt+Z, migrations
-- =============================================================================
section("Rechargement et migrations")
SlashCmdList.SHADSUNPHOTOMODE("profil paysage")
M.FireEvent("PLAYER_LOGOUT")
ok, n = allReal(); check("Déconnexion en mode photo : vraies valeurs écrites", ok, n)
local sv = ShadsunPhotoModeDB
for k in pairs(sv.saved) do CV[k] = "0" end
ns = boot(sv, true); btn = _G.ShadsunPhotoModeButton
check("Après rechargement : mode réinitialisé et réglages restaurés", not ns.db.active and allReal())
press(); UIParent:Show()
check("Alt+Z réaffiche l'interface : sortie propre", not ns.db.active and allReal())
local ns2 = boot({ schema = 2, lang = "auto", hide = { ui = true, own = false, guild = true, players = true, npcs = true,
    hostile = false, pets = true, plates = true, soft = true, target = true, circles = true, fct = true, bubbles = true },
    saved = {}, pending = {}, active = false })
local i2 = ns2.Profiles.Get("integral")
check("Migration 1.1.0 → 1.2.0 : choix conservés dans Intégral", i2.hide.own == false and i2.hide.hostile == false
    and i2.hide.selfhl == true and i2.hide.cursor == true and ns2.db.hide == nil and ns2.db.schema == 3)
local ns3 = boot({ schema = 1, groups = { ui = true, target = false, names = false, plates = true, soft = true,
    circles = true, fct = false, bubbles = true }, saved = {}, pending = {}, active = false })
check("Migration 1.0.0 → 1.2.0", ns3.Profiles.Get("integral").hide.target == false and ns3.Profiles.Get("integral").hide.own == false)

-- =============================================================================
-- 9. Commandes, diagnostic, langue
-- =============================================================================
section("Commandes et langue")
ns = boot(nil); btn = _G.ShadsunPhotoModeButton
for _, c in ipairs({ "", "", "config", "diag", "scan", "scan findyourself", "grille", "grille", "carnet",
    "altz on", "altz off", "minimap off", "minimap on", "lang", "aide", "defauts" }) do
    local okc2, err = pcall(SlashCmdList.SHADSUNPHOTOMODE, c)
    check("/spm " .. c, okc2, err)
end
local rep = ns.Diag.Report()
check("Rapport de diagnostic complet", rep:find("findYourselfAnywhere", 1, true) and rep:find("weatherDensity", 1, true)
    and rep:find("Profil principal", 1, true))
M.locale = "enUS"
ns = boot(nil)
local function frenchIn(s) return s and s:find("[éèêàçùôîÉÀ]") and not s:find("Français") end
ns.UI.Show()
local f2 = ns.UI.Frame()
local bad = {}
local function scan(label, s) if frenchIn(s) then bad[#bad + 1] = label .. " : " .. s end end
for _, tab in ipairs({ "general", "profiles", "camera", "journal", "diag" }) do f2.tabs:Select(tab) end
f2.toggle:__fire("OnEnter"); for _, l in ipairs(GameTooltip.lines) do scan("infobulle icône", l.left) end
for _, item in ipairs(ns.Photo.ITEMS) do scan("élément", ns.T(item.label)); scan("aide", ns.T(item.tip)) end
for _, fx in ipairs(ns.Photo.FX) do scan("effet", ns.T(fx.label)); scan("aide", ns.T(fx.tip)) end
for _, a in pairs(ns.Photo.ACTIONS) do scan("action", ns.T(a.label)) end
for _, id in ipairs(ns.Profiles.IDS) do scan("profil", ns.Profiles.Name(id)); scan("desc", ns.T(ns.Profiles.DESC[id])) end
GameTooltip:SetOwner(UIParent); ShadsunPhotoMode_OnAddonCompartmentEnter(nil, UIParent)
for _, l in ipairs(GameTooltip.lines) do scan("infobulle", l.left) end
M.printed = {}; SlashCmdList.SHADSUNPHOTOMODE("aide")
for _, l in ipairs(M.printed) do scan("aide /spm", l) end
check("Interface entièrement en anglais (client enUS)", #bad == 0, bad[1])
check("Libellés des raccourcis en anglais", _G.BINDING_NAME_SHADSUNPHOTOMODE_SHOT == "Take the photo")
M.locale = "frFR"

check("Aucune erreur interne pendant les tests", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)

-- -----------------------------------------------------------------------------
-- Rendu de la mise en page (SPM_LAYOUT=1) : positions résolues de chaque élément
-- visible, par onglet, pour tests/render_layout.py. / Layout dump per tab.
-- -----------------------------------------------------------------------------
if os.getenv("SPM_LAYOUT") then
    M.locale = (os.getenv("SPM_LAYOUT") == "en") and "enUS" or "frFR"
    local nsL = boot(nil)
    nsL.db.journal = {
        { t = os.time(), char = "Morgana", zone = "Vallée de Strangleronce", sub = "Baie-du-Butin", map = 1434, x = 27.4, y = 76.8, name = "Ponton du port" },
        { t = os.time(), char = "Aurelia", zone = "Forêt d'Elwynn", sub = "Lac du Cristal", map = 1429, x = 45.1, y = 62.3 },
    }
    nsL.UI.Show()
    local F = nsL.UI.Frame()
    local function visible(w)
        while w do
            if not w.__shown then return false end
            if w == F then return true end
            w = w.__parent
        end
        return false
    end
    local cache
    local function size(w)
        local tw, th = w.__w or 0, w.__h or 0
        if w.__type == "FontString" then
            local txt = (w.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            local per = ({ GameFontNormalLarge = 10.5, GameFontNormal = 7.4, GameFontHighlight = 7.4,
                GameFontHighlightSmall = 6.4, GameFontDisableSmall = 6.4, GameFontDisable = 7.4 })[w.__font or ""] or 7
            local _, accents = txt:gsub("[\195\194]", "")
            local est = (#txt - accents) * per
            if tw == 0 or est < tw then tw = (tw == 0) and est or tw end
            if th == 0 then th = 14 end
        end
        return tw, th
    end
    local function anchorPos(r, pt)
        local x = pt:find("LEFT") and r.l or (pt:find("RIGHT") and r.l + r.w or r.l + r.w / 2)
        local y = pt:find("TOP") and r.t or (pt:find("BOTTOM") and r.t + r.h or r.t + r.h / 2)
        return x, y
    end
    local rect
    function rect(w)
        if cache[w] then return cache[w] end
        if w == F then cache[w] = { l = 0, t = 0, w = F:GetWidth(), h = F:GetHeight() }; return cache[w] end
        local p = w.__point
        local parent = w.__parent or F
        local tw, th = size(w)
        if w.__type == "Button" and w.__templates:find("UIPanelCloseButton") then tw, th = 24, 24 end
        if not p then
            local pr = rect(parent); cache[w] = { l = pr.l, t = pr.t, w = (tw > 0 and tw or pr.w), h = (th > 0 and th or pr.h) }
            return cache[w]
        end
        local point, rel, relPoint, x, y = p[1], parent, p[1], 0, 0
        if type(p[2]) == "number" then x, y = p[2], p[3] or 0
        elseif type(p[2]) == "table" then rel, relPoint, x, y = p[2], p[3] or p[1], p[4] or 0, p[5] or 0
        elseif p[2] == nil and p[3] then relPoint, x, y = p[3], p[4] or 0, p[5] or 0 end
        cache[w] = { l = 0, t = 0, w = tw, h = th }   -- garde contre les cycles
        local rr = rect(rel)
        local ax, ay = anchorPos(rr, relPoint)
        ax, ay = ax + x, ay - y
        local l = point:find("LEFT") and ax or (point:find("RIGHT") and ax - tw or ax - tw / 2)
        local t = point:find("TOP") and ay or (point:find("BOTTOM") and ay - th or ay - th / 2)
        cache[w] = { l = l, t = t, w = tw, h = th }
        return cache[w]
    end
    for _, tab in ipairs({ "general", "profiles", "camera", "journal", "diag" }) do
        F.tabs:Select(tab)
        if tab == "diag" then nsL.UI.ShowReport("Diagnostic", nsL.Diag.Report()) end
        cache = {}
        local out = io.open(HERE .. "layout_" .. tab .. ".tsv", "w")
        out:write(string.format("FRAME\t0\t0\t%d\t%d\t%s\n", F:GetWidth(), F:GetHeight(), ""))
        for _, w in ipairs(M.allFrames) do
            if w ~= F and visible(w) and (w.__type == "Button" or w.__type == "CheckButton" or w.__type == "FontString" or w.__type == "EditBox")
                and not (w.__type == "FontString" and w.__parent and (w.__parent.__type == "Button")) then
                local r = rect(w)
                if w.__type == "EditBox" and w.__parent and w.__parent.__type == "ScrollFrame" then
                    local hr = rect(w.__parent.__parent)
                    r = { l = hr.l + 6, t = hr.t + 6, w = hr.w - 12, h = hr.h - 12 }
                end
                local txt = w.__text or ""
                if w.__type == "Button" and w.label then txt = w.label.__text or txt end
                txt = tostring(txt):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[\t\n]", " ")
                local kind = w.__type
                if kind == "Button" and w.__templates:find("BackdropTemplate") then kind = w.icon and "IconButton" or "FlatButton" end
                if kind == "Button" and w.__templates:find("UIPanelCloseButton") then kind = "Close" end
                out:write(string.format("%s\t%d\t%d\t%d\t%d\t%s\n", kind, r.l, r.t, r.w, r.h, txt))
            end
        end
        out:close()
    end
end
for _, r in ipairs(results) do rprint(r) end
rprint(string.rep("-", 70))
rprint(string.format("Résultat : %d réussis, %d échecs", passed, failed))
os.exit(failed == 0 and 0 or 1)
