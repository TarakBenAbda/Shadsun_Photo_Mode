-- =============================================================================
-- Shadsun Photo Mode — UI/Minimap.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Bouton de minicarte standard (LibDataBroker + LibDBIcon, comme Shadsun
--      Gold Lens et Questie) et entrée du compartiment d'add-ons.
--      Clic gauche : configuration · Clic droit : activer / désactiver.
-- EN : Standard LDB/LibDBIcon minimap button + addon compartment.
--      Left click: configuration · Right click: toggle photo mode.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local MM = {}
ns.Minimap = MM

local function onClick(button)
    if button == "RightButton" then ns.Photo.Toggle("minimap") else ns.UI.Toggle() end
end

local function tooltip(tt)
    tt:AddLine(U.Color(U.colors.title, ns.title) .. " " .. U.Color(U.colors.dim, ns.version))
    tt:AddLine(ns.Photo.IsActive() and U.Color(U.colors.on, TR("Mode photo actif : %s", ns.Profiles.Name(ns.db.activeProfile)))
        or U.Color(U.colors.dim, TR("Mode photo inactif")))
    tt:AddLine(TR("Raccourci : %s", ns.Photo.KeyText("TOGGLE")), 1, 1, 1)
    tt:AddLine(TR("Photo : %s", ns.Photo.KeyText("SHOT")), 1, 1, 1)
    tt:AddLine(TR("Clic gauche : configuration"), 1, 1, 1)
    tt:AddLine(TR("Clic droit : activer / désactiver"), 1, 1, 1)
    tt:AddLine(TR("Glisser : déplacer autour de la minicarte"), 0.7, 0.7, 0.7)
    tt:AddLine(TR(ns.signature), 0.55, 0.55, 0.55)
end

function MM.Apply()
    local icon = LibStub and LibStub("LibDBIcon-1.0", true)
    if not icon or not icon:IsRegistered("ShadsunPhotoMode") then return end
    icon:Refresh("ShadsunPhotoMode", ns.db.minimap)
    if ns.db.minimap.hide then icon:Hide("ShadsunPhotoMode") else icon:Show("ShadsunPhotoMode") end
end

ns.OnLogin(function()
    local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
    local icon = LibStub and LibStub("LibDBIcon-1.0", true)
    if not (ldb and icon) then
        ns.Diag.Log("LibDataBroker/LibDBIcon indisponibles : pas de bouton de minicarte.")
        return
    end
    local obj = ldb:NewDataObject("ShadsunPhotoMode", {
        type = "launcher", text = ns.title, icon = ns.icon,
        OnClick = function(_, button)
            local ok, err = pcall(onClick, button)
            if not ok then ns.Diag.Error("minimap", err) end
        end,
        OnTooltipShow = function(tt) pcall(tooltip, tt) end,
    })
    if obj and not icon:IsRegistered("ShadsunPhotoMode") then
        icon:Register("ShadsunPhotoMode", obj, ns.db.minimap)
    end
    MM.Apply()
end)

-- Compartiment d'add-ons (déclaré dans le .toc) / addon compartment (.toc)
function ShadsunPhotoMode_OnAddonCompartmentClick(_, buttonName)
    local button = type(buttonName) == "table" and buttonName.buttonName or buttonName
    onClick(button)
end
function ShadsunPhotoMode_OnAddonCompartmentEnter(_, frame)
    GameTooltip:SetOwner(frame or UIParent, "ANCHOR_LEFT")
    tooltip(GameTooltip)
    GameTooltip:Show()
end
function ShadsunPhotoMode_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end
