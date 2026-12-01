-- =============================================================================
-- Shadsun Photo Mode — Core/Profiles.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Profils préenregistrés et modifiables. « Intégral » est le mode d'origine
--      (touche principale) : tout masqué, aucun effet. Les autres profils
--      ajoutent des effets (bandes cinéma, graphismes, météo, caméra) et ont
--      leur propre raccourci facultatif.
-- EN : Built-in, editable profiles. "Full" is the original mode (main key).
-- =============================================================================
local _, ns = ...
local PR = {}
ns.Profiles = PR

-- Ordre d'affichage / display order
PR.IDS = { "integral", "balade", "cinema", "paysage", "perso1", "perso2" }
PR.NAMES = {
    integral = "Intégral", balade = "Balade", cinema = "Cinéma",
    paysage = "Paysage", perso1 = "Personnel 1", perso2 = "Personnel 2",
}
PR.DESC = {
    integral = "Le mode d'origine : tout est masqué, rien d'autre ne change.",
    balade = "Noms, barres de vie et repères masqués ; l'interface reste visible.",
    cinema = "Tout masqué, bandes cinéma, graphismes au maximum, météo réduite.",
    paysage = "Tout masqué, caméra reculée au maximum, météo coupée, graphismes au maximum, rotation automatique.",
    perso1 = "Profil libre à composer.",
    perso2 = "Profil libre à composer.",
}

-- Éléments masquables / hideable items (clé de chaque case)
PR.HIDE_KEYS = { "ui", "own", "guild", "players", "npcs", "hostile", "pets",
                 "plates", "soft", "selfhl", "target", "circles", "fct", "bubbles", "cursor" }

-- Effets / effects : weather = 0 (inchangée) | 1 (réduite) | 2 (coupée)
PR.FX_KEYS = { "letterbox", "grid", "graphics", "zoom", "shoulder", "rotate" }

local function allHidden()
    local t = {}
    for _, k in ipairs(PR.HIDE_KEYS) do t[k] = true end
    return t
end
local function noFx()
    return { letterbox = false, grid = false, graphics = false, zoom = false,
             shoulder = false, rotate = false, weather = 0 }
end

function PR.Default(id)
    local p = { hide = allHidden(), fx = noFx() }
    if id == "balade" then
        p.hide.ui, p.hide.target, p.hide.fct, p.hide.bubbles, p.hide.cursor = false, false, false, false, false
    elseif id == "cinema" then
        p.fx.letterbox, p.fx.graphics, p.fx.weather = true, true, 1
    elseif id == "paysage" then
        p.fx.zoom, p.fx.graphics, p.fx.weather, p.fx.rotate = true, true, 2, true
    end
    return p
end

-- Complète un profil enregistré sans écraser les choix / fill missing keys
function PR.Fill(id, p)
    local d = PR.Default(id)
    p = type(p) == "table" and p or {}
    p.hide = type(p.hide) == "table" and p.hide or {}
    p.fx = type(p.fx) == "table" and p.fx or {}
    for k, v in pairs(d.hide) do if p.hide[k] == nil then p.hide[k] = v end end
    for k, v in pairs(d.fx) do if p.fx[k] == nil then p.fx[k] = v end end
    if p.fx.weather ~= 0 and p.fx.weather ~= 1 and p.fx.weather ~= 2 then p.fx.weather = 0 end
    return p
end

function PR.Get(id)
    local db = ns.db
    if not PR.NAMES[id] then id = "integral" end
    db.profiles[id] = PR.Fill(id, db.profiles[id])
    return db.profiles[id], id
end

function PR.Reset(id)
    ns.db.profiles[id] = PR.Default(id)
end

function PR.Name(id) return ns.T(PR.NAMES[id] or id) end

-- Profil de la touche principale / main key profile
function PR.Main()
    local id = ns.db.mainProfile
    if not PR.NAMES[id] then id = "integral" end
    return id
end
