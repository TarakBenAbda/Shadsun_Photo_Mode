-- =============================================================================
-- Shadsun Photo Mode — Core/PhotoMode.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Moteur du mode photo. Entrée : sauvegarde des valeurs d'origine des
--      CVars concernées par le profil, application des valeurs « photo »,
--      masquage de l'interface, démarrage des effets. Sortie : restauration
--      exacte. Les raccourcis qui basculent le mode passent par des boutons
--      sécurisés (SecureActionButtonTemplate) qui effacent aussi la cible.
--      En combat : interface transparente ; CVars nameplate*, SoftTarget*,
--      graphics*, camera* appliquées à la sortie du combat.
-- EN : Photo mode engine: profile-driven save / apply / exact restore,
--      secure buttons for keys (toggle + /cleartarget), combat-safe.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local PR = ns.Profiles
local P = {}
ns.Photo = P

-- -----------------------------------------------------------------------------
-- Éléments masquables (ordre d'affichage) / hideable items (display order)
-- -----------------------------------------------------------------------------
P.ITEMS = {
    { key = "ui", label = "Interface et add-ons",
      tip = "Barres d'action, cadres, minicarte, discussion et fenêtres des add-ons." },
    { key = "own", label = "Mon nom",
      tip = "Le nom de votre personnage au-dessus de sa tête." },
    { key = "guild", label = "Guildes et titres",
      tip = "Noms de guilde, rangs de guilde et titres JcJ de tous les joueurs." },
    { key = "players", label = "Noms des autres joueurs",
      tip = "Joueurs alliés et ennemis." },
    { key = "npcs", label = "Noms des PNJ amicaux et neutres",
      tip = "Tous les PNJ, PNJ interactifs et PNJ de quête." },
    { key = "hostile", label = "Noms des mobs hostiles",
      tip = "Noms rouges des monstres et PNJ hostiles, même non ciblés." },
    { key = "pets", label = "Familiers, mascottes, invocations",
      tip = "Familiers, gardiens, serviteurs, totems, mascottes et bestioles." },
    { key = "plates", label = "Barres de vie flottantes",
      tip = "Barres de vie au-dessus des unités (amies, ennemies, personnelle)." },
    { key = "soft", label = "Ciblage doux (PNJ en face de vous)",
      tip = "Le jeu présélectionne l'unité en face de vous et affiche son nom. Désactivé pendant le mode photo : la touche « Interagir » ne fonctionne plus jusqu'à la sortie." },
    { key = "selfhl", label = "Repère et surbrillance du personnage",
      tip = "Cercle sous le personnage, surbrillance, icône, silhouette derrière les murs et contours au survol." },
    { key = "target", label = "Cercle de sélection (efface la cible)",
      tip = "Efface votre cible à l'activation : son nom et son cercle disparaissent. Uniquement avec un raccourci." },
    { key = "circles", label = "Cercles de quête",
      tip = "Cercles jaunes sous les monstres liés à une quête." },
    { key = "fct", label = "Texte de combat",
      tip = "Chiffres de dégâts et de soins affichés dans le monde." },
    { key = "bubbles", label = "Bulles de discussion",
      tip = "Bulles de texte au-dessus des personnages qui parlent." },
    { key = "cursor", label = "Curseur (vue à la souris)",
      tip = "Le curseur disparaît : la souris fait tourner la vue, comme en maintenant le clic droit. Il revient à la sortie du mode photo. Les photos prises avec la touche photo ne contiennent jamais le curseur." },
}

-- Effets / effects (cases du profil)
P.FX = {
    { key = "letterbox", label = "Bandes cinéma", tip = "Bandes noires en haut et en bas de l'écran. Elles figurent sur la photo." },
    { key = "grid", label = "Grille des tiers", tip = "Grille de cadrage pendant le mode photo. Elle est retirée au moment de la photo." },
    { key = "graphics", label = "Graphismes au maximum", tip = "Distance de vue, détails, ombres et effets au maximum pendant le mode photo, puis vos réglages reviennent. Petite saccade possible." },
    { key = "zoom", label = "Recul de caméra maximal", tip = "Autorise le recul maximal et recule la caméra ; la distance d'origine revient en sortant." },
    { key = "shoulder", label = "Vue par-dessus l'épaule", tip = "Décale la caméra sur le côté pour sortir le personnage du centre (réglage expérimental du jeu)." },
    { key = "rotate", label = "Rotation automatique", tip = "Après un moment sans bouger, la caméra tourne lentement autour du personnage. Bouger la souris ou le personnage l'arrête." },
}
P.WEATHER = { [0] = "Météo inchangée", [1] = "Météo réduite", [2] = "Météo coupée" }

-- -----------------------------------------------------------------------------
-- CVars : { élément, nom, valeur photo }. Élément « fx_x » = effet x.
-- Une CVar absente du client est ignorée. / Missing CVars are skipped.
-- -----------------------------------------------------------------------------
P.CVARS = {
    { "own", "UnitNameOwn", 0 },
    { "guild", "UnitNamePlayerGuild", 0 },
    { "guild", "UnitNameGuildTitle", 0 },
    { "guild", "UnitNamePlayerPVPTitle", 0 },
    { "players", "UnitNameFriendlyPlayerName", 0 },
    { "players", "UnitNameEnemyPlayerName", 0 },
    { "npcs", "UnitNameNPC", 0 },
    { "npcs", "UnitNameInteractiveNPC", 0 },
    { "npcs", "UnitNameFriendlySpecialNPCName", 0 },   -- PNJ de quête / quest NPCs
    { "hostile", "UnitNameHostleNPC", 0 },             -- faute d'origine Blizzard
    { "pets", "UnitNameFriendlyPetName", 0 },
    { "pets", "UnitNameEnemyPetName", 0 },
    { "pets", "UnitNameFriendlyGuardianName", 0 },
    { "pets", "UnitNameEnemyGuardianName", 0 },
    { "pets", "UnitNameFriendlyMinionName", 0 },
    { "pets", "UnitNameEnemyMinionName", 0 },
    { "pets", "UnitNameFriendlyTotemName", 0 },
    { "pets", "UnitNameEnemyTotemName", 0 },
    { "pets", "UnitNameNonCombatCreatureName", 0 },
    { "pets", "UnitNameForceHideMinus", 1 },
    { "plates", "nameplateShowEnemies", 0 },
    { "plates", "nameplateShowFriends", 0 },
    { "plates", "nameplateShowAll", 0 },
    { "plates", "nameplateShowSelf", 0 },
    { "plates", "nameplateShowFriendlyNPCs", 0 },
    { "soft", "SoftTargetInteract", 0 },
    { "soft", "SoftTargetFriend", 0 },
    { "soft", "SoftTargetEnemy", 0 },
    { "soft", "SoftTargetNameplateEnemy", 0 },
    { "soft", "SoftTargetNameplateFriend", 0 },
    { "soft", "SoftTargetNameplateInteract", 0 },
    { "soft", "SoftTargetIconEnemy", 0 },
    { "soft", "SoftTargetIconFriend", 0 },
    { "soft", "SoftTargetIconInteract", 0 },
    { "soft", "SoftTargetIconGameObject", 0 },
    -- Repère du personnage (Options > Accessibilité) et contours
    -- Self highlight (Options > Accessibility) and outlines
    { "selfhl", "findYourselfAnywhere", 0 },
    { "selfhl", "findYourselfAnywhereOnlyInCombat", 0 },
    { "selfhl", "findYourselfInBG", 0 },
    { "selfhl", "findYourselfInBGOnlyInCombat", 0 },
    { "selfhl", "findYourselfInRaid", 0 },
    { "selfhl", "findYourselfInRaidOnlyInCombat", 0 },
    { "selfhl", "findYourselfModeCircle", 0 },
    { "selfhl", "findYourselfModeOutline", 0 },
    { "selfhl", "findYourselfModeIcon", 0 },
    { "selfhl", "occludedSilhouettePlayer", 0 },
    { "selfhl", "graphicsOutlineMode", 0 },
    { "circles", "ShowQuestUnitCircles", 0 },
    { "fct", "floatingCombatTextCombatDamage", 0 },
    { "fct", "floatingCombatTextCombatHealing", 0 },
    { "bubbles", "chatBubbles", 0 },
    { "bubbles", "chatBubblesParty", 0 },
    -- Graphismes au maximum (échelles du client moderne, de 0 au maximum)
    -- Max graphics (modern client scales, 0-based)
    { "fx_graphics", "graphicsViewDistance", 9 },
    { "fx_graphics", "graphicsEnvironmentDetail", 9 },
    { "fx_graphics", "graphicsGroundClutter", 9 },
    { "fx_graphics", "graphicsShadowQuality", 5 },
    { "fx_graphics", "graphicsLiquidDetail", 3 },
    { "fx_graphics", "graphicsParticleDensity", 5 },
    { "fx_graphics", "graphicsSSAO", 4 },
    { "fx_graphics", "graphicsDepthEffects", 3 },
    { "fx_graphics", "graphicsSunshafts", 2 },
    -- Caméra / camera
    { "fx_zoom", "cameraDistanceMaxZoomFactor", 2.6 },
    { "fx_shoulder", "test_cameraOverShoulder", "shoulder" },  -- valeur selon le côté choisi
    -- Météo : valeur selon le profil / weather: value from profile
    { "fx_weather", "weatherDensity", "weather" },
}

local COMBAT_SENSITIVE = { "^nameplate", "^SoftTarget", "^graphics", "^camera", "^test_camera" }

-- -----------------------------------------------------------------------------
-- Accès sûr aux CVars / safe CVar access
-- -----------------------------------------------------------------------------
-- Une valeur « secrète » (restrictions de Midnight) est traitée comme absente :
-- elle ne peut être ni comparée ni affichée.
-- A "secret" value (Midnight restrictions) is treated as missing.
function P.GetCV(name)
    local ok, v = pcall(GetCVar, name)
    if not ok or v == nil then return nil end
    if issecretvalue then
        local okS, secret = pcall(issecretvalue, v)
        if not okS or secret then return nil end
    end
    if type(v) ~= "string" then v = tostring(v) end
    return v
end
local GetCV = P.GetCV

local function sensitive(name)
    for _, p in ipairs(COMBAT_SENSITIVE) do
        if name:find(p) then return true end
    end
    return false
end

local function SetCV(name, value)
    local db = ns.db
    value = tostring(value)
    if InCombatLockdown() and sensitive(name) then
        db.pending[name] = value
        ns.Diag.Count("deferred")
        return false
    end
    if GetCV(name) == value then db.pending[name] = nil; return true end
    local ok, res = pcall(SetCVar, name, value)
    if ok and res ~= false then db.pending[name] = nil; return true end
    db.pending[name] = value
    ns.Diag.Count("failed")
    ns.Diag.Log("SetCVar refusé : " .. name .. " = " .. value)
    return false
end
P.SetCV = SetCV

local function flushPending()
    local db = ns.db
    if InCombatLockdown() then return end
    for name, value in pairs(db.pending) do
        local ok, res = pcall(SetCVar, name, value)
        if not (ok and res ~= false) then ns.Diag.Log("abandon après combat : " .. name) end
    end
    wipe(db.pending)
end

-- Valeur photo d'une ligne pour un profil (nil = ligne inactive)
-- Photo value of a row for a profile (nil = inactive)
local function rowValue(row, prof)
    local item, value = row[1], row[3]
    if item:sub(1, 3) == "fx_" then
        local fx = item:sub(4)
        if fx == "weather" then
            if prof.fx.weather == 1 then return 1 elseif prof.fx.weather == 2 then return 0 end
            return nil
        end
        if not prof.fx[fx] then return nil end
        if value == "shoulder" then return (ns.db.camera.shoulderSide or 1) < 0 and -1.2 or 1.2 end
        return value
    end
    if prof.hide[item] then return value end
    return nil
end
P.RowValue = rowValue

-- La fenêtre d'avertissement des réglages expérimentaux est masquée par l'add-on
-- quand la vue par-dessus l'épaule est utilisée. / Suppress the experimental popup.
local function quietExperimental()
    if P.quiet then return end
    P.quiet = true
    pcall(function() UIParent:UnregisterEvent("EXPERIMENTAL_CVAR_CONFIRMATION_NEEDED") end)
end

-- -----------------------------------------------------------------------------
-- Interface (UIParent)
-- -----------------------------------------------------------------------------
P.applying = false
P.pendingUI = nil

local function hideUI()
    P.applying = true
    if InCombatLockdown() then
        UIParent:SetAlpha(0)
        P.pendingUI = "hide"
    else
        UIParent:Hide()
        P.pendingUI = nil
    end
    P.applying = false
end

local function showUI()
    P.applying = true
    UIParent:SetAlpha(1)
    if not UIParent:IsShown() then
        if InCombatLockdown() then
            P.pendingUI = "show"
        else
            UIParent:Show()
            P.pendingUI = nil
        end
    else
        P.pendingUI = nil
    end
    P.applying = false
end

function P.Sound(kind)
    if not ns.db.sound or not PlaySound then return end
    local kit = SOUNDKIT or {}
    local id = ({
        on = kit.IG_MAINMENU_OPTION_CHECKBOX_ON or 856,
        off = kit.IG_MAINMENU_OPTION_CHECKBOX_OFF or 857,
        shot = kit.IG_CHAT_EMOTE_BUTTON or 1115,
    })[kind]
    if id then pcall(PlaySound, id, "Master") end
end

-- -----------------------------------------------------------------------------
-- Entrée / sortie / enter / leave
-- -----------------------------------------------------------------------------
function P.IsActive() return ns.db and ns.db.active or false end
function P.ActiveProfile() return ns.db.active and ns.db.activeProfile or nil end

local function applyProfile(prof)
    local db = ns.db
    for _, row in ipairs(P.CVARS) do
        local value = rowValue(row, prof)
        if value ~= nil then
            local current = GetCV(row[2])
            if current ~= nil then
                if row[2]:find("^test_") then quietExperimental() end
                if db.saved[row[2]] == nil then db.saved[row[2]] = current end
                SetCV(row[2], value)
            end
        end
    end
end

function P.Enter(source, profileId)
    local db = ns.db
    if not db or db.active then return end
    local prof, id = PR.Get(profileId or PR.Main())
    wipe(db.saved)
    applyProfile(prof)
    db.active = true
    db.activeProfile = id
    db.uiHidden = false
    if source == "altz" then
        db.uiHidden = true
    elseif prof.hide.ui then
        hideUI()
        db.uiHidden = true
    end
    if prof.fx.zoom and ns.Effects then ns.Effects.ZoomOut() end
    if ns.Effects then ns.Effects.Start(prof) end
    ns.Diag.Count("toggles")
    ns.Diag.Log("entrée (" .. tostring(source) .. ", " .. id .. ")")
    if source ~= "shot" then P.Sound("on") end
    if InCombatLockdown() and next(db.pending) then
        U.Print(TR("en combat : barres de vie et ciblage doux masqués à la sortie du combat."))
    end
    ns.Fire("STATE_CHANGED", true)
end

function P.Leave(source)
    local db = ns.db
    if not db or not db.active then return end
    if ns.Effects then ns.Effects.Stop() end
    for name, value in pairs(db.saved) do SetCV(name, value) end
    wipe(db.saved)
    if ns.Effects then ns.Effects.ZoomBack() end
    db.active = false
    db.activeProfile = nil
    if db.uiHidden and source ~= "external" then showUI() end
    db.uiHidden = false
    ns.Diag.Count("toggles")
    ns.Diag.Log("sortie (" .. tostring(source) .. ")")
    if source ~= "shot" then P.Sound("off") end
    if P.pendingUI == "show" then
        U.Print(TR("en combat : l'interface sera réaffichée à la sortie du combat."))
    end
    ns.Fire("STATE_CHANGED", false)
end

-- Bascule avec un profil : même profil = sortie ; autre profil = changement.
-- Toggle with a profile: same profile = leave; other profile = switch.
function P.Toggle(source, profileId)
    profileId = profileId or PR.Main()
    if P.IsActive() then
        local current = ns.db.activeProfile
        P.Leave(source)
        if current ~= profileId then P.Enter(source, profileId) end
    else
        P.Enter(source, profileId)
    end
end

-- Réapplique après un changement de réglage pendant le mode photo.
function P.Refresh()
    local db = ns.db
    if not db.active then return end
    local id = db.activeProfile
    local prof = PR.Get(id)
    if ns.Effects then ns.Effects.Stop() end
    local uiWasHidden = db.uiHidden
    for name, value in pairs(db.saved) do SetCV(name, value) end
    wipe(db.saved)
    applyProfile(prof)
    if prof.hide.ui and not uiWasHidden then hideUI(); db.uiHidden = true
    elseif not prof.hide.ui and uiWasHidden then showUI(); db.uiHidden = false end
    if ns.Effects then ns.Effects.Start(prof) end
end

-- -----------------------------------------------------------------------------
-- Actions et raccourcis / actions and key bindings
-- Les actions « sûres » passent par un bouton sécurisé (efface la cible).
-- -----------------------------------------------------------------------------
P.ACTIONS = {
    TOGGLE = { label = "Activer / désactiver le mode photo", secure = true },
    SHOT = { label = "Prendre la photo", secure = true },
    GRID = { label = "Afficher / masquer la grille" },
    P_BALADE = { label = "Profil Balade", secure = true, profile = "balade" },
    P_CINEMA = { label = "Profil Cinéma", secure = true, profile = "cinema" },
    P_PAYSAGE = { label = "Profil Paysage", secure = true, profile = "paysage" },
    P_PERSO1 = { label = "Profil Personnel 1", secure = true, profile = "perso1" },
    P_PERSO2 = { label = "Profil Personnel 2", secure = true, profile = "perso2" },
    VIEW1 = { label = "Aller à la vue 1", view = 1 },
    VIEW2 = { label = "Aller à la vue 2", view = 2 },
    VIEW3 = { label = "Aller à la vue 3", view = 3 },
    VIEW4 = { label = "Aller à la vue 4", view = 4 },
}
P.ACTION_ORDER = { "TOGGLE", "SHOT", "GRID", "P_BALADE", "P_CINEMA", "P_PAYSAGE", "P_PERSO1", "P_PERSO2",
                   "VIEW1", "VIEW2", "VIEW3", "VIEW4" }
P.BINDING = "SHADSUNPHOTOMODE_TOGGLE"   -- compatibilité 1.1.0

function P.BindingName(action) return "SHADSUNPHOTOMODE_" .. action end

-- Exécute une action (raccourci, bouton, commande) / run an action
function P.Run(action, source)
    local a = P.ACTIONS[action]
    if not a then return end
    source = source or "key"
    if action == "TOGGLE" then P.Toggle(source)
    elseif action == "SHOT" then ns.Capture.Shot(source)
    elseif action == "GRID" then ns.Effects.ToggleGrid()
    elseif a.profile then P.Toggle(source, a.profile)
    elseif a.view then ns.Effects.GoView(a.view) end
end

-- Appelée par Bindings.xml (secours si le bouton sécurisé n'a pas la touche)
-- Called by Bindings.xml (fallback when the secure button has no key)
function ShadsunPhotoMode_Binding(action)
    local ok, err = pcall(P.Run, action, "binding")
    if not ok then ns.Diag.Error("binding " .. tostring(action), err) end
end
-- Compatibilité 1.1.0 / 1.1.0 compatibility
function ShadsunPhotoMode_Toggle() ShadsunPhotoMode_Binding("TOGGLE") end

P.buttons = {}
local function makeSecure(action)
    local name = "ShadsunPhotoModeButton" .. (action == "TOGGLE" and "" or action)
    local b = CreateFrame("Button", name, nil, "SecureActionButtonTemplate")
    b:SetAttribute("type", "macro")
    b:SetAttribute("macrotext", "/cleartarget")
    b:RegisterForClicks("AnyUp", "AnyDown")
    -- Une touche envoie un appui ET un relâchement : on n'agit que sur celui que
    -- le jeu utilise (CVar ActionButtonUseKeyDown).
    b:SetScript("PreClick", function(self, _, down)
        if down ~= nil then
            local useDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
            if (down and true or false) ~= (useDown and true or false) then return end
        end
        local ok, err = pcall(P.Run, action, "key")
        if not ok then ns.Diag.Error("action " .. action, err) end
        if not InCombatLockdown() then
            local prof = ns.db.active and PR.Get(ns.db.activeProfile)
            local clear = prof and prof.hide.target
            self:SetAttribute("macrotext", clear and "/cleartarget" or "")
        end
    end)
    b.buttonName = name
    P.buttons[action] = b
end
for _, action in ipairs(P.ACTION_ORDER) do
    if P.ACTIONS[action].secure then makeSecure(action) end
end
P.button = P.buttons.TOGGLE

function P.Keys(action) return { GetBindingKey(P.BindingName(action or "TOGGLE")) } end

function P.KeyText(action)
    local keys = P.Keys(action)
    if #keys == 0 then return TR("aucune") end
    local out = {}
    for i, k in ipairs(keys) do out[i] = (GetBindingText and GetBindingText(k, "KEY_")) or k end
    return table.concat(out, ", ")
end

local signatures = {}
P.overrideKeys = nil
function P.UpdateOverride()
    if InCombatLockdown() then P.pendingBind = true; return end
    P.pendingBind = nil
    local changed, all = false, {}
    for _, action in ipairs(P.ACTION_ORDER) do
        local b = P.buttons[action]
        if b then
            local keys = P.Keys(action)
            local sig = table.concat(keys, "|")
            if sig ~= "" then all[#all + 1] = action .. "=" .. sig end
            if sig ~= signatures[action] then
                signatures[action] = sig
                ClearOverrideBindings(b)
                for _, key in ipairs(keys) do
                    SetOverrideBindingClick(b, true, key, b.buttonName, "LeftButton")
                end
                changed = true
            end
        end
    end
    P.overrideKeys = (#all > 0) and table.concat(all, " ") or nil
    if changed then ns.Fire("BINDING_CHANGED") end
end

-- Attribue une touche à une action (remplace les précédentes).
-- Renvoie ok, action remplacée (libellé), erreur.
function P.SetKey(action, combo)
    if combo == nil then action, combo = "TOGGLE", action end   -- compatibilité
    if InCombatLockdown() then return false, nil, TR("impossible en combat.") end
    if type(combo) ~= "string" or combo == "" then return false end
    local binding = P.BindingName(action)
    local previous = GetBindingAction(combo)
    for _, old in ipairs(P.Keys(action)) do SetBinding(old) end
    local ok = SetBinding(combo, binding)
    if ok == false then return false, nil, TR("le jeu a refusé cette touche.") end
    if SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
    P.UpdateOverride()
    if previous and previous ~= "" and previous ~= binding then
        local label = (GetBindingName and GetBindingName(previous)) or previous
        return true, label
    end
    return true
end

function P.ClearKey(action)
    if InCombatLockdown() then return false end
    for _, old in ipairs(P.Keys(action)) do SetBinding(old) end
    if SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
    P.UpdateOverride()
    return true
end

-- Libellés de la liste des raccourcis du jeu (langue choisie : appliquée au
-- chargement des réglages) / keybinding list labels
BINDING_HEADER_SHADSUNPHOTOMODE = "Shadsun Photo Mode"
local function setBindingLabels()
    for _, action in ipairs(P.ACTION_ORDER) do
        _G["BINDING_NAME_" .. P.BindingName(action)] = TR(P.ACTIONS[action].label)
    end
end
setBindingLabels()
ns.OnInit(setBindingLabels)

-- Secours : remet ces CVars aux valeurs Blizzard / rescue: Blizzard defaults
function P.ResetDefaults()
    if P.IsActive() then P.Leave("command") end
    local n = 0
    for _, row in ipairs(P.CVARS) do
        if row[1]:sub(1, 3) ~= "fx_" and GetCV(row[2]) ~= nil and GetCVarDefault then
            local ok, def = pcall(GetCVarDefault, row[2])
            if ok and def ~= nil then SetCV(row[2], def); n = n + 1 end
        end
    end
    return n
end

-- -----------------------------------------------------------------------------
-- Cycle de vie / lifecycle
-- -----------------------------------------------------------------------------
ns.OnLogin(function()
    local db = ns.db
    if db.active then
        for name, value in pairs(db.saved) do SetCV(name, value) end
        wipe(db.saved)
        db.active, db.activeProfile, db.uiHidden, db.savedZoom = false, nil, false, nil
        U.Print(TR("mode photo interrompu (rechargement) : vos réglages ont été restaurés."))
    end
    flushPending()
    P.UpdateOverride()
    UIParent:HookScript("OnShow", function()
        if P.applying then return end
        if ns.db.active then P.Leave("external") end
    end)
    UIParent:HookScript("OnHide", function()
        if P.applying then return end
        if ns.db.altz and not ns.db.active then P.Enter("altz") end
    end)
end)

ns.RegisterEvent("PLAYER_LOGOUT", function()
    local db = ns.db
    if db and db.active then
        for name, value in pairs(db.saved) do pcall(SetCVar, name, value) end
    end
end)

-- Début de combat : le verrouillage n'est pas encore actif pendant cet
-- événement, la sortie complète (interface comprise) est donc possible.
-- Combat start: lockdown is not active yet during this event.
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
    if ns.db.active and ns.db.combatExit then
        P.Leave("combat")
        U.Print(TR("combat : mode photo désactivé."))
    end
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    flushPending()
    if P.pendingUI == "hide" and ns.db.active then
        P.applying = true; UIParent:Hide(); UIParent:SetAlpha(1); P.applying = false
    elseif P.pendingUI == "show" and not ns.db.active then
        P.applying = true; UIParent:Show(); UIParent:SetAlpha(1); P.applying = false
    end
    P.pendingUI = nil
    if P.pendingBind then P.UpdateOverride() end
end)

ns.RegisterEvent("UPDATE_BINDINGS", function()
    if ns.loggedIn then P.UpdateOverride() end
end)
