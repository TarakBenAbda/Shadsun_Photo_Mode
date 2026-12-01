-- =============================================================================
-- Shadsun Photo Mode — Core/Database.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Réglages enregistrés (ShadsunPhotoModeDB, commun au compte) : valeurs
--      par défaut fusionnées sans écraser, schéma et migrations
--      (1.0.0 → 1.1.0 → 1.2.0).
-- EN : Saved settings (account-wide): merged defaults, schema, migrations.
-- =============================================================================
local _, ns = ...
local DB = {}
ns.DB = DB

DB.SCHEMA = 3

local DEFAULTS = {
    schema = DB.SCHEMA,
    lang = "auto",          -- auto | fr | en
    altz = false,           -- Alt+Z déclenche aussi le mode photo
    combatExit = true,      -- sortie automatique au début d'un combat
    sound = true,           -- son discret à l'activation et à la photo
    mainProfile = "integral",
    profiles = {},
    camera = { rotateDelay = 20, rotateSpeed = 2, shoulderSide = 1, views = {} },
    capture = {},           -- format et qualité : lus dans le jeu (CVars)
    journal = {},           -- carnet de photos
    minimap = { hide = false, minimapPos = 200 },
    windows = {},
    active = false,         -- mode photo en cours (survit à un rechargement)
    activeProfile = nil,
    uiHidden = false,
    saved = {},             -- valeurs d'origine des CVars
    savedZoom = nil,
    pending = {},           -- CVars à appliquer après le combat
}

local function merge(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            merge(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local function migrate(db)
    local schema = db.schema or 1
    -- 1.0.0 → 1.1.0 : db.groups (8 groupes) devient db.hide (13 éléments)
    if schema < 2 and type(db.groups) == "table" then
        local g = db.groups
        db.hide = db.hide or {}
        for _, k in ipairs({ "ui", "target", "plates", "soft", "circles", "fct", "bubbles" }) do
            if g[k] ~= nil then db.hide[k] = g[k] and true or false end
        end
        if g.names ~= nil then
            for _, k in ipairs({ "own", "guild", "players", "npcs", "hostile", "pets" }) do
                db.hide[k] = g.names and true or false
            end
        end
        db.groups = nil
    end
    -- 1.1.0 → 1.2.0 : db.hide devient le profil « Intégral » (choix conservés)
    if schema < 3 and type(db.hide) == "table" then
        db.profiles = type(db.profiles) == "table" and db.profiles or {}
        db.profiles.integral = { hide = db.hide }
        db.hide = nil
        DB.migrated = true
    end
    db.schema = DB.SCHEMA
end

function DB.Init()
    ShadsunPhotoModeDB = type(ShadsunPhotoModeDB) == "table" and ShadsunPhotoModeDB or {}
    local db = ShadsunPhotoModeDB
    migrate(db)
    merge(db, DEFAULTS)
    if db.lang ~= "fr" and db.lang ~= "en" then db.lang = "auto" end
    db.active = db.active and true or false
    ns.db = db
    for _, id in ipairs(ns.Profiles.IDS) do ns.Profiles.Get(id) end
    ns.ApplyLanguage()
end

ns.OnInit(DB.Init)
