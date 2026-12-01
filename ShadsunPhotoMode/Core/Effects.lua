-- =============================================================================
-- Shadsun Photo Mode — Core/Effects.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Effets du mode photo : bandes cinéma, grille des tiers, curseur masqué
--      par la vue à la souris (MouselookStart), rotation automatique, recul et
--      vues enregistrées. Les cadres d'effets sont attachés à WorldFrame : ils
--      restent visibles quand l'interface (UIParent) est masquée.
-- EN : Photo mode effects (letterbox, rule-of-thirds grid, experimental cursor
--      hiding, auto rotation, zoom, saved views). Frames hang off WorldFrame.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local E = {}
ns.Effects = E

local LETTERBOX = 0.11       -- hauteur de chaque bande (part de l'écran)
local overlay, grid
local state = { gridOn = false, letterbox = false, cursor = false, rotate = false }
E.state = state

-- -----------------------------------------------------------------------------
-- Cadres / frames
-- -----------------------------------------------------------------------------
local function line(parent, horizontal)
    local t = parent:CreateTexture(nil, "OVERLAY")
    t:SetColorTexture(1, 1, 1, 0.45)
    if horizontal then t:SetHeight(1) else t:SetWidth(1) end
    return t
end

local function build()
    if overlay then return end
    overlay = CreateFrame("Frame", "ShadsunPhotoModeOverlay", WorldFrame)
    overlay:SetAllPoints(WorldFrame)
    overlay:SetFrameStrata("BACKGROUND")
    overlay.top = overlay:CreateTexture(nil, "ARTWORK")
    overlay.top:SetColorTexture(0, 0, 0, 1)
    overlay.top:SetPoint("TOPLEFT"); overlay.top:SetPoint("TOPRIGHT")
    overlay.bottom = overlay:CreateTexture(nil, "ARTWORK")
    overlay.bottom:SetColorTexture(0, 0, 0, 1)
    overlay.bottom:SetPoint("BOTTOMLEFT"); overlay.bottom:SetPoint("BOTTOMRIGHT")
    overlay:Hide()

    grid = CreateFrame("Frame", "ShadsunPhotoModeGrid", WorldFrame)
    grid:SetAllPoints(WorldFrame)
    grid:SetFrameStrata("BACKGROUND")
    grid.v1, grid.v2 = line(grid, false), line(grid, false)
    grid.h1, grid.h2 = line(grid, true), line(grid, true)
    grid:Hide()

end

local function layout()
    local w, h = WorldFrame:GetWidth() or 0, WorldFrame:GetHeight() or 0
    if w <= 0 or h <= 0 then w, h = 1920, 1080 end
    local band = math.floor(h * LETTERBOX + 0.5)
    overlay.top:SetHeight(band)
    overlay.bottom:SetHeight(band)
    local top, bottom = 0, 0
    if state.letterbox then top, bottom = band, band end
    local usable = h - top - bottom
    grid.v1:ClearAllPoints(); grid.v1:SetPoint("TOP", grid, "TOPLEFT", w / 3, -top); grid.v1:SetHeight(usable)
    grid.v2:ClearAllPoints(); grid.v2:SetPoint("TOP", grid, "TOPLEFT", 2 * w / 3, -top); grid.v2:SetHeight(usable)
    grid.h1:ClearAllPoints(); grid.h1:SetPoint("LEFT", grid, "TOPLEFT", 0, -(top + usable / 3)); grid.h1:SetWidth(w)
    grid.h2:ClearAllPoints(); grid.h2:SetPoint("LEFT", grid, "TOPLEFT", 0, -(top + 2 * usable / 3)); grid.h2:SetWidth(w)
end

-- -----------------------------------------------------------------------------
-- Grille / grid
-- -----------------------------------------------------------------------------
function E.SetGrid(on)
    build()
    state.gridOn = on and true or false
    layout()
    grid:SetShown(state.gridOn)
end

function E.ToggleGrid()
    E.SetGrid(not state.gridOn)
end

function E.GridShown() return grid and grid:IsShown() or false end

-- Retire la grille le temps d'une photo / hide the grid for a shot
function E.HideForShot()
    if grid then grid:Hide() end
end
function E.AfterShot()
    if grid and state.gridOn then grid:Show() end
end

-- -----------------------------------------------------------------------------
-- Curseur : vue à la souris / cursor: mouselook
-- Le jeu ignore la transparence des curseurs personnalisés (carré noir) : le
-- curseur est donc masqué en passant en vue à la souris, comme en maintenant
-- le clic droit. Bouger la souris fait alors tourner la vue.
-- Custom cursors ignore transparency, so the cursor is hidden with mouselook.
-- -----------------------------------------------------------------------------
function E.MouselookOn()
    if not MouselookStart then return false end
    local ok = pcall(MouselookStart)
    E.mouselook = ok and (not IsMouselooking or IsMouselooking()) or false
    if not ok then ns.Diag.Log("vue à la souris refusée par le jeu") end
    return E.mouselook
end

function E.MouselookOff()
    if E.mouselook or (IsMouselooking and IsMouselooking()) then
        pcall(MouselookStop)
    end
    E.mouselook = false
end

-- -----------------------------------------------------------------------------
-- Boucle d'inactivité : curseur et rotation / idle loop: cursor and rotation
-- -----------------------------------------------------------------------------
local idleFrame = CreateFrame("Frame")
local lastX, lastY, idle, rotating = 0, 0, 0, false

local function stopRotation()
    if rotating then pcall(MoveViewLeftStop); rotating = false end
end

local function playerMoving()
    if GetUnitSpeed then
        local ok, speed = pcall(GetUnitSpeed, "player")
        if ok and type(speed) == "number" and speed > 0 then return true end
    end
    return false
end

local function onUpdate(_, elapsed)
    local x, y = GetCursorPosition()
    local moved = math.abs(x - lastX) + math.abs(y - lastY) > 2
    lastX, lastY = x, y
    if moved or playerMoving() then
        idle = 0
        stopRotation()
        return
    end
    idle = idle + elapsed
    if state.rotate and not rotating and idle >= (ns.db.camera.rotateDelay or 20) then
        local speeds = { 0.02, 0.05, 0.1 }
        local ok = pcall(MoveViewLeftStart, speeds[ns.db.camera.rotateSpeed or 2] or 0.05)
        rotating = ok
        if not ok then ns.Diag.Log("rotation refusée par le jeu") end
    end
end

E.Tick = function(dt) onUpdate(nil, dt) end   -- tests hors jeu / offline tests

local function updateLoop()
    if state.rotate then
        lastX, lastY = GetCursorPosition()
        idle = 0
        idleFrame:SetScript("OnUpdate", onUpdate)
    else
        idleFrame:SetScript("OnUpdate", nil)
    end
end

-- -----------------------------------------------------------------------------
-- Démarrage / arrêt avec le mode photo / start / stop with photo mode
-- -----------------------------------------------------------------------------
function E.Start(prof)
    build()
    state.letterbox = prof.fx.letterbox and true or false
    state.cursor = prof.hide.cursor and true or false
    state.rotate = prof.fx.rotate and true or false
    overlay:SetShown(state.letterbox)
    if state.cursor then E.MouselookOn() end
    state.gridOn = prof.fx.grid and true or false
    layout()
    grid:SetShown(state.gridOn)
    updateLoop()
end

function E.Stop()
    if not overlay then return end
    stopRotation()
    E.MouselookOff()
    state.letterbox, state.cursor, state.rotate, state.gridOn = false, false, false, false
    overlay:Hide()
    grid:Hide()
    updateLoop()
end

-- -----------------------------------------------------------------------------
-- Caméra : recul et vues / camera: zoom and views
-- -----------------------------------------------------------------------------
function E.ZoomOut()
    if not (GetCameraZoom and CameraZoomOut) then return end
    local ok, z = pcall(GetCameraZoom)
    if ok and type(z) == "number" then
        ns.db.savedZoom = z
        pcall(CameraZoomOut, 50)
    end
end

function E.ZoomBack()
    local z = ns.db.savedZoom
    ns.db.savedZoom = nil
    if not (z and GetCameraZoom and CameraZoomIn) then return end
    local ok, now = pcall(GetCameraZoom)
    if ok and type(now) == "number" and now > z then pcall(CameraZoomIn, now - z) end
end

-- Vues 2 à 5 du jeu = vues 1 à 4 de l'add-on (la vue 1 du jeu est la vue
-- à la première personne). / Game views 2-5 = add-on views 1-4.
function E.SaveView(n)
    if not SaveView then return false end
    local ok = pcall(SaveView, n + 1)
    if ok then ns.db.camera.views[n] = true end
    return ok
end

function E.GoView(n)
    if not SetView then return false end
    if not ns.db.camera.views[n] then
        U.Print(TR("vue %d : aucune vue enregistrée.", n))
        return false
    end
    return (pcall(SetView, n + 1))
end
