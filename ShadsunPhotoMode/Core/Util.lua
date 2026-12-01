-- =============================================================================
-- Shadsun Photo Mode — Core/Util.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Utilitaires : couleurs, messages dans la discussion.
-- EN : Utilities: colours, chat messages.
-- =============================================================================
local _, ns = ...
local U = {}
ns.U = U

U.colors = {
    title = "ff66ccff",
    on = "ff40ff40",
    off = "ffff6060",
    dim = "ff9a9a9a",
    gold = "ffe6c066",
}

function U.Color(hex, text)
    return "|c" .. hex .. tostring(text) .. "|r"
end

function U.Print(msg)
    print("|c" .. U.colors.title .. ns.title .. "|r · " .. tostring(msg))
end
