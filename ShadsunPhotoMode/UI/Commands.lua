-- =============================================================================
-- Shadsun Photo Mode — UI/Commands.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Commandes /spm et /shadsunphoto, avec aide.
-- EN : /spm and /shadsunphoto commands, with help.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local P = ns.Photo

local function onOff(arg)
    if arg == "on" or arg == "1" or arg == "oui" then return true end
    if arg == "off" or arg == "0" or arg == "non" then return false end
    return nil
end

local function help()
    U.Print(TR("commandes :"))
    print(TR("  /spm : activer / désactiver le mode photo (sans effacer la cible)"))
    print(TR("  /spm config : fenêtre de configuration (touche, éléments, options)"))
    print(TR("  /spm photo : prendre la photo"))
    print(TR("  /spm grille : afficher / masquer la grille des tiers"))
    print(TR("  /spm profil balade|cinema|paysage|perso1|perso2 : basculer avec ce profil"))
    print(TR("  /spm carnet : carnet de photos"))
    print(TR("  /spm diag : rapport de diagnostic à copier"))
    print(TR("  /spm scan [motif] : réglages d'affichage présents dans le client"))
    print(TR("  /spm altz on|off : Alt+Z active aussi le mode photo"))
    print(TR("  /spm minimap on|off : bouton de la minicarte"))
    print(TR("  /spm defauts : remet noms et barres de vie aux valeurs Blizzard (secours)"))
    print(TR("  /spm lang auto|fr|en : langue de l'add-on (après rechargement)"))
end

SLASH_SHADSUNPHOTOMODE1 = "/spm"
SLASH_SHADSUNPHOTOMODE2 = "/shadsunphoto"
SlashCmdList.SHADSUNPHOTOMODE = function(msg)
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    rest = rest or ""
    if cmd == "" or cmd == "toggle" then
        P.Toggle("command")
    elseif cmd == "on" then
        P.Enter("command")
    elseif cmd == "off" then
        P.Leave("command")
    elseif cmd == "config" or cmd == "options" then
        ns.UI.Show()
    elseif cmd == "photo" or cmd == "shot" then
        ns.Capture.Shot("command")
    elseif cmd == "grille" or cmd == "grid" then
        ns.Effects.ToggleGrid()
    elseif cmd == "profil" or cmd == "profile" then
        local id = rest:lower()
        if ns.Profiles.NAMES[id] then P.Toggle("command", id) else help() end
    elseif cmd == "carnet" or cmd == "journal" then
        ns.UI.Show("journal")
    elseif cmd == "diag" or cmd == "status" then
        local text = ns.Diag.Report()
        if P.IsActive() and UIParent:GetAlpha() == 0 or not UIParent:IsShown() then print(text) else ns.UI.ShowReport("Diagnostic", text) end
    elseif cmd == "scan" then
        local text = ns.Diag.Scan(rest)
        if P.IsActive() and UIParent:GetAlpha() == 0 or not UIParent:IsShown() then print(text) else ns.UI.ShowReport("Scan des CVars", text) end
    elseif cmd == "altz" then
        local v = onOff(rest:lower())
        if v ~= nil then ns.db.altz = v; ns.Fire("SETTINGS_CHANGED") end
        U.Print("Alt+Z : " .. (ns.db.altz and "on" or "off"))
    elseif cmd == "minimap" then
        local v = onOff(rest:lower())
        if v ~= nil then ns.db.minimap.hide = not v; ns.Minimap.Apply(); ns.Fire("SETTINGS_CHANGED") end
        U.Print(TR("bouton de la minicarte : %s", ns.db.minimap.hide and "off" or "on"))
    elseif cmd == "defauts" or cmd == "defaults" or cmd == "reset" then
        U.Print(TR("%d réglage(s) remis à la valeur Blizzard par défaut.", P.ResetDefaults()))
    elseif cmd == "lang" then
        local l = rest:lower()
        if l == "auto" or l == "fr" or l == "en" then
            ns.db.lang = l
            U.Print(TR("langue : %s (tapez /reload pour appliquer)", l))
        else
            U.Print(TR("langue : %s", ns.db.lang))
        end
    else
        help()
    end
end
