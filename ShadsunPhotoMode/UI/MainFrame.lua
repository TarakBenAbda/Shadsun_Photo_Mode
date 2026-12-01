-- =============================================================================
-- Shadsun Photo Mode — UI/MainFrame.lua
-- Auteur : Tarak Ben Abda – novembre 2026
-- FR : Fenêtre de configuration à onglets (bouton de la minicarte, /spm config) :
--      Général (raccourcis, options, capture), Profils (éléments et effets),
--      Caméra (vues, rotation), Carnet (photos). Fenêtre de rapport copiable.
--      Entrée dans Options > AddOns.
-- EN : Tabbed configuration window, copyable report window, Options entry.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local W = ns.W
local P = ns.Photo
local PR = ns.Profiles
local UI = {}
ns.UI = UI

-- Taille standard pour tous les onglets, calée sur l'onglet le plus rempli (Profils).
-- One standard size for every tab, fitted to the fullest tab (Profiles).
local WIDTH, HEIGHT = 600, 500
local frame, report
local setStatus          -- défini plus bas / defined below
local pages, refreshers = {}, {}
local editing = "integral"     -- profil affiché dans l'onglet Profils

local function onRefresh(fn) refreshers[#refreshers + 1] = fn end

-- -----------------------------------------------------------------------------
-- Fenêtre de rapport / report window
-- -----------------------------------------------------------------------------
-- Le rapport est affiché par pages de 40 lignes : une zone de texte trop longue
-- peut rester vide dans le jeu. / Shown in 40-line pages: an overlong edit box
-- may render empty in game.
UI.REPORT_PAGE = 40
local function showReportPage()
    local lines, size = report.lines, UI.REPORT_PAGE
    local pagesN = math.max(1, math.ceil(#lines / size))
    report.page = math.max(1, math.min(report.page or 1, pagesN))
    local first = (report.page - 1) * size + 1
    local chunk = {}
    for i = first, math.min(#lines, first + size - 1) do chunk[#chunk + 1] = lines[i] end
    report.box:SetText(table.concat(chunk, "\n"))
    report.pageText:SetText(TR("Page %d / %d", report.page, pagesN))
    report.prev:SetEnabled(report.page > 1)
    report.nextB:SetEnabled(report.page < pagesN)
end

local function buildReport(page)
    local inner = WIDTH - 32
    report = {}
    UI.report = report
    local d = W.Button(page, "Diagnostic", 130, 22, function()
        UI.ShowReport("Diagnostic", ns.Diag.Report())
    end, "État, raccourcis et valeur de chaque réglage d'affichage, à copier.")
    d:SetPoint("TOPLEFT", 18, -76)
    local sc = W.Button(page, "Scan des CVars", 150, 22, function()
        local text = ns.Diag.Scan()
        UI.ShowReport("Scan des CVars", text)
        local _, n = text:gsub("\n", "")
        setStatus(TR("Scan : %d réglage(s) trouvé(s).", n), U.colors.on)
    end, "Liste les réglages d'affichage qui existent vraiment dans votre client.")
    sc:SetPoint("LEFT", d, "RIGHT", 6, 0)
    report.title = W.Text(page, "GameFontNormal", nil, "LEFT", inner)
    report.title:SetPoint("TOPLEFT", 18, -108)
    report.box = W.CopyBox(page, inner, 310)
    report.box:SetPoint("TOPLEFT", 16, -126)
    local yb = -126 - 310 - 8
    local sel = W.Button(page, "Tout sélectionner", 150, 22, function() report.box:SelectAll() end,
        "Sélectionne le texte de la page : copiez-le ensuite avec Ctrl+C.")
    sel:SetPoint("TOPLEFT", 18, yb)
    report.prev = W.Button(page, "Précédent", 100, 22, function() report.page = report.page - 1; showReportPage() end)
    report.prev:SetPoint("LEFT", sel, "RIGHT", 8, 0)
    report.nextB = W.Button(page, "Suivant", 100, 22, function() report.page = report.page + 1; showReportPage() end)
    report.nextB:SetPoint("LEFT", report.prev, "RIGHT", 4, 0)
    report.pageText = W.Text(page, "GameFontHighlightSmall", nil, "LEFT", 100)
    report.pageText:SetPoint("LEFT", report.nextB, "RIGHT", 8, 0)
    report.lines, report.page = { TR("Choisissez « Diagnostic » ou « Scan des CVars ».") }, 1
    showReportPage()
end

-- Affiche un texte dans l'onglet Diagnostic (plus de fenêtre séparée).
-- Shows a text in the Diagnostics tab (no separate window any more).
function UI.ShowReport(title, text)
    if not frame then UI.Show() end
    report.title:SetText(TR(title))
    report.lines = {}
    for line in (tostring(text or "") .. "\n"):gmatch("(.-)\n") do report.lines[#report.lines + 1] = line end
    report.page = 1
    showReportPage()
    if frame.tabs.current ~= "diag" then frame.tabs:Select("diag") end
    frame:Show()
    report.box:SelectAll()
end

-- -----------------------------------------------------------------------------
-- Capture d'une touche (partagée par toutes les lignes de raccourci)
-- Key capture (shared by every key row)
-- -----------------------------------------------------------------------------
local MODIFIERS = { LSHIFT = 1, RSHIFT = 1, LCTRL = 1, RCTRL = 1, LALT = 1, RALT = 1, UNKNOWN = 1 }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function comboOf(key)
    local prefix = ""
    if IsAltKeyDown() then prefix = prefix .. "ALT-" end
    if IsControlKeyDown() then prefix = prefix .. "CTRL-" end
    if IsShiftKeyDown() then prefix = prefix .. "SHIFT-" end
    return prefix .. key
end

function setStatus(msg, color)
    if frame then frame.status:SetText(msg and U.Color(color or U.colors.dim, msg) or "") end
end

local function stopCapture()
    if not frame or not frame.capturing then return end
    frame.capturing = nil
    frame.catcher:EnableKeyboard(false)
    frame.catcher:Hide()
    UI.Refresh()
end

local function finishCapture(combo)
    local action = frame.capturing
    stopCapture()
    local ok, replaced, err = P.SetKey(action, combo)
    local key = (GetBindingText and GetBindingText(combo, "KEY_")) or combo
    if ok then
        if replaced then
            setStatus(TR("Touche %s attribuée. Elle était utilisée par : %s.", key, replaced), U.colors.gold)
        else
            setStatus(TR("Touche %s attribuée.", key), U.colors.on)
        end
    else
        setStatus(TR("Touche non attribuée : %s", err or TR("raison inconnue.")), U.colors.off)
    end
    UI.Refresh()
end

local function startCapture(action)
    if InCombatLockdown() then setStatus(TR("Impossible de changer la touche en combat."), U.colors.off) return end
    frame.capturing = action
    frame.catcher:Show()
    frame.catcher:EnableKeyboard(true)
    if frame.catcher.SetPropagateKeyboardInput then frame.catcher:SetPropagateKeyboardInput(false) end
    setStatus(TR("Appuyez sur la touche voulue (avec Maj, Ctrl ou Alt si vous voulez). Échap : annuler."), U.colors.gold)
    UI.Refresh()
end

-- Ligne de raccourci : libellé, touche, Changer, Retirer / key row
-- Les boutons sont alignés sur le bord droit de la fenêtre : rien ne dépasse.
-- Buttons are right-aligned to the window edge: nothing overflows.
UI.keyRows = {}
local function keyRow(parent, action, x, y, labelWidth, keyWidth)
    labelWidth, keyWidth = labelWidth or 200, keyWidth or 110
    local label = W.Text(parent, "GameFontHighlight", P.ACTIONS[action].label, "LEFT", labelWidth)
    label:SetPoint("TOPLEFT", x, y - 4)
    local key = W.Text(parent, "GameFontNormal", nil, "LEFT", keyWidth)
    key:SetPoint("TOPLEFT", x + labelWidth + 6, y - 4)
    local clear = W.Button(parent, "Retirer", 70, 22, function()
        if P.ClearKey(action) then setStatus(TR("Raccourci retiré.")) else setStatus(TR("Impossible en combat."), U.colors.off) end
        UI.Refresh()
    end, "Supprime ce raccourci.")
    clear:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -16, y)
    local change = W.Button(parent, "Changer", 80, 22, function()
        if frame.capturing == action then stopCapture(); setStatus(nil) else stopCapture(); startCapture(action) end
    end, "Cliquez, puis appuyez sur la touche à utiliser.")
    change:SetPoint("RIGHT", clear, "LEFT", -4, 0)
    local row = { label = label, key = key, change = change, clear = clear }
    function row:Refresh()
        key:SetText(P.KeyText(action))
        change:SetText(frame.capturing == action and TR("Annuler") or TR("Changer"))
    end
    function row:SetAction(a)
        action = a
        label:SetText(TR(P.ACTIONS[a].label))
    end
    function row:Show(v) for _, w in pairs({ label, key, change, clear }) do w:SetShown(v) end end
    onRefresh(function() row:Refresh() end)
    row.x, row.labelWidth, row.keyWidth = x, labelWidth, keyWidth
    UI.keyRows[#UI.keyRows + 1] = row
    return row
end

-- -----------------------------------------------------------------------------
-- Onglet Général / General tab
-- -----------------------------------------------------------------------------
local function profileOptions()
    local o = {}
    for _, id in ipairs(PR.IDS) do o[#o + 1] = { id, PR.NAMES[id] } end
    return o
end
local LANG_OPTIONS = { { "auto", "Automatique" }, { "fr", "Français" }, { "en", "English" } }

local function buildGeneral(page)
    local inner = WIDTH - 32
    local s1 = W.Section(page, "Raccourcis", inner)
    s1:SetPoint("TOPLEFT", 16, -76)
    keyRow(page, "TOGGLE", 16, -96)
    keyRow(page, "SHOT", 16, -122)
    keyRow(page, "GRID", 16, -148)
    local hint = W.Text(page, "GameFontDisableSmall",
        "La touche photo passe par la capture du jeu : Impr. écran et l'outil de Windows ne sont pas utilisés.", "LEFT", inner)
    hint:SetPoint("TOPLEFT", 18, -176)

    local s2 = W.Section(page, "Profil de la touche principale", inner)
    s2:SetPoint("TOPLEFT", 16, -200)
    local mainCycle = W.Select(page, 260, "Touche principale : ", profileOptions,
        function() return PR.Main() end,
        function(v) ns.db.mainProfile = v; UI.Refresh() end,
        "Profil utilisé par la touche principale et par la touche photo. Par défaut : Intégral (le fonctionnement d'origine).")
    mainCycle:SetPoint("TOPLEFT", 18, -220)
    local mainHelp = W.Text(page, "GameFontDisableSmall",
        "Choisissez ce que masque la touche principale. Intégral = tout masquer, sans autre effet.", "LEFT", inner - 270)
    mainHelp:SetPoint("LEFT", mainCycle, "RIGHT", 10, 0)
    onRefresh(function() mainCycle:Refresh() end)

    local s3 = W.Section(page, "Options", inner)
    s3:SetPoint("TOPLEFT", 16, -256)
    local opts = {
        { "Sortie automatique en combat", "combatExit",
          "Si un combat commence, tout réapparaît pour que vous puissiez réagir." },
        { "Son discret", "sound", "Petit son à l'activation, à la désactivation et à la prise de photo." },
        { "Alt+Z active aussi le mode photo", "altz",
          "Masquer l'interface avec Alt+Z masque aussi les noms et barres de vie. Réafficher l'interface quitte toujours le mode photo." },
    }
    for i, o in ipairs(opts) do
        local c = W.Check(page, o[1], function() return ns.db[o[2]] end, function(v) ns.db[o[2]] = v end, o[3])
        c:SetPoint("TOPLEFT", 16 + ((i - 1) % 2) * 280, -276 - math.floor((i - 1) / 2) * 26)
        onRefresh(function() c:Refresh() end)
    end
    local mm = W.Check(page, "Bouton de la minicarte",
        function() return not ns.db.minimap.hide end,
        function(v) ns.db.minimap.hide = not v; if ns.Minimap then ns.Minimap.Apply() end end,
        "Affiche ou masque le bouton de l'add-on autour de la minicarte. La fenêtre reste accessible par /spm config.")
    mm:SetPoint("TOPLEFT", 296, -302)
    onRefresh(function() mm:Refresh() end)
    local lang = W.Select(page, 200, "Langue : ", LANG_OPTIONS,
        function() return ns.db.lang end,
        function(v) ns.db.lang = v; frame.reload:Show() end,
        "Automatique : langue du client du jeu. Le changement s'applique après rechargement.")
    lang:SetPoint("TOPLEFT", 18, -336)
    frame.langBtn = lang
    frame.reload = W.Button(page, "Appliquer (recharger)", 170, 22, function() ReloadUI() end)
    frame.reload:SetPoint("LEFT", lang, "RIGHT", 6, 0)
    frame.reload:Hide()

    local s4 = W.Section(page, "Capture", inner)
    s4:SetPoint("TOPLEFT", 16, -372)
    local C = ns.Capture
    local fmt = W.Select(page, 160, "Format : ", { { "png", "PNG" }, { "jpeg", "JPG" }, { "tga", "TGA" } },
        function() return C.Format() end, function(v) C.SetFormat(v) end,
        "PNG : sans perte, fichiers plus lourds. JPG : plus léger. TGA : sans compression. Réglage du jeu, conservé après le mode photo.")
    fmt:SetPoint("TOPLEFT", 18, -392)
    local qualities = {}
    for q = 10, 1, -1 do qualities[#qualities + 1] = { q, q .. " / 10" } end
    local qual = W.Select(page, 160, "Qualité : ", qualities,
        function() return C.Quality() end, function(v) C.SetQuality(v) end,
        "Qualité des captures JPG (10 = la meilleure). Réglage du jeu.")
    qual:SetPoint("LEFT", fmt, "RIGHT", 6, 0)
    onRefresh(function() fmt:Refresh(); qual:Refresh(); lang:Refresh() end)
    local folder = W.Text(page, "GameFontDisableSmall",
        "Les photos sont enregistrées dans le dossier Screenshots du jeu.", "LEFT", inner)
    folder:SetPoint("TOPLEFT", 18, -420)
end

-- -----------------------------------------------------------------------------
-- Onglet Profils / Profiles tab
-- -----------------------------------------------------------------------------
local function buildProfiles(page)
    local inner = WIDTH - 32
    local selector = W.Select(page, 220, "Profil : ", profileOptions,
        function() return editing end, function(v) editing = v; UI.Refresh() end,
        "Choisissez le profil à modifier.")
    selector:SetPoint("TOPLEFT", 18, -76)
    local desc = W.Text(page, "GameFontHighlightSmall", nil, "LEFT", inner)
    desc:SetPoint("TOPLEFT", 18, -132)
    local reset = W.Button(page, "Réinitialiser ce profil", 170, 22, function()
        PR.Reset(editing)
        if ns.db.active and ns.db.activeProfile == editing then P.Refresh() end
        UI.Refresh()
    end, "Remet ce profil dans son état préenregistré.")
    reset:SetPoint("TOPRIGHT", -16, -76)
    local row = keyRow(page, "P_BALADE", 16, -104, 120)
    local mainNote = W.Text(page, "GameFontDisableSmall",
        "Ce profil utilise la touche principale (onglet Général).", "LEFT", 300)
    mainNote:SetPoint("TOPLEFT", 18, -108)

    local s1 = W.Section(page, "Éléments masqués", inner)
    s1:SetPoint("TOPLEFT", 16, -152)
    local checks = {}
    local rows = math.ceil(#P.ITEMS / 2)
    for i, item in ipairs(P.ITEMS) do
        local c = W.Check(page, item.label,
            function() return PR.Get(editing).hide[item.key] end,
            function(v)
                PR.Get(editing).hide[item.key] = v
                if ns.db.active and ns.db.activeProfile == editing then P.Refresh() end
            end, item.tip)
        local col = (i <= rows) and 0 or 1
        local r = (i <= rows) and (i - 1) or (i - rows - 1)
        c:SetPoint("TOPLEFT", 16 + col * 280, -170 - r * 22)
        checks[#checks + 1] = c
    end
    local yFx = -170 - rows * 22 - 10
    local s2 = W.Section(page, "Effets", inner)
    s2:SetPoint("TOPLEFT", 16, yFx)
    for i, fx in ipairs(P.FX) do
        local c = W.Check(page, fx.label,
            function() return PR.Get(editing).fx[fx.key] end,
            function(v)
                PR.Get(editing).fx[fx.key] = v
                if ns.db.active and ns.db.activeProfile == editing then P.Refresh() end
            end, fx.tip)
        c:SetPoint("TOPLEFT", 16 + ((i - 1) % 2) * 280, yFx - 18 - math.floor((i - 1) / 2) * 22)
        checks[#checks + 1] = c
    end
    local weather = W.Select(page, 200, "Météo : ", { { 0, "Inchangée" }, { 1, "Réduite" }, { 2, "Coupée" } },
        function() return PR.Get(editing).fx.weather end,
        function(v)
            PR.Get(editing).fx.weather = v
            if ns.db.active and ns.db.activeProfile == editing then P.Refresh() end
        end, "Pluie, neige et brouillard pendant le mode photo. Votre réglage revient en sortant.")
    weather:SetPoint("TOPLEFT", 18, yFx - 18 - math.ceil(#P.FX / 2) * 22 - 4)
    onRefresh(function()
        selector:Refresh(); weather:Refresh()
        desc:SetText(TR(PR.DESC[editing]))
        for _, c in ipairs(checks) do c:Refresh() end
        local isMain = (editing == "integral") or (editing == PR.Main())
        local action = "P_" .. editing:upper()
        if not isMain and P.ACTIONS[action] then row:SetAction(action) end
        row:Show(not isMain and P.ACTIONS[action] ~= nil)
        mainNote:SetShown(isMain)
    end)
end

-- -----------------------------------------------------------------------------
-- Onglet Caméra / Camera tab
-- -----------------------------------------------------------------------------
local function buildCamera(page)
    local inner = WIDTH - 32
    local s1 = W.Section(page, "Vues enregistrées", inner)
    s1:SetPoint("TOPLEFT", 16, -76)
    local note = W.Text(page, "GameFontDisableSmall",
        "Placez la caméra, puis « Enregistrer ». Une touche par vue permet d'y revenir.", "LEFT", inner)
    note:SetPoint("TOPLEFT", 18, -94)
    for n = 1, 4 do
        local y = -112 - (n - 1) * 30
        local save = W.Button(page, "Enregistrer", 100, 22, function()
            if ns.Effects.SaveView(n) then setStatus(TR("Vue %d enregistrée.", n), U.colors.on) end
        end, "Mémorise la position actuelle de la caméra.")
        save:SetPoint("TOPLEFT", 18, y)
        local go = W.Button(page, "Aller", 60, 22, function() ns.Effects.GoView(n) end, "Ramène la caméra à cette vue.")
        go:SetPoint("LEFT", save, "RIGHT", 4, 0)
        keyRow(page, "VIEW" .. n, 196, y, 110, 100)
    end
    local s2 = W.Section(page, "Rotation automatique", inner)
    s2:SetPoint("TOPLEFT", 16, -240)
    local delay = W.Select(page, 200, "Démarrage : ",
        { { 10, "après 10 s" }, { 20, "après 20 s" }, { 30, "après 30 s" }, { 60, "après 60 s" } },
        function() return ns.db.camera.rotateDelay or 20 end, function(v) ns.db.camera.rotateDelay = v end,
        "Temps sans bouger avant que la caméra commence à tourner.")
    delay:SetPoint("TOPLEFT", 18, -260)
    local speed = W.Select(page, 160, "Vitesse : ", { { 1, "Lente" }, { 2, "Moyenne" }, { 3, "Rapide" } },
        function() return ns.db.camera.rotateSpeed or 2 end, function(v) ns.db.camera.rotateSpeed = v end,
        "Vitesse de rotation de la caméra.")
    speed:SetPoint("LEFT", delay, "RIGHT", 6, 0)
    local s3 = W.Section(page, "Vue par-dessus l'épaule", inner)
    s3:SetPoint("TOPLEFT", 16, -296)
    local side = W.Select(page, 220, "Côté : ", { { 1, "Personnage à gauche" }, { -1, "Personnage à droite" } },
        function() return (ns.db.camera.shoulderSide or 1) < 0 and -1 or 1 end,
        function(v) ns.db.camera.shoulderSide = v; if ns.db.active then P.Refresh() end end,
        "Côté de l'écran où se place le personnage quand l'effet est actif dans le profil.")
    side:SetPoint("TOPLEFT", 18, -316)
    local limits = W.Text(page, "GameFontDisableSmall",
        "Caméra libre détachée du personnage : impossible, le jeu ne le permet pas aux add-ons.", "LEFT", inner)
    limits:SetPoint("TOPLEFT", 18, -350)
    onRefresh(function() delay:Refresh(); speed:Refresh(); side:Refresh() end)
end

-- -----------------------------------------------------------------------------
-- Onglet Carnet / Journal tab
-- -----------------------------------------------------------------------------
local ROWS, journalPage = 12, 1
local function buildJournal(page)
    local inner = WIDTH - 32
    local s1 = W.Section(page, "Carnet de photos", inner)
    s1:SetPoint("TOPLEFT", 16, -76)
    local rows = {}
    -- Champ de saisie partagé pour renommer une photo / shared rename box
    local edit = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    edit:SetSize(inner - 270, 20)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(60)
    edit:Hide()
    local function closeEdit() edit.entry = nil; edit:ClearFocus(); edit:Hide(); UI.Refresh() end
    edit:SetScript("OnEnterPressed", function(self)
        ns.Capture.Rename(self.entry, self:GetText())
        closeEdit()
    end)
    edit:SetScript("OnEscapePressed", closeEdit)
    UI.journalEdit = edit
    for i = 1, ROWS do
        local y = -96 - (i - 1) * 26
        local text = W.Text(page, "GameFontHighlightSmall", nil, "LEFT", inner - 262)
        text:SetPoint("TOPLEFT", 18, y - 5)
        local del = W.Button(page, "Supprimer", 86, 20, function(self)
            closeEdit(); ns.Capture.Remove(self.index); UI.Refresh()
        end, "Retire cette photo du carnet. Le fichier de la photo n'est pas touché.")
        del:SetPoint("TOPRIGHT", -16, y)
        local go = W.Button(page, "Y aller", 70, 20, function(self)
            ns.Capture.Waypoint(self.entry)
        end, "Place un repère TomTom (ou sur la carte) à l'endroit de la photo.")
        go:SetPoint("RIGHT", del, "LEFT", -4, 0)
        local ren = W.Button(page, "Renommer", 86, 20, function(self)
            edit.entry = self.entry
            edit:ClearAllPoints()
            edit:SetPoint("TOPLEFT", 22, y)
            edit:SetText(self.entry and self.entry.name or "")
            edit:Show()
            edit:SetFocus()
            edit:HighlightText()
        end, "Donne un nom à ce lieu (Entrée pour valider, Échap pour annuler). Nom vide : retour au nom de la zone.")
        ren:SetPoint("RIGHT", go, "LEFT", -4, 0)
        rows[i] = { text = text, go = go, del = del, ren = ren }
    end
    UI.journalRows = rows
    local empty = W.Text(page, "GameFontDisable", "Aucune photo enregistrée.", "LEFT", inner)
    empty:SetPoint("TOPLEFT", 18, -100)
    local yb = -96 - ROWS * 26 - 4
    local prev = W.Button(page, "Précédent", 100, 22, function() journalPage = math.max(1, journalPage - 1); UI.Refresh() end)
    prev:SetPoint("TOPLEFT", 18, yb)
    local nextB = W.Button(page, "Suivant", 100, 22, function() journalPage = journalPage + 1; UI.Refresh() end)
    nextB:SetPoint("LEFT", prev, "RIGHT", 4, 0)
    local pageText = W.Text(page, "GameFontHighlightSmall", nil, "LEFT", 110)
    pageText:SetPoint("LEFT", nextB, "RIGHT", 8, 0)
    local clear = W.Button(page, "Tout effacer", 110, 22, nil,
        "Efface tout le carnet. Un deuxième clic confirme. Les fichiers des photos ne sont pas touchés.")
    clear:SetPoint("TOPRIGHT", -16, yb)
    clear:SetScript("OnClick", function(self)
        if self.armed then
            self.armed = nil
            ns.Capture.Clear()
            setStatus(TR("Carnet effacé."), U.colors.on)
        else
            self.armed = true
            self:SetText(TR("Confirmer ?"))
            setStatus(TR("Cliquez encore sur « Confirmer ? » pour effacer tout le carnet."), U.colors.gold)
            C_Timer.After(5, function() if self.armed then self.armed = nil; UI.Refresh() end end)
        end
        UI.Refresh()
    end)
    UI.journalClear = clear
    local export = W.Button(page, "Exporter", 100, 22, function()
        UI.ShowReport("Carnet de photos", ns.Capture.Export())
    end, "Liste complète à copier (date, lieu, coordonnées, fichier probable).")
    export:SetPoint("RIGHT", clear, "LEFT", -4, 0)
    onRefresh(function()
        local list = ns.db.journal
        local pagesN = math.max(1, math.ceil(#list / ROWS))
        journalPage = math.min(journalPage, pagesN)
        for i = 1, ROWS do
            local index = (journalPage - 1) * ROWS + i
            local e = list[index]
            rows[i].text:SetText(e and ns.Capture.Line(e) or "")
            rows[i].go.entry = e
            rows[i].go:SetShown(e ~= nil and e.x ~= nil)
            rows[i].del.index = index
            rows[i].del:SetShown(e ~= nil)
            rows[i].ren.entry = e
            rows[i].ren:SetShown(e ~= nil)
            rows[i].text:SetShown(not (e and edit:IsShown() and edit.entry == e))
        end
        empty:SetShown(#list == 0)
        pageText:SetText(TR("Page %d / %d", journalPage, pagesN))
        prev:SetEnabled(journalPage > 1)
        nextB:SetEnabled(journalPage < pagesN)
        clear:SetEnabled(#list > 0)
        if not clear.armed then clear:SetText(TR("Tout effacer")) end
    end)
end

-- -----------------------------------------------------------------------------
-- Construction / build
-- -----------------------------------------------------------------------------
local function build()
    frame = W.Window("ShadsunPhotoModeFrame", WIDTH, HEIGHT, ns.title .. " " .. ns.version, "main")
    for _, key in ipairs({ "general", "profiles", "camera", "journal", "diag" }) do
        local page = CreateFrame("Frame", nil, frame)
        page:SetAllPoints(frame)
        page:Hide()
        pages[key] = page
    end

    local catcher = CreateFrame("Frame", nil, frame)
    catcher:SetAllPoints(frame)
    catcher:SetFrameLevel(frame:GetFrameLevel() + 30)
    catcher:EnableMouse(true)
    catcher:Hide()
    catcher:SetScript("OnKeyDown", function(_, key)
        if key == "ESCAPE" then stopCapture(); setStatus(TR("Changement annulé.")) return end
        if MODIFIERS[key] then return end
        finishCapture(comboOf(key))
    end)
    catcher:SetScript("OnMouseDown", function(_, button)
        if MOUSE[button] then finishCapture(comboOf(MOUSE[button])) return end
        stopCapture(); setStatus(TR("Changement annulé."))
    end)
    frame.catcher = catcher

    frame.status = W.Text(frame, "GameFontHighlightSmall", nil, "LEFT", WIDTH - 150)
    frame.status:SetPoint("BOTTOMLEFT", 18, 14)
    local sig = W.Text(frame, "GameFontDisableSmall", ns.signature)
    sig:SetPoint("BOTTOMRIGHT", -14, 14)

    buildGeneral(pages.general)
    buildProfiles(pages.profiles)
    buildCamera(pages.camera)
    buildJournal(pages.journal)
    buildReport(pages.diag)

    frame.tabs = W.Tabs(frame, { { "general", "Général" }, { "profiles", "Profils" },
        { "camera", "Caméra" }, { "journal", "Carnet" }, { "diag", "Diagnostic" } }, function(key)
        stopCapture()
        for k, p in pairs(pages) do p:SetShown(k == key) end
        UI.Refresh()
    end, WIDTH)
    W.ScaleButtons(frame, "main")
    -- Bouton icône du mode photo, à gauche de « Taille » (bordure verte = actif)
    -- Photo mode icon button, left of "Size" (green border = active)
    frame.toggle = W.IconButton(frame, ns.icon, "Activer / désactiver le mode photo",
        "Avec le profil de la touche principale, sans effacer la cible.", function() P.Toggle("window") end, 22)
    frame.toggle:SetPoint("RIGHT", frame.scaleButtons.label, "LEFT", -12, 0)
    frame:SetScript("OnHide", function() stopCapture() end)
    frame.tabs:Select("general")
end

function UI.Refresh()
    if not frame then return end
    for _, fn in ipairs(refreshers) do
        local ok, err = pcall(fn)
        if not ok then ns.Diag.Error("ui", err) end
    end
    local active = P.IsActive()
    frame.toggle:SetActive(active)
end

function UI.Show(tab)
    if not frame then build() end
    if tab then frame.tabs:Select(tab) end
    UI.Refresh()
    frame:Show()
end

function UI.Hide() if frame then frame:Hide() end end
function UI.Toggle()
    if frame and frame:IsShown() then frame:Hide() else UI.Show() end
end
function UI.Frame() return frame end
function UI.Pages() return pages end
function UI.Editing(id) if id then editing = id end return editing end

ns.On("STATE_CHANGED", function() UI.Refresh() end)
ns.On("BINDING_CHANGED", function() UI.Refresh() end)
ns.On("SETTINGS_CHANGED", function() UI.Refresh() end)
ns.On("JOURNAL_CHANGED", function() UI.Refresh() end)

-- Entrée dans Options > AddOns / entry in Options > AddOns
ns.OnLogin(function()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local canvas = CreateFrame("Frame")
    -- Logo de l'add-on à gauche, textes à droite / add-on logo, texts beside it
    local logo = canvas:CreateTexture(nil, "ARTWORK")
    logo:SetSize(128, 128)
    logo:SetPoint("TOPLEFT", 12, -8)
    logo:SetTexture(ns.logo)
    canvas.logo = logo
    local t = W.Text(canvas, "GameFontNormalLarge", ns.title .. " " .. ns.version)
    t:SetPoint("TOPLEFT", 156, -20)
    local d = W.Text(canvas, "GameFontHighlight", "La configuration complète se trouve dans la fenêtre de l'add-on.", "LEFT", 420)
    d:SetPoint("TOPLEFT", 156, -52)
    local b = W.Button(canvas, "Ouvrir la configuration", 200, 24, function()
        if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel and not InCombatLockdown() then HideUIPanel(SettingsPanel) end
        UI.Show()
    end)
    b:SetPoint("TOPLEFT", 156, -84)
    local c = W.Text(canvas, "GameFontDisableSmall", ns.signature)
    c:SetPoint("TOPLEFT", 156, -120)
    local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, canvas, ns.title)
    if ok and category then
        pcall(Settings.RegisterAddOnCategory, category)
        ns.settingsCategory = category
    end
end)
