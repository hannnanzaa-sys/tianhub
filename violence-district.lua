-- Tian Hub UI (dipisah dari script utama)
local originalPrint = print
local function logQuiet(...) end
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local TianHubState = getgenv().TianHubState or {}
getgenv().TianHubState = TianHubState

local UI = {}
do
    local player = LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")
    local ContentProvider = game:GetService("ContentProvider")
    local function getGuiParent()
        local ok, h = pcall(function() return gethui and gethui() end)
        if ok and h then return h end
        local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
        if ok2 and cg then
            local okT = pcall(function() local t = Instance.new("Folder"); t.Parent = cg; t:Destroy() end)
            if okT then return cg end
        end
        return playerGui
    end
    local GUI_PARENT = getGuiParent()

    for _, container in ipairs({GUI_PARENT, playerGui, CoreGui}) do
        for _, n in ipairs({"TianHub", "TianHubUI"}) do
            local old = container:FindFirstChild(n)
            if old then old:Destroy() end
        end
    end

    local C = {
        -- Unified black menu shell; purple is reserved for accent/active indicators.
        bg = Color3.fromRGB(9, 9, 11),             -- #09090F
        sidebar = Color3.fromRGB(9, 9, 11),         -- black sidebar base
        panel = Color3.fromRGB(5, 5, 5),            -- #050505 GroupBox/tab base
        panel2 = Color3.fromRGB(5, 5, 5),            -- keep secondary surfaces black
        hover = Color3.fromRGB(5, 5, 5),             -- no purple/gray tab fill on hover/active
        line = Color3.fromRGB(62, 64, 70),
        text = Color3.fromRGB(245, 243, 255),
        muted = Color3.fromRGB(160, 163, 170),
        sub = Color3.fromRGB(205, 208, 215),
        off = Color3.fromRGB(38, 40, 46),
        red = Color3.fromRGB(235, 80, 120),
    }
    local DEFAULT_ACCENT = Color3.fromRGB(255, 255, 255) -- TianHub white

    local HUB_NAME = "TianHub"
    local HUB_VERSION = "v2.0"

    -- ===== HOME TAB: isi sesuai kebutuhan (kosongkan link kalau belum ada) =====
    local HOME_CREATOR   = "TianHub"             -- nama pembuat script
    local HOME_GAME      = "Violence District"   -- game yang didukung
    local HOME_DISCORD   = ""                    -- link discord
    local HOME_WHATSAPP  = "https://chat.whatsapp.com/I6uh1tvS9VA6O6VmqY0x3o?s=cl&p=a&iam=2" -- link saluran WhatsApp
    local HOME_DISCORD_ICON = ""                 -- opsional: rbxassetid://ID gambar logo Discord (kosong = badge gambar otomatis)
    local HOME_WHATSAPP_ICON = ""                -- opsional: rbxassetid://ID gambar logo WhatsApp
    local HOME_LINK      = ""                    -- link lain (website / channel)

    -- Gambar untuk tombol menu GUI, banner menu GUI, dan semua tombol floating fitur.
    local TIANHUB_ASSET = "rbxassetid://87780910057088"
    local LOGO_ASSETS = {
        TIANHUB_ASSET,
    }

    -- Gambar background menu GUI.
    local BG_ASSET = "rbxassetid://114438604045565"
    local LOGO_BG = Color3.fromRGB(8, 8, 10)

    local LOGO_URL = ""
    local LOGO_BASE64 = ""

    local CONFIG_FOLDER = "TianHub"

    local TABS = {
        {Name = "Home",     Icon = "house",    Desc = "Welcome, about and session info"},
        {Name = "Main",     Icon = "layout-dashboard", Desc = "Movement, camera and utilities"},
        {Name = "Survivor", Icon = "user",     Desc = "Generator, parry and survivor abilities"},
        {Name = "Killer",   Icon = "swords",   Desc = "Combat, spear and killer abilities"},
        {Name = "Farm",     Icon = "bot",      Desc = "Auto farm survivor system"},
        {Name = "ESP",      Icon = "eye",      Desc = "Players, map, information and world effects"},
        {Name = "music(tian)", Icon = "music", Desc = "Putar lagu, cari, favorit dan lagu sendiri"},
        {Name = "Settings", Icon = "settings", Desc = "Interface, configs and session info"},
    }

    local DESIGN_W, DESIGN_H = 900, 550
    local SIDE_X, SIDE_W = 8, 184
    -- Sidebar and content touch edge-to-edge so the menu reads as one unified surface.
    local CONTENT_X = SIDE_X + SIDE_W

    local animationsEnabled = true
    local keptConnections = {}
    local accent = DEFAULT_ACCENT
    local accentListeners = {}

    local function keep(conn)
        table.insert(keptConnections, conn)
        return conn
    end

    local function onAccent(fn)
        table.insert(accentListeners, fn)
        pcall(fn)
    end

    local function accentText()
        return accent:Lerp(C.text, 0.3)
    end

    local function setAccent(color)
        accent = color
        for _, fn in ipairs(accentListeners) do
            pcall(fn)
        end
    end

    local function create(className, props, parent)
        local obj = Instance.new(className)
        props = props or {}

        -- TIANHUB: samakan transparansi seluruh panel/menu GUI menjadi 20%.
        -- Hanya berlaku untuk GuiObject di dalam ScreenGui, tidak menyentuh ESP/world objects.
        local insideScreenGui = false
        local ancestor = parent
        while ancestor do
            if ancestor:IsA("ScreenGui") then
                insideScreenGui = true
                break
            end
            ancestor = ancestor.Parent
        end

        if insideScreenGui
                and obj:IsA("GuiObject")
                and props.BackgroundColor3 ~= nil
                and props.BackgroundTransparency == nil then
            -- Apply the menu's default glass tint only when a component has no
            -- explicit transparency. Intentional transparent feature rows stay clear.
            props.BackgroundTransparency = 0.20
        end

        for k, v in pairs(props) do
            obj[k] = v
        end
        obj.Parent = parent
        return obj
    end

    local function round(parent, radius)
        return create("UICorner", {CornerRadius = UDim.new(0, radius or 8)}, parent)
    end

    local function outline(parent, thickness, transparency, color)
        return create("UIStroke", {
            Color = color or C.line,
            Thickness = thickness or 1,
            Transparency = transparency or 0.85,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, parent)
    end

    -- Palet shimmer GroupBox: satu sumber warna dipakai bersama oleh GroupBox,
    -- cincin menu utama, status FPS, dan sinkronisasi tema. Tanpa local baru
    -- supaya batas 200 local per fungsi tidak terlewati.
    -- Shimmer default = putih premium.
    UI.WhiteShimmer = true
    UI.ShimmerBase = function(color)
        if UI.WhiteShimmer then return Color3.fromRGB(255, 255, 255) end
        return color
    end
    UI.ShimmerBannerColors = function()
        if UI.WhiteShimmer then
            return ColorSequence.new(Color3.fromRGB(255, 255, 255))
        end
        return ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, C.line),
            ColorSequenceKeypoint.new(0.50, accent),
            ColorSequenceKeypoint.new(1.00, C.text),
        })
    end

    UI.ShimmerEdgeColors = function()
        if UI.WhiteShimmer then
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0.00, Color3.fromRGB(92, 96, 106)),
                ColorSequenceKeypoint.new(0.18, Color3.fromRGB(232, 236, 244)),
                ColorSequenceKeypoint.new(0.31, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(0.43, Color3.fromRGB(232, 236, 244)),
                ColorSequenceKeypoint.new(0.68, Color3.fromRGB(92, 96, 106)),
                ColorSequenceKeypoint.new(1.00, Color3.fromRGB(92, 96, 106)),
            })
        end
        return ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, C.line),
            ColorSequenceKeypoint.new(0.18, accent),
            ColorSequenceKeypoint.new(0.31, C.text),
            ColorSequenceKeypoint.new(0.43, accent),
            ColorSequenceKeypoint.new(0.68, C.line),
            ColorSequenceKeypoint.new(1.00, C.line),
        })
    end

    UI.ShimmerGlowColors = function()
        if UI.WhiteShimmer then
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0.00, Color3.fromRGB(70, 73, 82)),
                ColorSequenceKeypoint.new(0.22, Color3.fromRGB(224, 229, 239)),
                ColorSequenceKeypoint.new(0.38, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(0.52, Color3.fromRGB(224, 229, 239)),
                ColorSequenceKeypoint.new(0.78, Color3.fromRGB(70, 73, 82)),
                ColorSequenceKeypoint.new(1.00, Color3.fromRGB(70, 73, 82)),
            })
        end
        return ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, C.line),
            ColorSequenceKeypoint.new(0.22, accent),
            ColorSequenceKeypoint.new(0.38, C.text),
            ColorSequenceKeypoint.new(0.52, accent),
            ColorSequenceKeypoint.new(0.78, C.line),
            ColorSequenceKeypoint.new(1.00, C.line),
        })
    end

    -- Shimmer melingkar: warna, gradient, dan gerakan sama persis dengan outline GroupBox
    -- (garis tepi berputar + glow luar yang berputar berlawanan arah dan berdenyut).
    -- Dipakai di menu utama & status FPS. Warna otomatis ikut accent/tema.
    local function addShimmerRing(parent, ringThickness, glowThickness, period)
        ringThickness = ringThickness or 2.2
        glowThickness = glowThickness or 3.2
        period = period or 2.7

        local ring = Instance.new("UIStroke")
        ring.Name = "TianHubShimmerRingStroke"
        ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        ring.Color = UI.ShimmerBase(C.line)
        ring.Thickness = ringThickness
        ring.Transparency = 0.04
        ring.Parent = parent

        local ringGrad = Instance.new("UIGradient")
        ringGrad.Name = "TianHubShimmerRing"
        ringGrad.Color = UI.ShimmerEdgeColors()
        ringGrad.Parent = ring

        local glow = Instance.new("UIStroke")
        glow.Name = "TianHubShimmerGlowStroke"
        glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        glow.Color = UI.ShimmerBase(accent)
        glow.Thickness = glowThickness
        glow.Transparency = 0.56
        glow.Parent = parent

        local glowGrad = Instance.new("UIGradient")
        glowGrad.Name = "TianHubShimmerGlow"
        glowGrad.Color = UI.ShimmerGlowColors()
        glowGrad.Parent = glow

        onAccent(function()
            ring.Color = UI.ShimmerBase(C.line)
            glow.Color = UI.ShimmerBase(accent)
            ringGrad.Color = UI.ShimmerEdgeColors()
            glowGrad.Color = UI.ShimmerGlowColors()
        end)

        TweenService:Create(ringGrad,
            TweenInfo.new(period, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
            { Rotation = 360 }):Play()
        TweenService:Create(glowGrad,
            TweenInfo.new(period * 1.4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
            { Rotation = -360 }):Play()
        TweenService:Create(glow,
            TweenInfo.new(1.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
            { Transparency = 0.34, Thickness = glowThickness * 1.25 }):Play()
        return ring, glow
    end

    local function tween(obj, duration, props)
        local d = animationsEnabled and (duration or 0.12) or 0
        local t = TweenService:Create(obj, TweenInfo.new(d, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
        t:Play()
        return t
    end

    local function canHover()
        return UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch
    end

    local function bar(parent, w, h, x, y, rot, color)
        local f = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(w, h),
            Position = UDim2.fromOffset(x, y),
            Rotation = rot or 0,
            BackgroundColor3 = color,
            BorderSizePixel = 0,
        }, parent)
        round(f, math.max(1, h / 2))
        return f
    end

    local function makeChevron(parent, color, position, anchor)
        local holder = create("Frame", {
            Size = UDim2.fromOffset(14, 14),
            Position = position,
            AnchorPoint = anchor or Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
        }, parent)
        local a = bar(holder, 6.5, 2, 4.8, 6.2, 45, color)
        local b = bar(holder, 6.5, 2, 9.2, 6.2, -45, color)
        return {
            Holder = holder,
            SetColor = function(c)
                a.BackgroundColor3 = c
                b.BackgroundColor3 = c
            end,
        }
    end

    local function makeSearchIcon(parent, color, position)
        local holder = create("Frame", {
            Size = UDim2.fromOffset(16, 16),
            Position = position,
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundTransparency = 1,
        }, parent)
        local ring = create("Frame", {
            Size = UDim2.fromOffset(10, 10),
            Position = UDim2.fromOffset(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, holder)
        round(ring, 5)
        outline(ring, 1.6, 0, color)
        bar(holder, 5, 1.8, 12.4, 12.4, 45, color)
        return holder
    end

    local ICON_PROVIDER_URL = "https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/refs/heads/main/source.lua"
    local IconProvider = nil
    local iconObjects = {}

    local function resolveIcon(name)
        if not IconProvider then return nil end
        local ok, asset = pcall(function()
            return IconProvider.GetAsset(name)
        end)
        if ok and type(asset) == "table" and asset.Url then
            return asset
        end
        return nil
    end

    local function makeIcon(parent, iconName, size, color, position, anchor, noLetter)
        local holder = create("Frame", {
            Size = UDim2.fromOffset(size, size),
            Position = position or UDim2.new(),
            AnchorPoint = anchor or Vector2.new(0, 0),
            BackgroundTransparency = 1,
        }, parent)

        local img = create("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ImageColor3 = color,
            ScaleType = Enum.ScaleType.Fit,
            Image = "",
            Visible = false,
        }, holder)

        local letter = create("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "",
            TextColor3 = color,
            TextSize = math.max(8, math.floor(size * 0.7)),
            Font = Enum.Font.GothamBold,
            Visible = not noLetter,
        }, holder)

        local currentName = iconName
        local obj = {Holder = holder}
        local curColor = color
        local drawn = create("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
        }, holder)
        local parts = {}

        local function clearDrawn()
            for _, p in ipairs(parts) do pcall(function() p.inst:Destroy() end) end
            parts = {}
        end
        local function rect(w, h, cx, cy, rot, cr)
            local f = create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(cx, cy),
                Size = UDim2.fromOffset(math.max(1, w * size), math.max(1, h * size)),
                Rotation = rot or 0,
                BackgroundColor3 = curColor,
                BorderSizePixel = 0,
            }, drawn)
            create("UICorner", {CornerRadius = UDim.new(cr or 0, 0)}, f)
            if cr and cr > 0 and cr < 1 then
                f:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, math.max(1, cr * size))
            end
            parts[#parts + 1] = {inst = f, kind = "bg"}
            return f
        end
        local function disc(d, cx, cy)
            local f = rect(d, d, cx, cy, 0, 0)
            f:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
            return f
        end
        local function ring(d, cx, cy, th)
            local f = create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(cx, cy),
                Size = UDim2.fromOffset(d * size, d * size),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
            }, drawn)
            create("UICorner", {CornerRadius = UDim.new(1, 0)}, f)
            local st = create("UIStroke", {Color = curColor, Thickness = th}, f)
            parts[#parts + 1] = {inst = st, kind = "stroke"}
            return f
        end

        function obj.Set(name)
            currentName = name
            -- Prefer remote image assets for every icon. Do not render icons
            -- from primitive Frames; keep the frame-based drawing only as unused
            -- legacy code so existing callers remain compatible.
            local info = resolveIcon(name)
            if info then
                clearDrawn()
                drawn.Visible = false
                letter.Visible = false
                img.Visible = true
                img.Image = info.Url
                img.ImageRectSize = info.ImageRectSize or Vector2.new(0, 0)
                img.ImageRectOffset = info.ImageRectOffset or Vector2.new(0, 0)
            else
                img.Visible = false
                drawn.Visible = false
                letter.Visible = not noLetter
                letter.Text = string.upper(string.sub(tostring(name), 1, 1))
            end
        end

        function obj.Refresh()
            if holder.Parent then
                obj.Set(currentName)
            end
        end

        function obj.SetColor(c, animated)
            if animated then
                tween(img, 0.1, {ImageColor3 = c})
                tween(letter, 0.1, {TextColor3 = c})
            else
                img.ImageColor3 = c
                letter.TextColor3 = c
            end
            curColor = c
            for _, p in ipairs(parts) do
                if p.kind == "bg" then
                    p.inst.BackgroundColor3 = c
                elseif p.kind == "stroke" then
                    p.inst.Color = c
                end
            end
        end

        table.insert(iconObjects, obj)
        obj.Set(iconName)
        return obj
    end

    local ICON_PROVIDER_URLS = {
        ICON_PROVIDER_URL,
        "https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/main/source.lua",
        "https://cdn.jsdelivr.net/gh/deividcomsono/lucide-roblox-direct@main/source.lua",
    }
    local ICON_PROVIDER_CACHE = "TianHub_Lucide.lua"

    task.spawn(function()
        local function tryLoad(src)
            if type(src) ~= "string" or #src < 500 then return nil end
            local fn = loadstring(src)
            if type(fn) ~= "function" then return nil end
            local ok, lib = pcall(fn)
            if ok and type(lib) == "table" and lib.GetAsset then return lib end
            return nil
        end

        local lib
        -- 1) Cache lokal terlebih dahulu agar ikon tetap tersedia saat sumber remote tidak dapat diakses.
        if type(readfile) == "function" and type(isfile) == "function" then
            local okF, has = pcall(isfile, ICON_PROVIDER_CACHE)
            if okF and has then
                local okR, src = pcall(readfile, ICON_PROVIDER_CACHE)
                if okR then lib = tryLoad(src) end
            end
        end

        -- 2) Unduh dengan beberapa mirror dan ulangi sampai berhasil.
        local attempt = 0
        while not lib and attempt < 12 do
            attempt = attempt + 1
            for _, url in ipairs(ICON_PROVIDER_URLS) do
                local src
                local okGet = pcall(function() src = game:HttpGet(url) end)
                if not okGet or not src then pcall(function() src = game:HttpGetAsync(url) end) end
                lib = tryLoad(src)
                if lib then
                    if type(writefile) == "function" then pcall(writefile, ICON_PROVIDER_CACHE, src) end
                    break
                end
            end
            if not lib then task.wait(math.min(2 + attempt, 8)) end
        end

        if lib then
            IconProvider = lib
            for _ = 1, 3 do
                for _, o in ipairs(iconObjects) do pcall(o.Refresh) end
                task.wait(1) -- ikon yang dibuat belakangan ikut terpasang
            end
            logQuiet("[TianHub] aset ikon dimuat")
        else
            logQuiet("[TianHub] aset ikon gagal dimuat setelah beberapa percobaan")
        end
    end)

    local logoTargets = {}

    local function registerLogo(img, fallback)
        table.insert(logoTargets, {img = img, fallback = fallback})
        img.Image = LOGO_ASSETS[1]

        task.spawn(function()
            for _ = 1, 120 do
                if not img.Parent then return end
                if img.IsLoaded then
                    fallback.Visible = false
                    return
                end
                task.wait(0.25)
            end
        end)
    end

    local B64CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local function b64decode(data)
        data = string.gsub(data, "[^%w%+/=]", "")
        local out, buffer, bits = {}, 0, 0
        for i = 1, #data do
            local c = string.sub(data, i, i)
            if c == "=" then break end
            local v = string.find(B64CHARS, c, 1, true)
            if v then
                buffer = buffer * 64 + (v - 1)
                bits += 6
                if bits >= 8 then
                    bits -= 8
                    local div = 2 ^ bits
                    local byte = math.floor(buffer / div)
                    buffer = buffer - byte * div
                    table.insert(out, string.char(byte))
                end
            end
        end
        return table.concat(out)
    end

    local function prepareLocalLogo()
        if LOGO_URL == "" and LOGO_BASE64 == "" then return nil end
        if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then
            logQuiet("[TianHub] executor tidak mendukung writefile/getcustomasset, logo lokal dilewati")
            return nil
        end
        local ok, result = pcall(function()
            local data
            if LOGO_BASE64 ~= "" then
                data = b64decode(LOGO_BASE64)
            else
                local okGet = pcall(function()
                    data = game:HttpGet(LOGO_URL)
                end)
                if not okGet or not data then
                    data = game:HttpGetAsync(LOGO_URL)
                end
            end
            if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CONFIG_FOLDER) then
                makefolder(CONFIG_FOLDER)
            end
            local path = CONFIG_FOLDER .. "/logo.png"
            writefile(path, data)
            return getcustomasset(path)
        end)
        if ok and result then
            return result
        end
        logQuiet("[TianHub] logo lokal gagal dibuat: " .. tostring(result))
        return nil
    end

    local function startLogoResolver(parentGui)
        task.spawn(function()
            local localAsset = prepareLocalLogo()
            if localAsset then
                for _, t in ipairs(logoTargets) do
                    if t.img.Parent then
                        t.img.Image = localAsset
                        if t.img.Name == "FloatingLogoImage" then
                            t.img.ImageTransparency = 0
                        end

                        task.spawn(function()
                            for _ = 1, 40 do
                                if not t.img.Parent then return end
                                if t.img.IsLoaded then
                                    t.fallback.Visible = false
                                    return
                                end
                                task.wait(0.25)
                            end
                        end)
                    end
                end
                logQuiet("[TianHub] logo lokal dimuat")
                return
            end
            local function probeImage(content)
                local probe = create("ImageLabel", {
                    Size = UDim2.fromOffset(4, 4),
                    BackgroundTransparency = 1,
                    ImageTransparency = 0.98,
                    Image = content,
                }, parentGui)
                pcall(function()
                    ContentProvider:PreloadAsync({probe})
                end)
                local t0 = os.clock()
                while not probe.IsLoaded and os.clock() - t0 < 5 do
                    task.wait(0.2)
                end
                local good = probe.IsLoaded
                probe:Destroy()
                return good
            end

            local function applyLogo(content)
                for _, t in ipairs(logoTargets) do
                    if t.img.Parent then
                        t.img.Image = content
                        if t.img.Name == "FloatingLogoImage" then
                            t.img.ImageTransparency = 0
                        end
                    end
                end
            end

            local function decalToImage(content)
                local ok, objs = pcall(function()
                    return game:GetObjects(content)
                end)
                if not ok or type(objs) ~= "table" or not objs[1] then return nil end
                local obj = objs[1]
                local tex
                if obj:IsA("Decal") or obj:IsA("Texture") then
                    tex = obj.Texture
                else
                    local d = obj:FindFirstChildWhichIsA("Decal", true) or obj:FindFirstChildWhichIsA("Texture", true)
                    tex = d and d.Texture
                end
                pcall(function() obj:Destroy() end)
                if type(tex) == "string" and tex ~= "" then
                    return tex
                end
                return nil
            end

            for index, id in ipairs(LOGO_ASSETS) do
                if probeImage(id) then
                    if index ~= 1 then applyLogo(id) end
                    logQuiet("[TianHub] logo dimuat: " .. id)
                    return
                end
                local converted = decalToImage(id)
                if converted and probeImage(converted) then
                    applyLogo(converted)
                    logQuiet("[TianHub] logo dimuat (dari Decal): " .. converted)
                    return
                end
            end
            logQuiet("[TianHub] logo belum tersedia; mempertahankan gambar asset tanpa fallback teks")
        end)
    end

    local TianHubBackgroundSync
    local setTianHubBackgroundVisibility

    local gui = create("ScreenGui", {
        Name = "TianHub",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 100,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Enabled = false,
    }, GUI_PARENT)
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)

    keep(gui.Destroying:Connect(function()
        for _, c in ipairs(keptConnections) do
            c:Disconnect()
        end
    end))

    local isOpen = false
    local dragging = false
    local guiLocked = true

    local FLOAT_SIZE = 40
    local FLOAT_RADIUS = 20
    local openButton = create("TextButton", {
        Name = "FloatingOpen",
        Size = UDim2.fromOffset(FLOAT_SIZE, FLOAT_SIZE),
        Position = UDim2.new(0, 14, 0.42, 0),
        BackgroundColor3 = LOGO_BG,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 20,
    }, gui)
    round(openButton, FLOAT_RADIUS)
    local openStroke = outline(openButton, 1.5, 0.35)
    addShimmerRing(openButton, 1.8, 3.2, 2.7)

    local openFallback = create("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = C.text,
        TextSize = 20,
        Font = Enum.Font.GothamBold,
        Visible = false,
        ZIndex = 21,
    }, openButton)
    local openImage = create("ImageLabel", {
        Name = "FloatingLogoImage",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        -- Fill the whole floating menu button with the TIANHUB artwork.
        ScaleType = Enum.ScaleType.Crop,
        -- Wait for the resolved banner texture so the floating button never shows
        -- the raw decal/placeholder while the banner already shows the final image.
        ImageTransparency = 1,
        ZIndex = 22,
    }, openButton)
    round(openImage, FLOAT_RADIUS)
    registerLogo(openImage, openFallback)

    openButton.MouseEnter:Connect(function()
        tween(openButton, 0.1, {BackgroundColor3 = C.panel2})
    end)
    openButton.MouseLeave:Connect(function()
        tween(openButton, 0.1, {BackgroundColor3 = LOGO_BG})
    end)

    local statusPill = create("Frame", {
        Name = "TianHubFloatingStatus",
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -10),
        Size = UDim2.fromOffset(220, 30),
        BackgroundColor3 = Color3.fromRGB(8, 8, 8),
        BackgroundTransparency = 0.28,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 15,
    }, gui)
    round(statusPill, 15)
    create("UIScale", {Scale = 0.75}, statusPill)   -- ukuran status FPS/ping (1 = ukuran asli)
    outline(statusPill, 1, 0.48)
    addShimmerRing(statusPill, 1.6, 3, 2.7)

    local statusLogoFallback = create("TextLabel", {
        Name = "LogoFallback",
        Position = UDim2.fromOffset(6, 5),
        Size = UDim2.fromOffset(19, 19),
        BackgroundColor3 = Color3.fromRGB(38, 38, 38),
        BackgroundTransparency = 0.08,
        Text = "T",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 14,
        Font = Enum.Font.GothamBold,
        ZIndex = 17,
    }, statusPill)
    round(statusLogoFallback, 12)

    local statusLogo = create("ImageLabel", {
        Name = "TianHubStatusLogo",
        Position = UDim2.fromOffset(6, 5),
        Size = UDim2.fromOffset(19, 19),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 18,
    }, statusPill)
    round(statusLogo, 12)
    registerLogo(statusLogo, statusLogoFallback)

    local function makeStatusText(name, text, x, width, font, color, textSize)
        return create("TextLabel", {
            Name = name,
            Position = UDim2.fromOffset(x, 0),
            Size = UDim2.fromOffset(width, 30),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = color or C.text,
            TextSize = textSize or 11,
            Font = font or Enum.Font.GothamSemibold,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
            ZIndex = 17,
        }, statusPill)
    end

    makeStatusText("BrandName", "TIAN", 28, 32, Enum.Font.GothamBold, Color3.fromRGB(255, 255, 255), 9)
    makeStatusText("DividerBrand", "│", 60, 7, Enum.Font.Gotham, Color3.fromRGB(105, 105, 105), 9)
    local statusClock = makeStatusText("Clock", "--:--:--", 67, 51, Enum.Font.Code, Color3.fromRGB(225, 225, 225), 8)
    makeStatusText("DividerClock", "│", 118, 7, Enum.Font.Gotham, Color3.fromRGB(105, 105, 105), 9)
    local statusFpsLabel = makeStatusText("FpsValue", "60 FPS", 125, 40, Enum.Font.GothamSemibold, Color3.fromRGB(255, 255, 255), 8)
    makeStatusText("DividerFps", "│", 165, 7, Enum.Font.Gotham, Color3.fromRGB(105, 105, 105), 9)
    local statusPingLabel = makeStatusText("PingValue", "0 ms", 173, 41, Enum.Font.GothamSemibold, Color3.fromRGB(255, 255, 255), 8)

    local currentFps, currentPing = 60, 0
    do
        local acc, frames = 0, 0
        keep(RunService.Heartbeat:Connect(function(dt)
            acc += dt
            frames += 1
            statusClock.Text = os.date("%H:%M:%S")
            if acc >= 0.5 then
                currentFps = math.floor(frames / acc + 0.5)
                acc, frames = 0, 0
                local okp, ping = pcall(function()
                    return player:GetNetworkPing()
                end)
                currentPing = okp and math.floor(ping * 1000 + 0.5) or 0
                statusFpsLabel.Text = string.format("%d FPS", currentFps)
                statusPingLabel.Text = string.format("%d ms", currentPing)
            end
        end))
    end

    local shell = create("Frame", {
        Name = "Shell",
        Size = UDim2.fromOffset(DESIGN_W, DESIGN_H),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
    }, gui)

    local scale = create("UIScale", {Scale = 1}, shell)
    local userScale = 1
    local popValue = create("NumberValue", {Value = 1}, gui)

    local MIN_W, MIN_H = 560, 350
    local curW, curH = DESIGN_W, DESIGN_H
    local baseScale = 1

    local function setSize(w, h)
        local gs = gui.AbsoluteSize
        local sc = math.max(baseScale, 0.05)
        local maxW = math.max(MIN_W, math.floor(gs.X * 0.98 / sc))
        local maxH = math.max(MIN_H, math.floor(gs.Y * 0.98 / sc))
        curW = math.clamp(w, MIN_W, maxW)
        curH = math.clamp(h, MIN_H, maxH)
        shell.Size = UDim2.fromOffset(curW, curH)
    end

    local function updateScale()
        local fit = 1
        local size = gui.AbsoluteSize
        if size.X > 0 and size.Y > 0 then
            fit = math.min((size.X * 0.94) / DESIGN_W, (size.Y * 0.94) / DESIGN_H)
        end
        fit = math.clamp(fit, 0.4, 1.4)
        local s = fit * math.min(userScale, 1)
        baseScale = s
        scale.Scale = math.max(s * popValue.Value, 0.05)
        setSize(curW, curH)
    end
    updateScale()
    popValue.Changed:Connect(updateScale)
    keep(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale))

    local main = create("CanvasGroup", {
        Name = "Main",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = C.panel,
        BackgroundTransparency = 1, -- let the artwork show through the whole menu shell
        BorderSizePixel = 0,
        GroupTransparency = 0,
    }, shell)
    round(main, 14)
    -- Static thin outline: decorative outer glow and animated edge are disabled.
    outline(main, 1, 0.35, C.line)
    -- Shimmer melingkar dipasang di overlay milik shell (bukan di CanvasGroup) supaya glow luar tidak terpotong.
    local shimmerOverlay = create("Frame", {
        Name = "TianHubShimmerOverlay",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 60,
    }, shell)
    round(shimmerOverlay, 14)
    addShimmerRing(shimmerOverlay, 2.4, 4.5, 2.7)

    local baseTransparency = 0

    local bgImage = create("ImageLabel", {
        Name = "Background",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = BG_ASSET,
        ImageTransparency = 0,
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 0,
    }, main)
    round(bgImage, 14)

    task.spawn(function()
        local ok, objs = pcall(function()
            return game:GetObjects(BG_ASSET)
        end)
        if not ok or type(objs) ~= "table" or not objs[1] then return end
        local obj = objs[1]
        local tex
        if obj:IsA("Decal") or obj:IsA("Texture") then
            tex = obj.Texture
        else
            local d = obj:FindFirstChildWhichIsA("Decal", true) or obj:FindFirstChildWhichIsA("Texture", true)
            tex = d and d.Texture
        end
        pcall(function() obj:Destroy() end)
        if type(tex) == "string" and tex ~= "" and bgImage.Parent then
            if TianHubBackgroundSync then TianHubBackgroundSync.MainOriginal = tex end
            bgImage.Image = tex
            logQuiet("[TianHub] background dimuat (dari Decal): " .. tex)
        end
    end)

    local sidebar = create("Frame", {
        Name = "Sidebar",
        Position = UDim2.fromOffset(SIDE_X, 8),
        Size = UDim2.new(0, SIDE_W, 1, -16),
        BackgroundColor3 = C.panel,
        BackgroundTransparency = 0.16,
        BorderSizePixel = 0,
    }, main)
    round(sidebar, 12)
    outline(sidebar, 1, 0.18, C.line)

    local brandCard = create("Frame", {
        Name = "BrandCard",
        Position = UDim2.fromOffset(8, 8),
        Size = UDim2.new(1, -16, 0, 68),
        BackgroundColor3 = C.panel2,
        BackgroundTransparency = 1, -- match transparent navigation tabs
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, sidebar)
    round(brandCard, 10)

    -- Banner artwork tetap memakai asset identitas asli TianHub.
    -- Hanya layout yang dibuat full-cover seperti referensi; tanpa logo/teks overlay.
    local bannerImage = create("ImageLabel", {
        Name = "TianHubBannerImage",
        Position = UDim2.fromScale(0, 0),
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = TIANHUB_ASSET,
        ImageTransparency = 0,
        -- Crop fills the entire banner rectangle; no empty/black letterbox bars.
        ScaleType = Enum.ScaleType.Crop,
        BorderSizePixel = 0,
    }, brandCard)
    round(bannerImage, 10)

    TianHubBackgroundSync = {
        Main = bgImage,
        Banner = bannerImage,
        MainOriginal = bgImage.Image,
        BannerOriginal = bannerImage.Image,
        MiniBackground = nil,
        MiniOriginal = nil,
        MiniAlbumArt = nil,
        MiniAlbumArtOriginal = nil,
        Visibility = 500,
    }

    setTianHubBackgroundVisibility = function(value)
        local visibility = math.clamp(tonumber(value) or 500, 0, 500)
        TianHubBackgroundSync.Visibility = visibility
        local transparency = 1 - visibility / 500
        for _, image in ipairs({
            TianHubBackgroundSync.Main,
            TianHubBackgroundSync.Banner,
            TianHubBackgroundSync.MiniBackground,
        }) do
            if image and image.Parent then
                pcall(function() image.ImageTransparency = transparency end)
            end
        end
    end

    _G.TianHubBackgroundSync = TianHubBackgroundSync

    outline(brandCard, 1, 0.55)

    -- Lightweight banner shimmer: one UIGradient tween, no per-frame loop.
    -- The overlay is clipped to the banner and does not intercept input.
    local bannerShimmer = create("Frame", {
        Name = "TianHubBannerShimmer",
        Position = UDim2.fromScale(0, 0),
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        ZIndex = bannerImage.ZIndex + 1,
        Active = false,
        Selectable = false,
    }, brandCard)
    round(bannerShimmer, 10)

    local shimmerGradient = Instance.new("UIGradient")
    shimmerGradient.Name = "TianHubShimmerGradient"
    shimmerGradient.Rotation = 18
    shimmerGradient.Color = UI.ShimmerBannerColors()
    shimmerGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0.00, 1.00),
        NumberSequenceKeypoint.new(0.40, 1.00),
        NumberSequenceKeypoint.new(0.50, 0.48),
        NumberSequenceKeypoint.new(0.60, 1.00),
        NumberSequenceKeypoint.new(1.00, 1.00),
    })
    shimmerGradient.Offset = Vector2.new(-1.25, 0)
    shimmerGradient.Parent = bannerShimmer

    -- Slow sweep with a pause between passes keeps the effect subtle and cheap.
    local shimmerTween = TweenService:Create(
        shimmerGradient,
        TweenInfo.new(2.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false, 1.8),
        { Offset = Vector2.new(1.25, 0) }
    )
    shimmerTween:Play()

    -- Gambar tombol menu (FloatingLogoImage) mulai transparan dan baru ditampilkan setelah texture siap.
    -- Dulu cuma dicoba SEKALI (GetObjects tanpa retry + cek IsLoaded satu kali), jadi kalau saat itu
    -- gagal / belum selesai load, tombol tetap kosong selamanya -> kadang muncul kadang ngga.
    -- Sekarang: retry GetObjects, polling sampai gambar siap, dan failsafe terakhir selalu menampilkan gambar.
    local floatingLogoReady = false
    local function showFloatingLogo(image)
        if floatingLogoReady then return end
        if not (openImage and openImage.Parent) then return end
        if type(image) == "string" and image ~= "" then openImage.Image = image end
        openImage.ImageTransparency = 0
        floatingLogoReady = true
    end

    -- Resolve the original TianHub decal into its actual texture URL.
    -- ImageLabel.Image may show blank when given a Decal asset ID directly.
    task.spawn(function()
        for attempt = 1, 6 do
            if not bannerImage.Parent or floatingLogoReady then return end
            local ok, objs = pcall(function()
                return game:GetObjects(TIANHUB_ASSET)
            end)
            if ok and type(objs) == "table" and objs[1] then
                local obj = objs[1]
                local tex
                if obj:IsA("Decal") or obj:IsA("Texture") then
                    tex = obj.Texture
                else
                    local d = obj:FindFirstChildWhichIsA("Decal", true) or obj:FindFirstChildWhichIsA("Texture", true)
                    tex = d and d.Texture
                end
                pcall(function() obj:Destroy() end)
                if type(tex) == "string" and tex ~= "" and bannerImage.Parent then
                    TianHubBackgroundSync.BannerOriginal = tex
                    bannerImage.Image = tex
                    -- texture hasil resolve lebih akurat: boleh menimpa gambar sementara dari jalur fallback
                    if openImage and openImage.Parent then
                        openImage.Image = tex
                        openImage.ImageTransparency = 0
                        floatingLogoReady = true
                    end
                    logQuiet("[TianHub] banner/floating image dimuat dari texture yang sama")
                    return
                end
            end
            task.wait(1.5 * attempt)
        end
    end)

    -- Fallback: preload banner + tombol, tunggu sampai benar-benar loaded (polling), bukan cek sekali.
    task.spawn(function()
        pcall(function()
            ContentProvider:PreloadAsync({bannerImage, openImage})
        end)
        for _ = 1, 80 do -- maks ~20 detik
            if not (bannerImage.Parent and openImage and openImage.Parent) then return end
            if floatingLogoReady then return end
            if bannerImage.IsLoaded and bannerImage.Image ~= "" then
                showFloatingLogo(bannerImage.Image)
                return
            end
            task.wait(0.25)
        end
        -- failsafe: sampai sini gambar belum kebukti loaded, tetap tampilkan daripada tombol kosong
        showFloatingLogo(TianHubBackgroundSync.BannerOriginal or TIANHUB_ASSET)
    end)

    local searchWrap = create("Frame", {
        Position = UDim2.fromOffset(10, 84),
        Size = UDim2.new(1, -20, 0, 32),
        BackgroundColor3 = C.panel,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
    }, sidebar)
    round(searchWrap, 8)
    local searchStroke = outline(searchWrap, 1, 0.2, C.line)
    makeSearchIcon(searchWrap, C.muted, UDim2.new(0, 10, 0.5, 0))
    local search = create("TextBox", {
        Name = "Search",
        Position = UDim2.fromOffset(32, 0),
        Size = UDim2.new(1, -40, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        PlaceholderText = "Search",
        PlaceholderColor3 = C.muted,
        TextColor3 = C.text,
        TextSize = 13,
        Font = Enum.Font.Gotham,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, searchWrap)
    search.Focused:Connect(function()
        tween(searchStroke, 0.1, {Transparency = 0})
    end)
    search.FocusLost:Connect(function()
        tween(searchStroke, 0.1, {Transparency = 0.2})
    end)

    local navWrap = create("Frame", {
        Position = UDim2.fromOffset(8, 126),
        Size = UDim2.new(1, -16, 1, -184),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    }, sidebar)

    local navHolder = create("ScrollingFrame", {
        Name = "NavigationScroll",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, navWrap)
    create("UIListLayout", {
        -- No gaps: all navigation items visually merge into the solid sidebar.
        Padding = UDim.new(0, 0),
        SortOrder = Enum.SortOrder.LayoutOrder,

        HorizontalAlignment = Enum.HorizontalAlignment.Left,
    }, navHolder)

    create("Frame", {
        Position = UDim2.new(0, 12, 1, -52),
        Size = UDim2.new(1, -24, 0, 1),
        BackgroundColor3 = C.line,
        BackgroundTransparency = 0.32,
        BorderSizePixel = 0,
    }, sidebar)

    local avatarBtn = create("ImageButton", {
        Position = UDim2.new(0, 10, 1, -44),
        Size = UDim2.fromOffset(34, 34),
        BackgroundColor3 = C.panel2,
        BackgroundTransparency = 0.12,
        AutoButtonColor = false,
        Image = "",
    }, sidebar)
    round(avatarBtn, 17)
    outline(avatarBtn, 1.2, 0.22, C.line)
    task.spawn(function()
        local ok, thumb = pcall(function()
            return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
        end)
        if ok and avatarBtn.Parent then
            avatarBtn.Image = thumb
        end
    end)

    local realName = player.Name
    local function maskName(n)
        local keepN = math.min(3, #n)
        return string.sub(n, 1, keepN) .. string.rep("*", math.clamp(#n - keepN, 3, 7))
    end
    local nameHidden = true

    local namePill = create("Frame", {
        Position = UDim2.new(0, 50, 1, -44),
        Size = UDim2.new(1, -60, 0, 34),
        BackgroundColor3 = C.panel,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
    }, sidebar)
    round(namePill, 17)
    outline(namePill, 1, 0.24, C.line)

    local nameLabel = create("TextLabel", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -44, 1, 0),
        BackgroundTransparency = 1,
        Text = maskName(realName),
        TextColor3 = C.text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, namePill)

    local eyeBtn = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -3, 0.5, 0),
        Size = UDim2.fromOffset(28, 28),
        BackgroundColor3 = C.hover,
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, namePill)
    round(eyeBtn, 14)
    local eyeIcon = makeIcon(eyeBtn, "eye", 16, C.muted, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))

    local function refreshEye(hover)
        local color = hover and C.text or C.muted
        eyeIcon.Set(nameHidden and "eye-off" or "eye")
        eyeIcon.SetColor(color, false)
    end
    refreshEye(false)
    eyeBtn.MouseEnter:Connect(function()
        tween(eyeBtn, 0.1, {BackgroundTransparency = 0.3})
        refreshEye(true)
    end)
    eyeBtn.MouseLeave:Connect(function()
        tween(eyeBtn, 0.1, {BackgroundTransparency = 1})
        refreshEye(false)
    end)
    eyeBtn.Activated:Connect(function()
        nameHidden = not nameHidden
        nameLabel.Text = nameHidden and maskName(realName) or realName
        refreshEye(false)
    end)

    local content = create("Frame", {
        Name = "Content",
        Position = UDim2.new(0, CONTENT_X, 0, 0),
        Size = UDim2.new(1, -CONTENT_X, 1, 0),
        BackgroundColor3 = C.panel,
        BackgroundTransparency = 1, -- match transparent navigation tabs
        BorderSizePixel = 0,
    }, main)

    local topbar = create("Frame", {
        Size = UDim2.new(1, 0, 0, 54),
        BackgroundColor3 = C.panel,
        BackgroundTransparency = 1, -- match transparent navigation tabs
        BorderSizePixel = 0,
    }, content)
    create("Frame", {
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, 0),
        Size = UDim2.new(1, -24, 0, 1),
        BackgroundColor3 = C.line,
        BackgroundTransparency = 0.6,
        BorderSizePixel = 0,
    }, topbar)

    local titleIcon = makeIcon(topbar, TABS[1].Icon, 20, C.text, UDim2.new(0, 28, 0.5, 0), Vector2.new(0.5, 0.5))
    onAccent(function()
        titleIcon.SetColor(accent, false)
    end)
    local pageTitle = create("TextLabel", {
        Position = UDim2.fromOffset(50, 7),
        Size = UDim2.new(1, -140, 0, 22),
        BackgroundTransparency = 1,
        Text = TABS[1].Name,
        TextColor3 = C.text,
        TextSize = 18,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, topbar)
    local pageDesc = create("TextLabel", {
        Position = UDim2.fromOffset(50, 29),
        Size = UDim2.new(1, -140, 0, 16),
        BackgroundTransparency = 1,
        Text = TABS[1].Desc,
        TextColor3 = C.muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, topbar)

    local function makeTopButton(posX, hoverColor, drawFn)
        local b = create("TextButton", {
            Size = UDim2.fromOffset(30, 30),
            Position = UDim2.new(1, posX, 0, 12),
            BackgroundColor3 = C.panel2,
            BackgroundTransparency = 1, -- match transparent navigation tabs
            Text = "",
            AutoButtonColor = false,
        }, topbar)
        round(b, 8)
        drawFn(b)
        b.MouseEnter:Connect(function()
            tween(b, 0.1, {BackgroundColor3 = hoverColor})
        end)
        b.MouseLeave:Connect(function()
            tween(b, 0.1, {BackgroundColor3 = C.panel2})
        end)
        return b
    end

    local minimize = makeTopButton(-76, C.hover, function(b)
        bar(b, 11, 2, 15, 15, 0, C.text)
    end)
    local close = makeTopButton(-40, C.red, function(b)
        bar(b, 13, 2, 15, 15, 45, C.text)
        bar(b, 13, 2, 15, 15, -45, C.text)
    end)
    -- Tombol minimize (-) dan close (x) disembunyikan (handler tetap ada supaya kode lain tidak error).
    minimize.Visible = false
    close.Visible = false

    -- Status script PREMIUM (di kiri tombol minimize/close): hanya tulisan besar tanpa box.
    -- Shimmer: gradient putih menyapu teks dengan rotasi/durasi/jeda yang sama seperti banner menu GUI.
    -- (UIGradient pada TextLabel mewarnai teks; TextLabel tanpa background jadi tidak ada kotak.)
    pcall(function() -- fungsi terpisah: tidak menambah jumlah local fungsi induk (batas 200)
        local premiumLabel = create("TextLabel", {
            Name = "TianHubPremiumBadge",
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -18, 0, 8),
            Size = UDim2.fromOffset(150, 38),
            BackgroundTransparency = 1,
            Text = "PREMIUM",
            TextColor3 = Color3.fromRGB(255, 255, 255),
            TextSize = 26,
            Font = Enum.Font.GothamBlack,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, topbar)
        local base = Color3.fromRGB(150, 150, 158)
        local premiumGrad = Instance.new("UIGradient")
        premiumGrad.Name = "TianHubPremiumTextShimmer"
        premiumGrad.Rotation = 18
        premiumGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, base),
            ColorSequenceKeypoint.new(0.36, base),
            ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(0.64, base),
            ColorSequenceKeypoint.new(1.00, base),
        })
        premiumGrad.Offset = Vector2.new(-1.25, 0)
        premiumGrad.Parent = premiumLabel
        TweenService:Create(
            premiumGrad,
            TweenInfo.new(2.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false, 1.0),
            { Offset = Vector2.new(1.25, 0) }
        ):Play()

        -- beri ruang supaya judul/deskripsi halaman tidak menabrak tulisan
        pageTitle.Size = UDim2.new(1, -230, 0, 22)
        pageDesc.Size = UDim2.new(1, -230, 0, 16)
    end)

    local pageHolder = create("Frame", {
        Position = UDim2.new(0, 0, 0, 55),
        Size = UDim2.new(1, 0, 1, -55),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    }, content)

    local navButtons = {}
    local pages = {}
    local scrollFrames = {}
    local selectedTab = nil

    local function setScrollLock(locked)
        for _, sf in ipairs(scrollFrames) do
            sf.ScrollingEnabled = not locked
        end
    end

    for index, tab in ipairs(TABS) do
        local b = create("TextButton", {
            Name = tab.Name .. "Nav",
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundColor3 = C.panel,
            -- Clean navigation: tabs stay transparent; only the active indicator changes.
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = index,
        }, navHolder)

        local indicator = create("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(3, 18),
            BackgroundColor3 = accent,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = 4,
        }, b)
        round(indicator, 2)
        onAccent(function()
            indicator.BackgroundColor3 = accent
        end)

        local iconBadge = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0, 24, 0.5, 0),
            Size = UDim2.fromOffset(26, 26),
            BackgroundColor3 = C.panel2,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 2,
        }, b)

        local navIcon = makeIcon(iconBadge, tab.Icon, 18, C.muted,
            UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))

        local label = create("TextLabel", {
            Position = UDim2.fromOffset(44, 0),
            Size = UDim2.new(1, -50, 1, 0),
            BackgroundTransparency = 1,
            Text = tab.Name,
            TextColor3 = C.muted,
            TextSize = 13,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 2,
        }, b)

        local data = {button = b, active = false}
        onAccent(function()
            if data.active then navIcon.SetColor(accent, false) end
        end)
        function data.setActive(active)
            data.active = active
            -- No per-tab cards or borders: blue-silver text and a slim active marker only.
            b.BackgroundTransparency = 1
            navIcon.SetColor(active and accent or C.muted, true)
            tween(label, 0.12, {TextColor3 = active and C.sub or C.muted})
            label.Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium
            indicator.Visible = active
            if active then
                indicator.Size = UDim2.fromOffset(3, 8)
                tween(indicator, 0.16, {Size = UDim2.fromOffset(3, 18)})
            end
        end

        b.MouseEnter:Connect(function()
            if data.active or not canHover() then return end
            -- Gentle electric-blue hover is applied to icon/text, not a boxed background.
            tween(label, 0.12, {TextColor3 = C.sub})
            navIcon.SetColor(C.sub, true)
        end)
        b.MouseLeave:Connect(function()
            if data.active then return end
            tween(label, 0.12, {TextColor3 = C.muted})
            navIcon.SetColor(C.muted, true)
        end)

        navButtons[tab.Name] = data

        local scroll = create("Frame", {
            Name = tab.Name .. "Page",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Visible = false,
        }, pageHolder)

        local function makeColumn(order)
            local sf = create("ScrollingFrame", {
                Name = "Column" .. order,
                Position = UDim2.new((order - 1) * 0.5, order == 1 and 12 or 5, 0, 0),
                Size = UDim2.new(0.5, -17, 1, 0),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 2,
                ScrollBarImageColor3 = C.muted,
                ScrollBarImageTransparency = 0.25,
                CanvasSize = UDim2.new(),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingDirection = Enum.ScrollingDirection.Y,
            }, scroll)
            table.insert(scrollFrames, sf)
            create("UIPadding", {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 40),
                PaddingLeft = UDim.new(0, 1),
                PaddingRight = UDim.new(0, 5),
            }, sf)
            create("UIListLayout", {
                Padding = UDim.new(0, 8),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, sf)
            return sf
        end
        pages[tab.Name] = {scroll = scroll, columns = {makeColumn(1), makeColumn(2)}}
    end

    local tabInfo = {}
    for _, tab in ipairs(TABS) do
        tabInfo[tab.Name] = tab
    end

    local function setPage(name)
        if selectedTab == name then return end
        selectedTab = name
        local info = tabInfo[name]
        pageTitle.Text = name
        pageDesc.Text = info and info.Desc or ""
        if info then
            titleIcon.Set(info.Icon)
            titleIcon.SetColor(accent, false)
        end

        for navName, data in pairs(navButtons) do
            data.setActive(navName == name)
            if navName ~= name then
                -- Navigation remains visually open; no boxed inactive tab fill.
                data.button.BackgroundTransparency = 1
            end
        end

        for pageName, p in pairs(pages) do
            p.scroll.Visible = pageName == name
        end
    end

    for name, data in pairs(navButtons) do
        data.button.Activated:Connect(function()
            setPage(name)
        end)
    end
    setPage(TABS[1].Name)

    local controls = {}
    local compactMode = false
    local compactTargets = {}

    -- TianHub purple-glass GroupBox skin. Visual-only: feature controls and callbacks remain untouched.
    local function registerCardShine(card, stroke)
        if not card or not stroke then return end
        stroke.Color = UI.ShimmerBase(C.line)
        stroke.Thickness = 1.7
        stroke.Transparency = 0.14
    end

    local function makeCard(pageName, title, columnIndex)
        local cleanName = string.gsub(title, "%W", "")
        local card = create("Frame", {
            Name = cleanName .. "Card",
            Size = UDim2.new(1, -4, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = C.panel,
            BackgroundTransparency = 0.40,
            BorderSizePixel = 0,
        }, pages[pageName].columns[columnIndex or 1])
        round(card, 15)

        local cardStroke = outline(card, 2.2, 0.06)
        registerCardShine(card, cardStroke)
        cardStroke.Thickness = 2.2
        cardStroke.Transparency = 0.04

        -- Two-layer perimeter treatment: a broad soft halo plus a sharp moving
        -- highlight. Both stay on the GroupBox outline; the card surface stays clear.
        local cardGlowStroke = Instance.new("UIStroke")
        cardGlowStroke.Name = "TianHubGroupBoxOuterGlow"
        cardGlowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        -- Narrower outer shimmer footprint while keeping the glow bright and substantial.
        cardGlowStroke.Thickness = 3.2
        cardGlowStroke.Transparency = 0.56
        cardGlowStroke.Color = UI.ShimmerBase(accent)
        cardGlowStroke.Parent = card

        local glowGradient = Instance.new("UIGradient")
        glowGradient.Name = "TianHubGroupBoxOuterGlowGradient"
        glowGradient.Color = UI.ShimmerGlowColors()
        glowGradient.Parent = cardGlowStroke

        local cardEdgeGradient = Instance.new("UIGradient")
        cardEdgeGradient.Name = "TianHubGroupBoxEdgeGradient"
        cardEdgeGradient.Color = UI.ShimmerEdgeColors()
        cardEdgeGradient.Rotation = 0
        cardEdgeGradient.Parent = cardStroke

        TweenService:Create(
            cardEdgeGradient,
            TweenInfo.new(2.7, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
            { Rotation = 360 }
        ):Play()
        TweenService:Create(
            glowGradient,
            TweenInfo.new(3.8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
            { Rotation = -360 }
        ):Play()
        TweenService:Create(
            cardGlowStroke,
            TweenInfo.new(1.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
            { Transparency = 0.34, Thickness = 4.0 }
        ):Play()

        local header = create("TextButton", {
            Size = UDim2.new(1, 0, 0, 48),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
        }, card)
        local titleLabel = create("TextLabel", {
            Position = UDim2.fromOffset(14, 0),
            Size = UDim2.new(1, -48, 1, 0),
            BackgroundTransparency = 1,
            Text = title,
            TextColor3 = C.text,
            TextSize = 15,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, header)
        local chevron = makeChevron(header, C.muted, UDim2.new(1, -22, 0.5, 0))

        header.MouseEnter:Connect(function()
            chevron.SetColor(accent)
            tween(cardStroke, 0.14, {Color = UI.ShimmerBase(accent), Transparency = 0.04, Thickness = 1.9})
        end)
        header.MouseLeave:Connect(function()
            chevron.SetColor(C.muted)
            tween(cardStroke, 0.16, {Color = UI.ShimmerBase(C.line), Transparency = 0.14, Thickness = 1.7})
        end)

        local line = create("Frame", {
            Position = UDim2.new(0, 14, 0, 48),
            Size = UDim2.new(1, -28, 0, 1),
            BackgroundColor3 = C.line,
            BackgroundTransparency = 0.58,
            BorderSizePixel = 0,
        }, card)

        local clip = create("Frame", {
            Position = UDim2.fromOffset(0, 49),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ClipsDescendants = true,
        }, card)
        local body = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, clip)
        local bodyLayout = create("UIListLayout", {
            Padding = UDim.new(0, 7),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, body)
        local bodyPad = create("UIPadding", {
            PaddingTop = UDim.new(0, 12),
            PaddingBottom = UDim.new(0, 12),
            PaddingLeft = UDim.new(0, 12),
            PaddingRight = UDim.new(0, 12),
        }, body)

        local opened = true
        local token = 0
        header.Activated:Connect(function()
            opened = not opened
            token += 1
            local myToken = token
            local s = math.max(scale.Scale, 0.05)
            local hh = compactMode and 40 or 48
            local cardH = card.AbsoluteSize.Y / s
            local currentH = clip.AbsoluteSize.Y / s
            local fullH = body.AbsoluteSize.Y / s

            card.AutomaticSize = Enum.AutomaticSize.None
            clip.AutomaticSize = Enum.AutomaticSize.None
            card.Size = UDim2.new(1, -4, 0, cardH)
            clip.Size = UDim2.new(1, 0, 0, currentH)
            local clipTarget = opened and fullH or 0
            local cardTarget = opened and (hh + 1 + fullH) or hh
            tween(chevron.Holder, 0.15, {Rotation = opened and 0 or -90})
            tween(line, 0.15, {BackgroundTransparency = opened and 0.58 or 1})
            tween(cardStroke, 0.15, {Transparency = opened and 0.14 or 0.22})
            tween(clip, 0.18, {Size = UDim2.new(1, 0, 0, clipTarget)})
            local t = tween(card, 0.18, {Size = UDim2.new(1, -4, 0, cardTarget)})
            t.Completed:Connect(function()
                if opened and myToken == token then
                    clip.AutomaticSize = Enum.AutomaticSize.Y
                    clip.Size = UDim2.new(1, 0, 0, 0)
                    card.AutomaticSize = Enum.AutomaticSize.Y
                    card.Size = UDim2.new(1, -4, 0, 0)
                end
            end)
        end)

        table.insert(compactTargets, {applyCompact = function(c)
            local hh = c and 40 or 48
            header.Size = UDim2.new(1, 0, 0, hh)
            titleLabel.TextSize = c and 13 or 15
            line.Position = UDim2.new(0, 14, 0, hh)
            clip.Position = UDim2.fromOffset(0, hh + 1)
            if not opened then card.Size = UDim2.new(1, -4, 0, hh) end
            bodyLayout.Padding = UDim.new(0, c and 5 or 7)
            bodyPad.PaddingTop = UDim.new(0, c and 7 or 10)
            bodyPad.PaddingBottom = UDim.new(0, c and 8 or 12)
        end})

        return body
    end

    local function makeToggle(parent, labelText, defaultValue, onChanged)
        local row = create("TextButton", {
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundColor3 = C.hover,
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
        }, parent)
        row.BackgroundTransparency = 1
        round(row, 6)

        local label = create("TextLabel", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -42, 1, 0),
            BackgroundTransparency = 1,
            Text = labelText,
            TextColor3 = C.text,
            TextSize = 13,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        table.insert(compactTargets, {applyCompact = function(c)
            row.Size = UDim2.new(1, 0, 0, c and 25 or 32)
            label.TextSize = c and 11 or 12
        end})

        local state = defaultValue == true
        local ON_BOX  = Color3.fromRGB(255, 255, 255) -- putih
        local ON_TEXT = Color3.fromRGB(255, 255, 255)
        local box = create("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            BackgroundColor3 = state and ON_BOX or C.bg,
            BorderSizePixel = 0,
        }, row)
        round(box, 4)
        local stroke = outline(box, 1.2, state and 0.15 or 0.55, state and ON_BOX or C.muted)

        local checkIcon = makeIcon(box, "check", 12, C.bg,
            UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), true)
        checkIcon.Holder.Visible = state

        onAccent(function()
            checkIcon.SetColor(C.bg, false)
            if state then
                stroke.Color = ON_BOX
                box.BackgroundColor3 = ON_BOX
                label.TextColor3 = ON_TEXT
            end
        end)

        row.MouseEnter:Connect(function()
            tween(row, 0.1, {BackgroundTransparency = 0.72})
            tween(stroke, 0.1, {Transparency = 0.12})
        end)
        row.MouseLeave:Connect(function()
            tween(row, 0.1, {BackgroundTransparency = 1})
            tween(stroke, 0.1, {Transparency = state and 0.15 or 0.55})
        end)

        local function setState(value, silent)
            state = value == true
            checkIcon.Holder.Visible = state
            -- Toggle state changes are immediate; only the feature callback runs as before.
            box.BackgroundColor3 = state and ON_BOX or C.bg
            stroke.Transparency = state and 0.15 or 0.55
            stroke.Color = state and ON_BOX or C.muted
            label.TextColor3 = state and ON_TEXT or C.sub
            if onChanged and not silent then
                task.defer(pcall, onChanged, state)
            end
        end
        label.TextColor3 = state and ON_TEXT or C.sub
        row.Activated:Connect(function()
            setState(not state)
        end)
        return {
            Row = row,
            Get = function() return state end,
            Set = function(v, fire) setState(v, not fire) end,
            Reset = function() setState(defaultValue == true, false) end,
        }
    end

    local function makeSlider(parent, labelText, minValue, maxValue, defaultValue, onChanged, suffix, precision)
        suffix = suffix or ""
        local valueScale = 10 ^ (precision or 0)
        local holder = create("Frame", {
            Size = UDim2.new(1, 0, 0, 46),
            BackgroundTransparency = 1,
        }, parent)
        local nameLabel = create("TextLabel", {
            Position = UDim2.fromOffset(6, 1),
            Size = UDim2.new(1, -78, 0, 18),
            BackgroundTransparency = 1,
            Text = labelText,
            TextColor3 = C.text,
            TextSize = 12,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, holder)
        local valueLabel = create("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -8, 0, 2),
            Size = UDim2.fromOffset(64, 18),
            BackgroundTransparency = 1,
            Text = tostring(defaultValue) .. suffix,
            TextColor3 = accentText(),
            TextSize = 12,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, holder)

        local hit = create("TextButton", {
            Position = UDim2.fromOffset(6, 22),
            Size = UDim2.new(1, -12, 0, 22),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
        }, holder)
        table.insert(compactTargets, {applyCompact = function(c)
            holder.Size = UDim2.new(1, 0, 0, c and 38 or 46)
            nameLabel.Size = UDim2.new(1, -62, 0, c and 16 or 18)
            valueLabel.Size = UDim2.fromOffset(46, c and 16 or 18)
            hit.Position = UDim2.fromOffset(6, c and 17 or 22)
        end})

        local trackBar = create("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 8, 0.5, 0),
            Size = UDim2.new(1, -16, 0, 4),
            BackgroundColor3 = C.off,
            BorderSizePixel = 0,
        }, hit)
        round(trackBar, 2)
        local isDragging = false
        local pct = math.clamp((defaultValue - minValue) / (maxValue - minValue), 0, 1)
        local fill = create("Frame", {
            Size = UDim2.new(pct, 0, 1, 0),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
        }, trackBar)
        round(fill, 2)
        local fillGrad = Instance.new("UIGradient")
        fillGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
        })
        fillGrad.Parent = fill
        local knob = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(12, 12),
            Position = UDim2.new(pct, 0, 0.5, 0),
            BackgroundColor3 = C.text,
            BorderSizePixel = 0,
            ZIndex = 2,
        }, trackBar)
        round(knob, 7)
        outline(knob, 2, 0, Color3.fromRGB(255, 255, 255))
        onAccent(function()
            if not isDragging then valueLabel.TextColor3 = accentText() end
        end)

        local value = defaultValue

        local function apply(v, fire)
            v = math.clamp(math.floor(v * valueScale + 0.5) / valueScale, minValue, maxValue)
            if fire and v == value then return end
            local ratio = (v - minValue) / (maxValue - minValue)
            value = v

            fill.Size = UDim2.new(ratio, 0, 1, 0)
            knob.Position = UDim2.new(ratio, 0, 0.5, 0)
            valueLabel.Text = tostring(v) .. suffix
            if onChanged and fire then
                task.defer(pcall, onChanged, v)
            end
        end
        local function setFromX(x)
            local width = math.max(trackBar.AbsoluteSize.X, 1)
            local ratio = math.clamp((x - trackBar.AbsolutePosition.X) / width, 0, 1)
            apply(minValue + (maxValue - minValue) * ratio, true)
        end

        local function setGrab(on)
            tween(knob, 0.08, {Size = on and UDim2.fromOffset(15, 15) or UDim2.fromOffset(12, 12)})
            tween(valueLabel, 0.08, {TextColor3 = on and C.text or accentText()})
        end

        hit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                isDragging = true
                setScrollLock(true)
                setGrab(true)
                setFromX(input.Position.X)
            end
        end)
        keep(UserInputService.InputChanged:Connect(function(input)
            if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                setFromX(input.Position.X)
            end
        end))
        keep(UserInputService.InputEnded:Connect(function(input)
            if isDragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                isDragging = false
                setScrollLock(false)
                setGrab(false)
            end
        end))

        return {
            Holder = holder,
            Get = function() return value end,
            Set = function(v, fire) apply(v, fire == true) end,
            Reset = function() apply(defaultValue, true) end,
        }
    end

    local function makeDropdown(parent, labelText, options, defaultValue, onChanged, optionImageResolver, enableSearch)
        local HAS_IMG = type(optionImageResolver) == "function"
        local ITEM_H = HAS_IMG and 96 or 34
        local BOX_H = HAS_IMG and 120 or 34
        local COMPACT_BOX_H = HAS_IMG and 100 or 28
        local listH = math.min(#options * ITEM_H + 6, 330)

        local holder = create("Frame", {
            Size = UDim2.new(1, 0, 0, BOX_H + 6),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
        }, parent)

        local button = create("TextButton", {
            Position = UDim2.fromOffset(4, 3),
            Size = UDim2.new(1, -8, 0, BOX_H),
            BackgroundColor3 = C.bg,
            Text = "",
            AutoButtonColor = false,
        }, holder)
        round(button, 7)
        local btnStroke = outline(button, 1, 0.6)

        create("TextLabel", {
            Position = HAS_IMG and UDim2.new(0, 12, 0.5, -20) or UDim2.fromOffset(10, 0),
            Size = HAS_IMG and UDim2.new(1, -146, 0, 16) or UDim2.new(0.45, -10, 1, 0),
            BackgroundTransparency = 1,
            Text = labelText,
            TextColor3 = C.sub,
            TextSize = 12,
            Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, button)

        local selected = table.find(options, defaultValue) and defaultValue or options[1]
        local selectedAvatarImage, selectedSlot
        if HAS_IMG then
            -- Slot di kanan: thumbnail full body statis (fallback) + ViewportFrame yang muter 360 derajat.
            selectedSlot = create("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -34, 0.5, 0),
                Size = UDim2.new(0, 92, 1, -14),
                BackgroundColor3 = C.hover,
                BackgroundTransparency = 0.6,
                ClipsDescendants = true,
            }, button)
            round(selectedSlot, 9)
            outline(selectedSlot, 1, 0.5, Color3.fromRGB(255, 255, 255))
            create("UIPadding", {
                PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3),
                PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3),
            }, selectedSlot)
            selectedAvatarImage = create("ImageLabel", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = "",
                ScaleType = Enum.ScaleType.Fit,
            }, selectedSlot)
        end
        local valueText = create("TextLabel", {
            Position = HAS_IMG and UDim2.new(0, 12, 0.5, -2) or UDim2.new(0.45, 0, 0, 0),
            Size = HAS_IMG and UDim2.new(1, -146, 0, 22) or UDim2.new(0.55, -30, 1, 0),
            BackgroundTransparency = 1,
            Text = selected,
            TextColor3 = accentText(),
            TextSize = HAS_IMG and 14 or 12,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = HAS_IMG and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, button)
        onAccent(function()
            valueText.TextColor3 = accentText()
        end)
        local chevron = makeChevron(button, C.muted, UDim2.new(1, -16, 0.5, 0))

        local list = create("ScrollingFrame", {
            Position = UDim2.fromOffset(4, BOX_H + 8),
            Size = UDim2.new(1, -8, 0, listH),
            BackgroundColor3 = C.bg,
            BorderSizePixel = 0,
            Visible = false,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = C.muted,
            ClipsDescendants = true,
        }, holder)
        round(list, 7)
        outline(list, 1, 0.6)
        create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, list)
        create("UIPadding", {
            PaddingTop = UDim.new(0, 3),
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 3),
            PaddingRight = UDim.new(0, 3),
        }, list)

        -- Optional lightweight search field for long dropdown libraries.
        local searchBox
        if enableSearch then
            searchBox = create("TextBox", {
                Name = "DropdownSearch",
                Size = UDim2.new(1, 0, 0, 30),
                BackgroundColor3 = C.panel2,
                BackgroundTransparency = 0.08,
                BorderSizePixel = 0,
                ClearTextOnFocus = false,
                PlaceholderText = "Cari lagu berdasarkan judul...",
                PlaceholderColor3 = C.muted,
                Text = "",
                TextColor3 = C.text,
                TextSize = 11,
                Font = Enum.Font.Gotham,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 0,
            }, list)
            round(searchBox, 6)
            create("UIPadding", {
                PaddingLeft = UDim.new(0, 9),
                PaddingRight = UDim.new(0, 6),
            }, searchBox)
        end

        local open = false
        local optionButtons = {}
        local optionImageCache = {}
        local optionImageLabels = {}
        local optionImageLoading = {}
        local optionImageQueue = {}
        local optionImageWorkerCount = 0
        local MAX_OPTION_IMAGE_WORKERS = 3
        local currentBoxH = BOX_H
        local optionUserIds = {}
        local rowSpinners = {}
        local selectedSpinner
        local selectedSpinToken = 0

        -- ===== Avatar full body muter 360 derajat (ViewportFrame) =====
        local PlayersSvc = game:GetService("Players")
        local RunSvc = game:GetService("RunService")
        local modelCache, modelWaiters = {}, {}
        local spinners = {}
        local spinConn

        local function getAvatarModel(userId, cb)
            local cached = modelCache[userId]
            if cached ~= nil then
                cb(cached or nil)
                return
            end
            if modelWaiters[userId] then
                table.insert(modelWaiters[userId], cb)
                return
            end
            modelWaiters[userId] = { cb }
            task.spawn(function()
                local model
                local ok = false
                -- pemain yang lagi ada di server: clone karakter aslinya biar proporsi kepala/rambut 100% pas
                pcall(function()
                    local live = PlayersSvc:GetPlayerByUserId(userId)
                    local char = live and live.Character
                    if char and char:FindFirstChild("Head") and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart) then
                        local arch = char.Archivable
                        char.Archivable = true
                        local okc, c = pcall(char.Clone, char)
                        char.Archivable = arch
                        if okc and c then model = c; ok = true end
                    end
                end)
                if not model then
                    ok = pcall(function()
                        local desc = PlayersSvc:GetHumanoidDescriptionFromUserId(userId)
                        model = PlayersSvc:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
                    end)
                end
                if ok and model then
                    for _, d in ipairs(model:GetDescendants()) do
                        if d:IsA("BasePart") then
                            d.Anchored = true
                            d.LocalTransparencyModifier = 0
                        elseif d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ForceField") then
                            d:Destroy()
                        end
                    end
                    local hum = model:FindFirstChildOfClass("Humanoid")
                    if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
                    -- tunggu mesh/tekstur (termasuk kepala) selesai dimuat biar nggak ada bagian yang kosong
                    pcall(function()
                        game:GetService("ContentProvider"):PreloadAsync(model:GetDescendants())
                    end)
                    local head = model:FindFirstChild("Head")
                    if head and head:IsA("BasePart") then head.Transparency = 0 end
                    modelCache[userId] = model
                else
                    modelCache[userId] = false
                end
                local waiters = modelWaiters[userId]
                modelWaiters[userId] = nil
                for _, f in ipairs(waiters or {}) do
                    pcall(f, modelCache[userId] or nil)
                end
            end)
        end

        local function ensureSpinLoop()
            if spinConn then return end
            spinConn = RunSvc.RenderStepped:Connect(function(dt)
                local any = false
                for h in pairs(spinners) do
                    if h.alive and h.clone and h.vp and h.vp.Parent then
                        any = true
                        h.angle = (h.angle + dt * 0.7) % (math.pi * 2)
                        h.clone:PivotTo(CFrame.new(h.pos) * CFrame.Angles(0, h.angle, 0))
                        -- kepala (+ aksesori kepala) dikunci diem ngadep depan, cuma badan yang muter
                        if h.headParts then
                            for i, hp in ipairs(h.headParts) do
                                if hp.Parent then hp.CFrame = h.headCF[i] end
                            end
                        end
                    elseif not h.alive then
                        spinners[h] = nil
                    end
                end
                if not any and next(spinners) == nil and spinConn then
                    spinConn:Disconnect()
                    spinConn = nil
                end
            end)
        end

        -- container = Frame tempat viewport, staticImage = gambar statis yang disembunyikan saat viewport siap
        local function startSpinner(container, userId, staticImage)
            local handle = { alive = true, angle = 0 }
            if true then -- ganti ke false kalau mau badan muter 360 lagi
                -- thumbnail diem: pakai gambar statis aja, tanpa ViewportFrame
                function handle.Stop() handle.alive = false end
                if staticImage and staticImage.Parent then staticImage.Visible = true end
                return handle
            end
            function handle.Stop()
                handle.alive = false
                spinners[handle] = nil
                if handle.vp then pcall(function() handle.vp:Destroy() end) end
                handle.vp, handle.clone = nil, nil
                if staticImage and staticImage.Parent then staticImage.Visible = true end
            end
            getAvatarModel(userId, function(model)
                if not handle.alive or not model or not container.Parent then return end
                local clone = model:Clone()
                local root = clone:FindFirstChild("HumanoidRootPart") or clone.PrimaryPart
                local pos = root and root.Position or Vector3.new(0, 0, 0)
                local bbCf, size = clone:GetBoundingBox()
                local vp = Instance.new("ViewportFrame")
                vp.BackgroundTransparency = 1
                vp.BorderSizePixel = 0
                vp.Size = UDim2.fromScale(1, 1)
                vp.Ambient = Color3.fromRGB(190, 190, 190)
                vp.LightColor = Color3.fromRGB(255, 255, 255)
                vp.LightDirection = Vector3.new(-0.5, -0.6, -1)
                clone.Parent = vp
                local cam = Instance.new("Camera")
                cam.FieldOfView = 30
                -- fokus ke tengah badan (kepala sampai kaki), sedikit margin biar kepala nggak kepotong
                local focus = Vector3.new(pos.X, bbCf.Position.Y, pos.Z)
                local dist = (size.Y * 0.56) / math.tan(math.rad(15))
                cam.CFrame = CFrame.lookAt(focus + Vector3.new(0, 0, dist), focus)
                cam.Parent = vp
                vp.CurrentCamera = cam
                vp.Parent = container
                handle.vp, handle.clone, handle.pos = vp, clone, pos
                -- cari kepala + aksesori yang nempel di kepala (rambut, topi, wajah) biar nggak ikut muter
                do
                    local head = clone:FindFirstChild("Head")
                    local parts, cfs = {}, {}
                    local faceFront = CFrame.new(pos) * CFrame.Angles(0, math.pi, 0) * CFrame.new(-pos)
                    local function addHeadPart(part)
                        if part and part:IsA("BasePart") then
                            part.Transparency = part.Name == "Handle" and part.Transparency or 0
                            parts[#parts + 1] = part
                            cfs[#cfs + 1] = faceFront * part.CFrame
                        end
                    end
                    if head then
                        addHeadPart(head)
                        -- aksesori kepala: nempel lewat attachment yang namanya ada di Head, atau lewat weld ke Head
                        local function isHeadAccessory(acc)
                            for _, d in ipairs(acc:GetDescendants()) do
                                if d:IsA("Attachment") then
                                    local ha = head:FindFirstChild(d.Name)
                                    if ha and ha:IsA("Attachment") then return true end
                                    local n = string.lower(d.Name)
                                    if n:find("hair", 1, true) or n:find("hat", 1, true) or n:find("face", 1, true) then return true end
                                elseif d:IsA("Weld") or d:IsA("WeldConstraint") or d:IsA("Motor6D") then
                                    if d.Part0 == head or d.Part1 == head then return true end
                                end
                            end
                            return false
                        end
                        for _, acc in ipairs(clone:GetDescendants()) do
                            if acc:IsA("Accessory") and isHeadAccessory(acc) then
                                for _, d in ipairs(acc:GetDescendants()) do
                                    if d:IsA("BasePart") then addHeadPart(d) end
                                end
                            end
                        end
                        handle.headParts, handle.headCF = parts, cfs
                        for i, hp in ipairs(parts) do hp.CFrame = cfs[i] end
                    end
                end
                if staticImage then staticImage.Visible = false end
                spinners[handle] = true
                ensureSpinLoop()
            end)
            return handle
        end

        local function resolveUserId(opt, cb)
            if optionUserIds[opt] then cb(optionUserIds[opt]) return end
            task.spawn(function()
                local ok, userId = pcall(optionImageResolver, opt)
                if ok and tonumber(userId) then
                    optionUserIds[opt] = tonumber(userId)
                    cb(optionUserIds[opt])
                end
            end)
        end

        local function updateSelectedSpinner()
            if not HAS_IMG or not selectedSlot then return end
            selectedSpinToken = selectedSpinToken + 1
            local token = selectedSpinToken
            if selectedSpinner then selectedSpinner.Stop(); selectedSpinner = nil end
            local opt = selected
            resolveUserId(opt, function(userId)
                if token ~= selectedSpinToken then return end
                selectedSpinner = startSpinner(selectedSlot, userId, selectedAvatarImage)
            end)
        end

        local function stopRowSpin(opt)
            local h = rowSpinners[opt]
            if type(h) == "table" then h.Stop() end
            rowSpinners[opt] = nil
        end

        local function startRowSpin(opt, slot, img)
            if not HAS_IMG or rowSpinners[opt] then return end
            rowSpinners[opt] = true
            resolveUserId(opt, function(userId)
                if rowSpinners[opt] ~= true then return end
                rowSpinners[opt] = startSpinner(slot, userId, img)
            end)
        end

        local function refreshSize()
            local closedH = currentBoxH + 6
            holder.Size = UDim2.new(1, 0, 0, open and (closedH + listH + 4) or closedH)
            button.Size = UDim2.new(1, -8, 0, currentBoxH)
            list.Position = UDim2.fromOffset(4, closedH + 2)
            list.Visible = open
        end

        local function loadOptionImage(opt)
            if type(optionImageResolver) ~= "function" then return end
            if optionImageCache[opt] ~= nil or optionImageLoading[opt] then return end
            if not optionImageLabels[opt] then return end
            optionImageLoading[opt] = true
            table.insert(optionImageQueue, opt)
            if optionImageWorkerCount >= MAX_OPTION_IMAGE_WORKERS then return end
            optionImageWorkerCount = optionImageWorkerCount + 1
            task.spawn(function()
                while #optionImageQueue > 0 do
                    local current = table.remove(optionImageQueue, 1)
                    if current then
                        local ok, userId = pcall(optionImageResolver, current)
                        if ok and tonumber(userId) then
                            optionUserIds[current] = tonumber(userId)
                            local imageUrl = "rbxthumb://type=Avatar&id=" .. tostring(userId) .. "&w=150&h=150"
                            optionImageCache[current] = imageUrl
                            local imageLabel = optionImageLabels[current]
                            if imageLabel and imageLabel.Parent then imageLabel.Image = imageUrl end
                            if current == selected and selectedAvatarImage then selectedAvatarImage.Image = imageUrl end
                        else
                            optionImageCache[current] = false
                        end
                        optionImageLoading[current] = nil
                    end
                    task.wait(0.02)
                end
                optionImageWorkerCount = math.max(0, optionImageWorkerCount - 1)
            end)
        end

        local function loadVisibleOptionImages()
            if not open or type(optionImageResolver) ~= "function" then return end
            local top = list.AbsolutePosition.Y
            local bottom = top + list.AbsoluteSize.Y
            for opt, imageLabel in pairs(optionImageLabels) do
                local row = optionButtons[opt] and optionButtons[opt].row
                if row and row.AbsolutePosition.Y + row.AbsoluteSize.Y >= top
                        and row.AbsolutePosition.Y <= bottom then
                    loadOptionImage(opt)
                end
            end
        end

        local function setOpen(v)
            open = v
            refreshSize()
            if open then
                task.defer(loadVisibleOptionImages)
                local entry = optionButtons[selected]
                if entry and entry.slot then startRowSpin(selected, entry.slot, entry.img) end
            else
                for opt in pairs(optionButtons) do stopRowSpin(opt) end
            end
            tween(chevron.Holder, 0.15, {Rotation = open and 180 or 0})
            tween(btnStroke, 0.12, {Transparency = open and 0.2 or 0.6})
        end

        local function refreshChecks()
            for value, o in pairs(optionButtons) do
                local isSel = value == selected
                o.row.BackgroundTransparency = isSel and 0.85 or 1
                o.dot.Visible = isSel
                o.label.TextColor3 = isSel and C.text or C.sub
            end
        end

        local function select(v, silent)
            if not table.find(options, v) then return end
            selected = v
            valueText.Text = v
            if selectedAvatarImage then
                selectedAvatarImage.Image = (type(optionImageCache[v]) == "string" and optionImageCache[v]) or ""
                if optionImageCache[v] == nil then loadOptionImage(v) end
                updateSelectedSpinner()
            end
            refreshChecks()
            if onChanged and not silent then
                task.defer(pcall, onChanged, v)
            end
        end

        for i, opt in ipairs(options) do
            local ob = create("TextButton", {
                Size = UDim2.new(1, 0, 0, ITEM_H),
                BackgroundColor3 = C.hover,
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = i,
            }, list)
            ob.BackgroundTransparency = 1
            round(ob, 5)
            local dot = create("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 2, 0.5, 0),
                Size = UDim2.fromOffset(4, 4),
                BackgroundColor3 = accent,
                BorderSizePixel = 0,
                Visible = false,
            }, ob)
            round(dot, 3)
            onAccent(function()
                dot.BackgroundColor3 = accent
            end)
            local optionAvatarImage, optionSlot
            if HAS_IMG then
                -- Kiri: nama. Kanan: thumbnail full body (muter 360 kalau dipilih / di-hover).
                optionSlot = create("Frame", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -8, 0.5, 0),
                    Size = UDim2.new(0, 72, 1, -12),
                    BackgroundColor3 = C.hover,
                    BackgroundTransparency = 0.6,
                    ClipsDescendants = true,
                }, ob)
                round(optionSlot, 8)
                outline(optionSlot, 1, 0.55, Color3.fromRGB(255, 255, 255))
                create("UIPadding", {
                    PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2),
                    PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2),
                }, optionSlot)
                optionAvatarImage = create("ImageLabel", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Image = "",
                    ScaleType = Enum.ScaleType.Fit,
                }, optionSlot)
                optionImageLabels[opt] = optionAvatarImage
            end
            local l = create("TextLabel", {
                Position = UDim2.fromOffset(HAS_IMG and 14 or 22, 0),
                Size = UDim2.new(1, HAS_IMG and -100 or -28, 1, 0),
                BackgroundTransparency = 1,
                Text = opt,
                TextColor3 = C.sub,
                TextSize = HAS_IMG and 13 or 12,
                Font = Enum.Font.Gotham,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, ob)
            ob.MouseEnter:Connect(function()
                if not canHover() then return end
                tween(ob, 0.1, {BackgroundTransparency = (selected == opt) and 0.75 or 0.6})
                if optionSlot then startRowSpin(opt, optionSlot, optionAvatarImage) end
            end)
            ob.MouseLeave:Connect(function()
                tween(ob, 0.1, {BackgroundTransparency = (selected == opt) and 0.85 or 1})
                if optionSlot and opt ~= selected then stopRowSpin(opt) end
            end)
            ob.Activated:Connect(function()
                select(opt)
                setOpen(false)
            end)
            optionButtons[opt] = {label = l, dot = dot, row = ob, slot = optionSlot, img = optionAvatarImage}
        end

        if searchBox then
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                local query = string.lower((searchBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
                local visibleCount = 0
                for _, opt in ipairs(options) do
                    local entry = optionButtons[opt]
                    local show = query == "" or string.find(string.lower(opt), query, 1, true) ~= nil
                    entry.row.Visible = show
                    if show then
                        visibleCount = visibleCount + 1
                        entry.row.LayoutOrder = visibleCount
                    end
                end
                -- Keep the search field at the top of the scrolling list.
                searchBox.LayoutOrder = -1
                if visibleCount == 0 then
                    -- The empty state is conveyed by the empty filtered list; no extra
                    -- per-keystroke GUI objects are created.
                end
                list.CanvasPosition = Vector2.new(0, 0)
            end)
        end
        refreshChecks()
        if type(optionImageResolver) == "function" then
            list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                task.defer(loadVisibleOptionImages)
            end)
            -- Warm the selected preview and first screen of preset thumbnails while the menu is idle.
            task.defer(function()
                updateSelectedSpinner()
                loadOptionImage(selected)
                for i, opt in ipairs(options) do
                    if i > 7 then break end
                    loadOptionImage(opt)
                end
            end)
        end

        button.Activated:Connect(function()
            setOpen(not open)
        end)

        table.insert(compactTargets, {
            applyCompact = function(isCompact)
                currentBoxH = isCompact and COMPACT_BOX_H or BOX_H
                refreshSize()
            end,
        })

        return {
            Holder = holder,
            Get = function() return selected end,
            Set = function(v, fire) select(v, not fire) end,
            Reset = function() select(defaultValue, false) end,
        }
    end

    local function makeButton(parent, text, onClick)
        local b = create("TextButton", {
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = C.bg,
            Text = text,
            TextColor3 = C.text,
            TextSize = 13,
            Font = Enum.Font.GothamMedium,
            AutoButtonColor = false,
        }, parent)
        round(b, 8)
        local st = outline(b, 1, 0.4)
        b.MouseEnter:Connect(function()
            tween(b, 0.1, {BackgroundColor3 = C.panel2})
            tween(st, 0.1, {Transparency = 0.05})
        end)
        b.MouseLeave:Connect(function()
            tween(b, 0.1, {BackgroundColor3 = C.bg})
            tween(st, 0.1, {Transparency = 0.4})
        end)
        b.MouseButton1Down:Connect(function()
            tween(b, 0.06, {BackgroundColor3 = C.hover})
        end)
        b.Activated:Connect(function()
            tween(b, 0.1, {BackgroundColor3 = C.panel2})
            if onClick then onClick() end
        end)
        return b
    end

    local function makeNote(parent, text, height)
        return create("TextLabel", {
            Size = UDim2.new(1, 0, 0, height or 40),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = C.muted,
            TextSize = 12,
            Font = Enum.Font.Gotham,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
        }, parent)
    end

    local function makeInfoRow(parent, key, val)
        local row = create("Frame", {
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundTransparency = 1,
        }, parent)
        create("TextLabel", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(0.5, -8, 1, 0),
            BackgroundTransparency = 1,
            Text = key,
            TextColor3 = C.sub,
            TextSize = 12,
            Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)
        local valueLabel = create("TextLabel", {
            Position = UDim2.fromScale(0.5, 0),
            Size = UDim2.new(0.5, -8, 1, 0),
            BackgroundTransparency = 1,
            Text = tostring(val),
            TextColor3 = C.text,
            TextSize = 12,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)
        return {
            Row = row,
            Value = valueLabel,
            SetValue = function(v) valueLabel.Text = tostring(v) end,
        }
    end

    local ACCENTS = {
        {"TianHub White",  Color3.fromRGB(255, 255, 255)},
        {"TianHub Pink",   Color3.fromRGB(255, 65, 190)},
        {"TianHub Purple", Color3.fromRGB(170, 91, 255)},
        {"Platinum",       Color3.fromRGB(240, 242, 246)},
        {"Lavender",       Color3.fromRGB(220, 160, 255)},
    }

    local function makeAccentPicker(parent, labelText)
        local holder = create("Frame", {
            Size = UDim2.new(1, 0, 0, 58),
            BackgroundTransparency = 1,
        }, parent)
        create("TextLabel", {
            Position = UDim2.fromOffset(8, 3),
            Size = UDim2.new(1, -16, 0, 20),
            BackgroundTransparency = 1,
            Text = labelText,
            TextColor3 = C.text,
            TextSize = 13,
            Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, holder)
        local row = create("Frame", {
            Position = UDim2.fromOffset(10, 28),
            Size = UDim2.new(1, -20, 0, 26),
            BackgroundTransparency = 1,
        }, holder)
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 9),
            SortOrder = Enum.SortOrder.LayoutOrder,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        }, row)

        local selected = ACCENTS[1][1]
        local swatches = {}

        local function refresh()
            for name, s in pairs(swatches) do
                s.Transparency = (name == selected) and 0 or 1
            end
        end
        local function select(name)
            for _, a in ipairs(ACCENTS) do
                if a[1] == name then
                    selected = name
                    refresh()
                    setAccent(a[2])
                    return
                end
            end
        end

        for i, a in ipairs(ACCENTS) do
            local sw = create("TextButton", {
                Size = UDim2.fromOffset(20, 20),
                BackgroundColor3 = a[2],
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = i,
            }, row)
            round(sw, 10)
            swatches[a[1]] = outline(sw, 2, 1, C.text)
            sw.Activated:Connect(function()
                select(a[1])
            end)
        end
        refresh()

        return {
            Holder = holder,
            Get = function() return selected end,
            Set = function(v) select(v) end,
            Reset = function() select(ACCENTS[1][1]) end,
        }
    end

    local currentToast = nil
    local function toast(text)
        local n = controls["Notifications"]
        if n and not n.Get() then return end
        if currentToast and currentToast.Parent then currentToast:Destroy() end
        local t = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, -60),
            Size = UDim2.fromOffset(300, 42),
            BackgroundColor3 = C.panel2,
            BorderSizePixel = 0,
            ZIndex = 400,
        }, UI.gui)
        round(t, 12)
        outline(t, 1, 0.2)
        create("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 12, 0.5, 0),
            Size = UDim2.fromOffset(8, 8),
            BackgroundColor3 = C.text,
            BorderSizePixel = 0,
            ZIndex = 401,
        }, t)
        local dot = t:FindFirstChildOfClass("Frame")
        if dot then round(dot, 8) end
        create("TextLabel", {
            Position = UDim2.fromOffset(30, 0),
            Size = UDim2.new(1, -40, 1, 0),
            BackgroundTransparency = 1,
            Text = (UI.Tr and UI.Tr(text)) or text,
            TextColor3 = C.text,
            TextSize = 14,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 401,
        }, t)
        currentToast = t
        tween(t, 0.22, {Position = UDim2.new(0.5, 0, 0, 14)})
        task.delay(2.2, function()
            if t.Parent then
                local tw = tween(t, 0.2, {Position = UDim2.new(0.5, 0, 0, -60)})
                tw.Completed:Once(function()
                    if t.Parent then t:Destroy() end
                end)
            end
        end)
    end

    local hideToken = 0

    -- Animasi buka/tutup dikembalikan (sama dengan versi yang garis GroupBox-nya normal):
    -- tween GroupTransparency/popValue memaksa CanvasGroup "Main" ter-render ulang,
    -- sehingga stroke gradient GroupBox langsung tergambar (tanpa perlu pencet/scroll).
    local function openUI()
        isOpen = true
        hideToken += 1
        shell.Visible = true
        tween(openStroke, 0.12, {Transparency = 0})
        popValue.Value = 0.95
        main.GroupTransparency = 1
        tween(popValue, 0.15, {Value = 1})
        tween(main, 0.15, {GroupTransparency = baseTransparency})
    end

    local function hideUI(callback)
        isOpen = false
        hideToken += 1
        local myToken = hideToken
        tween(openStroke, 0.12, {Transparency = 0.45})
        tween(popValue, 0.12, {Value = 0.95})
        local t = tween(main, 0.12, {GroupTransparency = 1})
        t.Completed:Once(function()
            if not isOpen and myToken == hideToken then
                shell.Visible = false
                if callback then callback() end
            end
        end)
    end

    do
        local a = makeCard("Settings", "General", 1)
        controls["Show Status"] = makeToggle(a, "Show Status", true, function(v)
            statusPill.Visible = v
        end)
        controls["UI Animations"] = makeToggle(a, "UI Animations", true, function(v)
            animationsEnabled = v
        end)
        controls["Interface Scale"] = makeSlider(a, "Interface Scale", 50, 120, 95, function(v)
            userScale = v / 100
            updateScale()
        end, "%")
        controls["UI Opacity"] = makeSlider(a, "UI Opacity", 70, 200, 96, function(v)
            baseTransparency = 1 - v / 100
            if isOpen then main.GroupTransparency = baseTransparency end
        end, "%")
        setTianHubBackgroundVisibility(500)

        local b = makeCard("Settings", "Accent Color", 2)
        controls["Accent Color"] = makeAccentPicker(b, "Accent")

        local w = makeCard("Settings", "Window", 2)
        controls["Lock GUI"] = makeToggle(w, "Lock GUI", true, function(v)
            guiLocked = v == true
            toast(guiLocked and "GUI position locked" or "GUI position unlocked")
        end)
        makeButton(w, "Reset Position", function()
            shell.Position = UDim2.fromScale(0.5, 0.5)
            toast("Window position reset")
        end)

        -- Compact Mode moved into this script's Settings tab.
        local compactCard = makeCard("Settings", "Preferences", 2)
        controls["Compact Mode"] = makeToggle(compactCard, "Compact Mode", true, function(v)
            compactMode = v
            for _, item in ipairs(compactTargets) do
                if item.applyCompact then
                    item.applyCompact(v)
                elseif item.object and item.object.Parent then
                    local h = v and item.compact or item.normal
                    item.object.Size = UDim2.new(1, 0, 0, h)
                    if item.kind == "slider" then
                        local hit = item.object:FindFirstChildWhichIsA("TextButton")
                        if hit then hit.Position = UDim2.fromOffset(16, v and 21 or 26) end
                    end
                end
            end
        end)

        -- Defaults: status pill shown; main TianHub UI remains enabled.
        statusPill.Visible = true
        controls["Show Status"].Set(true, true)
        controls["Lock GUI"].Set(true, true)
        controls["Compact Mode"].Set(true, true)
    end

    do
        local execName = "Unknown"
        pcall(function()
            if identifyexecutor then
                local n, v = identifyexecutor()
                execName = tostring(n) .. (v and (" " .. tostring(v)) or "")
            end
        end)
        local ageDays = player.AccountAge
        local ageText = string.format("%dy %dm %dd", math.floor(ageDays / 365), math.floor((ageDays % 365) / 30), (ageDays % 365) % 30)
        local membership = (tostring(player.MembershipType):gsub("Enum.MembershipType.", ""))

        local a = makeCard("Settings", "Player", 1)
        local rowDN = makeInfoRow(a, "Display Name", player.DisplayName)
        local rowUN = makeInfoRow(a, "Username", "@" .. player.Name)
        local rowID = makeInfoRow(a, "User ID", player.UserId)
        UI.setStreamer = function(on)
            rowDN.SetValue(on and "Hidden" or player.DisplayName)
            rowUN.SetValue(on and "@hidden" or ("@" .. player.Name))
            rowID.SetValue(on and "Hidden" or player.UserId)
        end
        makeInfoRow(a, "Account Age", ageText)
        makeInfoRow(a, "Membership", membership)
        makeInfoRow(a, "Executor", execName)

        local s = makeCard("Settings", "Server", 2)
        makeInfoRow(s, "Place ID", game.PlaceId)
        makeInfoRow(s, "Job ID", string.sub(game.JobId, 1, 8) .. "...")

        local ab = makeCard("Settings", "About", 2)
        makeInfoRow(ab, "Name", HUB_NAME)
        makeInfoRow(ab, "Version", HUB_VERSION)
    end

    -- ===== HOME TAB =====
    xpcall(function() -- fungsi sendiri: menghindari batas 200 local di fungsi utama
        local startTime = os.clock()
        local gameName = "..."
        local function hasText(v) return type(v) == "string" and v ~= "" end
        local GOOD, WARN, BAD = Color3.fromRGB(110, 220, 140), Color3.fromRGB(240, 200, 90), Color3.fromRGB(240, 100, 100)

        -- lapisan gelap bergradasi di atas gambar supaya teks tetap terbaca
        local function addShade(parent, topT, bottomT)
            local shade = create("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = 0,
                BorderSizePixel = 0,
            }, parent)
            round(shade, 10)
            create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(topT, bottomT) }, shade)
            return shade
        end

        local function label(parent, props)
            props.BackgroundTransparency = 1
            props.Font = props.Font or Enum.Font.Gotham
            props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
            props.TextTruncate = Enum.TextTruncate.AtEnd
            return create("TextLabel", props, parent)
        end

        -- ===== Profil (avatar asli kita) =====
        local profile = makeCard("Home", "Profil", 1)
        local prow = create("Frame", {
            Size = UDim2.new(1, 0, 0, 112),
            BackgroundTransparency = 1,
        }, profile)
        local avatarFrame = create("Frame", {
            Size = UDim2.fromOffset(104, 104),
            Position = UDim2.fromOffset(2, 4),
            BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0,
            ClipsDescendants = true,
        }, prow)
        round(avatarFrame, 14)
        outline(avatarFrame, 1.5, 0.35, Color3.fromRGB(255, 255, 255))
        local avatarImg = create("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = string.format("rbxthumb://type=AvatarBust&id=%d&w=150&h=150", player.UserId),
            ScaleType = Enum.ScaleType.Crop,
        }, avatarFrame)
        round(avatarImg, 14)
        local function greeting(hidden)
            return "Halo, " .. (hidden and "Streamer" or player.DisplayName) .. "!"
        end
        local heroTitle = label(prow, {
            Position = UDim2.fromOffset(122, 8), Size = UDim2.new(1, -126, 0, 26),
            Text = greeting(false), TextColor3 = C.text, TextSize = 18, Font = Enum.Font.GothamBold,
        })
        local heroUser = label(prow, {
            Position = UDim2.fromOffset(122, 36), Size = UDim2.new(1, -126, 0, 16),
            Text = "@" .. player.Name, TextColor3 = C.muted, TextSize = 12,
        })
        local ageDays = player.AccountAge
        local ageText = string.format("%dy %dm", math.floor(ageDays / 365), math.floor((ageDays % 365) / 30))
        local membership = (tostring(player.MembershipType):gsub("Enum.MembershipType.", ""))
        label(prow, {
            Position = UDim2.fromOffset(122, 62), Size = UDim2.new(1, -126, 0, 16),
            Text = "Akun " .. ageText .. "  •  " .. membership, TextColor3 = C.sub, TextSize = 12,
        })
        label(prow, {
            Position = UDim2.fromOffset(122, 84), Size = UDim2.new(1, -126, 0, 16),
            Text = HUB_NAME .. " Premium  •  " .. HUB_VERSION, TextColor3 = C.muted, TextSize = 11,
            Font = Enum.Font.GothamMedium,
        })
        local prevStreamer = UI.setStreamer
        UI.setStreamer = function(on)
            if prevStreamer then prevStreamer(on) end
            heroTitle.Text = greeting(on)
            heroUser.Text = on and "@hidden" or ("@" .. player.Name)
            avatarImg.ImageTransparency = on and 1 or 0
        end

        -- ===== Bahasa (pilih Indonesia / English, pakai thumbnail bendera) =====
        do
            local LANG_FILE = "TianHub_language.txt"
            local langCode = "id"
            pcall(function()
                local loc = tostring(game:GetService("LocalizationService").RobloxLocaleId or ""):lower()
                if loc ~= "" and loc:sub(1, 2) ~= "id" then langCode = "en" end
            end)
            pcall(function()
                if type(isfile) == "function" and type(readfile) == "function" and isfile(LANG_FILE) then
                    local saved = tostring(readfile(LANG_FILE)):lower():gsub("%s+", "")
                    if saved == "es" then saved = "en" end
                    if saved == "en" or saved == "id" then langCode = saved end
                end
            end)

            -- Teks asli script ditulis Indonesia. "id" = tampil apa adanya, "en" = diterjemahkan.
            local EN_EXACT = {
                ["Belum diatur"] = "Not set",
                ["AKTIF"] = "ON",
                ["NONAKTIF"] = "OFF",
                ["Salin"] = "Copy",
                ["tidak terbaca"] = "unreadable",
                ["Controller belum ketemu, pakai fallback tombol"] = "Controller not found yet, using the button fallback",
                ["Killer pakai King's Scourge"] = "Killer is using King's Scourge",
                ["Killer tidak pakai King's Scourge"] = "Killer is not using King's Scourge",
                ["Memindai perk killer..."] = "Scanning killer perks...",
                ["Enabled — drop instan saat killer beneran masuk area pallet"] = "Enabled: instant drop when the killer actually enters the pallet area",
                ["Status: ga tersedia"] = "Status: unavailable",
                ["Status: siap"] = "Status: ready",
                ["Status: memuat..."] = "Status: loading...",
                ["ga tersedia"] = "unavailable",
                ["Snake Step: kecepatan crouch"] = "Snake Step: crouch speed",
                ["karakter belum siap"] = "character not ready",
                ["sedang digantung"] = "currently hooked",
                ["sedang melakukan aksi"] = "busy with another action",
                ["buka roda"] = "open wheel",
                ["Executor kamu tidak mensupport setfpscap!"] = "Your executor does not support setfpscap!",
                ["Killer: Tidak ada data"] = "Killer: no data",
                ["Karakter tidak ditemukan!"] = "Character not found!",
                ["Gagal memuat aset dari server!"] = "Failed to load assets from the server!",
                ["Morph berhasil diterapkan!"] = "Morph applied!",
                ["Preset berhasil diterapkan"] = "Preset applied",
                ["username (tanpa @)"] = "username (without @)",
                ["Masukkan username dulu!"] = "Enter a username first!",
                ["Avatar dikembalikan"] = "Avatar restored",
                ["Gagal mengembalikan avatar"] = "Failed to restore avatar",
                ["Character tidak ditemukan"] = "Character not found",
                ["Preset tidak valid"] = "Invalid preset",
                ["Head tidak ditemukan"] = "Head not found",
                ["Headless aktif!"] = "Headless on!",
                ["Headless dimatikan"] = "Headless off",
                ["Korblox Right Leg aktif!"] = "Korblox Right Leg on!",
                ["Korblox dimatikan"] = "Korblox off",
                ["Right Leg tidak ditemukan"] = "Right Leg not found",
                ["Cari lagu berdasarkan judul..."] = "Search songs by title...",
                ["Jam Romawi"] = "Roman Clock",
                ["Lepas"] = "Release",
                ["Ga ada survivor di depan"] = "No survivor in front",
                ["Cuma jalan pas jadi killer Hidden"] = "Only works as the Hidden killer",
                ["Tombol skill Hidden ga ketemu"] = "Hidden skill button not found",
                ["Ga didukung di executor ini"] = "Not supported on this executor",
                ["Tombol Combo Hidden"] = "Hidden Combo Button",
                ["Dongak Kamera Otomatis"] = "Auto Camera Look-Up",
                ["Tinggi Dongak Kamera"] = "Camera Look-Up Angle",
                ["Dongak Kamera Otomatis (Knock)"] = "Auto Camera Look-Up (Knock)",
                ["Tinggi Dongak Kamera (Knock)"] = "Camera Look-Up Angle (Knock)",
                ["Jeda Loncat > Dash"] = "Jump > Dash Delay",
                ["Kamu sudah menggendong"] = "You are already carrying someone",
                ["Ga ada survivor knocked di dekatmu"] = "No knocked survivor nearby",
                ["Remote gendong ga ketemu"] = "Carry remote not found",
                ["Tombol Dash Combo Knock"] = "Dash Combo Knock Button",
                ["Jarak Gendong"] = "Carry Range",
                ["Mencari server..."] = "Searching for a server...",
                ["Mencari server baru (sedikit pemain)..."] = "Searching for a new server (few players)...",
                ["Server lain tidak ditemukan"] = "No other server found",
                ["Isi nama config terlebih dahulu"] = "Enter a config name first",
                ["Executor tidak mendukung writefile"] = "Executor does not support writefile",
                ["Gagal membuat data config"] = "Failed to build config data",
                ["Gagal menyimpan config"] = "Failed to save config",
                ["Executor tidak mendukung readfile/isfile"] = "Executor does not support readfile/isfile",
                ["Gagal membaca config"] = "Failed to read config",
                ["Format config tidak valid"] = "Invalid config format",
                ["Masukkan nama config"] = "Enter a config name",
                ["Executor ini tidak mendukung Save Key."] = "This executor does not support Save Key.",
                ["CARA PAKAI CONFIG\n• Save: tulis nama config, klik Save\n• Load: pilih Saved Configs, klik Load\n• Load akan menerapkan kembali setting fitur yang tersimpan\n• Auto Load: config terakhir dapat dipulihkan saat script start\n• Delete: hapus config yang dipilih"] = "HOW TO USE CONFIGS\n• Save: type a config name, tap Save\n• Load: pick it in Saved Configs, tap Load\n• Load re-applies the saved feature settings\n• Auto Load: restores the last config when the script starts\n• Delete: removes the selected config",
                ["Bahasa"] = "Language",
                ["Profil"] = "Profile",
                ["Sesi"] = "Session",
                ["Pemain"] = "Players",
                ["Waktu main"] = "Play time",
                ["Pemain di Map"] = "Players in Map",
                ["Game Didukung"] = "Supported Game",
                ["Game didukung"] = "Supported game",
                ["Game saat ini"] = "Current game",
                ["Game ini belum didukung"] = "This game is not supported yet",
                ["Pembuat"] = "Creator",
                ["Versi"] = "Version",
                ["Memuat..."] = "Loading...",
                ["● Memuat"] = "● Loading",
                ["● Didukung"] = "● Supported",
                ["● Tidak dikenal"] = "● Unknown",
                ["Salin Discord"] = "Copy Discord",
                ["Salin Link"] = "Copy Link",
                ["Tidak pakai item"] = "No item",
                ["Folder Emotes game tidak ketemu"] = "Game Emotes folder not found",
                ["Pilih config terlebih dahulu"] = "Select a config first",
                ["Daftar config diperbarui"] = "Config list refreshed",
                ["Gagal menghapus config"] = "Failed to delete config",
                ["File config tidak ditemukan atau executor tidak mendukung delfile"] = "Config file not found or executor does not support delfile",
                ["Tidak ada key yang tersimpan"] = "No saved key",
                ["Save key direset. Execute berikutnya akan minta key lagi"] = "Saved key reset. The next execution will ask for a key again",
                ["Gagal mereset save key"] = "Failed to reset saved key",
                ["Status key diperbarui"] = "Key status updated",
                ["Status: key tersimpan. Execute berikutnya langsung masuk tanpa input key."] = "Status: key saved. The next execution will skip key input.",
                ["Status: tidak ada key tersimpan. Execute berikutnya akan minta key."] = "Status: no saved key. The next execution will ask for a key.",
            }
            local EN_PATTERNS = {
                {"^Halo, (.+)!$", "Hello, %1!"},
                {"^Akun (.+)$", "Account %1"},
                {"^(.-) belum diatur$", "%1 is not set"},
                {"^(.-) disalin$", "%1 copied"},
                {"^Executor tidak mendukung salin: (.+)$", "Executor does not support copy: %1"},
                {"^Config dihapus: (.+)$", "Config deleted: %1"},
                {"^Config tersimpan: (.+)$", "Config saved: %1"},
                {"^Config dimuat: (.+)$", "Config loaded: %1"},
                {"^Config tidak ditemukan: (.+)$", "Config not found: %1"},
                {"^tidak bisa emote: (.+)$", "cannot emote: %1"},
                {"^Perk: (.*)tidak terbaca$", "Perk: %1unreadable"},
                {"^Item: (.+)$", "Item: %1"},
                {"^(.-) dtk$", "%1 s"},
                {"^Gagal memuat (.+)$", "Failed to load %1"},
                {"^Username tidak ditemukan: (.+)$", "Username not found: %1"},
                {"^Pindah server %((.+)$", "Switching server (%1"},
                {"^(.-): gagal dimuat$", "%1: failed to load"},
                {"^(.-): animasi tidak bisa dimainkan$", "%1: animation cannot be played"},
                {"^(.-) emote ditemukan %(tombol G / ikon di layar%)$", "%1 emotes found (G key / on-screen icon)"},
                {"^(.-)ga tersedia$", "%1unavailable"},
            }

            local TRANS = {
                en = {EN_EXACT, EN_PATTERNS},
            }

            local function translate(s)
                if type(s) ~= "string" or s == "" then return s end
                local tag, rest = s:match("^(%[%u+%] )(.*)$")
                if tag then return tag .. translate(rest) end
                local set = TRANS[langCode]
                if not set then return s end
                local hit = set[1][s]
                if hit then return hit end
                for _, p in ipairs(set[2]) do
                    local out, n = s:gsub(p[1], p[2])
                    if n > 0 then return out end
                end
                return s
            end
            UI.Tr = function(s)
                if langCode ~= "id" then return translate(s) end
                return s
            end

            -- Terjemahkan satu label. Teks asli disimpan di atribut supaya bisa dikembalikan ke Indonesia.
            local function applyLabel(o)
                if not (o:IsA("TextLabel") or o:IsA("TextButton")) then return end
                local cur = o.Text
                if cur == "" then return end
                local base = o:GetAttribute("TH_Orig")
                if base == nil or cur ~= o:GetAttribute("TH_Set") then base = cur end
                local want = (langCode ~= "id") and translate(base) or base
                if want ~= cur then
                    o:SetAttribute("TH_Orig", base)
                    o:SetAttribute("TH_Set", want)
                    o.Text = want
                end
            end
            local homeScroll = pages["Home"] and pages["Home"].scroll
            local function hookLabel(o)
                if not (o:IsA("TextLabel") or o:IsA("TextButton")) or o:GetAttribute("TH_Hook") then return end
                o:SetAttribute("TH_Hook", true)
                o:GetPropertyChangedSignal("Text"):Connect(function()
                    if langCode ~= "id" then applyLabel(o) end
                end)
            end
            local function applyBox(o)
                if not o:IsA("TextBox") then return end
                local base = o:GetAttribute("TH_Orig") or o.PlaceholderText
                o:SetAttribute("TH_Orig", base)
                o.PlaceholderText = (langCode ~= "id") and translate(base) or base
            end
            local function applyAll()
                local n = 0
                for _, o in ipairs(gui:GetDescendants()) do
                    pcall(hookLabel, o)
                    pcall(applyLabel, o)
                    pcall(applyBox, o)
                    n = n + 1
                    if n % 400 == 0 then task.wait() end
                end
            end
            -- label baru (tab lain, tombol floating) ikut dipantau dan diterjemahkan
            gui.DescendantAdded:Connect(function(o)
                task.defer(function()
                    pcall(hookLabel, o)
                    if langCode ~= "id" then pcall(applyLabel, o) pcall(applyBox, o) end
                end)
            end)

            -- ===== kartu pilih bahasa =====
            local langCard = makeCard("Home", "Bahasa", 1)
            local langRow = create("Frame", {
                Size = UDim2.new(1, 0, 0, 108),
                BackgroundTransparency = 1,
            }, langCard)

            local FLAG_RED, FLAG_NAVY = Color3.fromRGB(206, 17, 38), Color3.fromRGB(1, 33, 105)
            local function flagBar(parent, color, size, rot)
                return create("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                    Size = size, Rotation = rot or 0,
                    BackgroundColor3 = color, BorderSizePixel = 0,
                }, parent)
            end
            local function drawIndonesia(f)
                create("Frame", {
                    Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = FLAG_RED, BorderSizePixel = 0,
                }, f)
                create("Frame", {
                    Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5),
                    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
                }, f)
            end
            local function drawEnglish(f)
                f.BackgroundColor3 = FLAG_NAVY
                local white = Color3.new(1, 1, 1)
                flagBar(f, white, UDim2.fromScale(1.4, 0.2), 33)
                flagBar(f, white, UDim2.fromScale(1.4, 0.2), -33)
                flagBar(f, FLAG_RED, UDim2.fromScale(1.4, 0.07), 33)
                flagBar(f, FLAG_RED, UDim2.fromScale(1.4, 0.07), -33)
                flagBar(f, white, UDim2.fromScale(0.16, 1))
                flagBar(f, white, UDim2.fromScale(1, 0.3))
                flagBar(f, FLAG_RED, UDim2.fromScale(0.09, 1))
                flagBar(f, FLAG_RED, UDim2.fromScale(1, 0.17))
            end
            local tiles = {}
            local function refreshTiles()
                for code, t in pairs(tiles) do
                    local sel = (code == langCode)
                    tween(t.stroke, 0.15, {
                        Color = sel and accent or C.muted,
                        Thickness = sel and 2 or 1,
                        Transparency = sel and 0 or 0.6,
                    })
                    t.name.TextColor3 = sel and C.text or C.muted
                    t.dot.Visible = sel
                    t.dot.BackgroundColor3 = accent
                end
            end

            local function setLang(code, silent)
                if code ~= "id" and code ~= "en" then return end
                langCode = code
                refreshTiles()
                task.spawn(applyAll)
                pcall(function()
                    if type(writefile) == "function" then writefile(LANG_FILE, code) end
                end)
                if not silent then
                    toast(code == "en" and "Language: English" or "Bahasa: Indonesia")
                end
            end

            local function makeLangTile(code, nameText, index, drawFlag)
                local btn = create("TextButton", {
                    Position = UDim2.new(index / 2, index * 3, 0, 2),
                    Size = UDim2.new(1 / 2, -6, 1, -4),
                    BackgroundColor3 = C.bg, BackgroundTransparency = 0.35,
                    BorderSizePixel = 0, AutoButtonColor = false, Text = "",
                }, langRow)
                round(btn, 12)
                local stroke = outline(btn, 1, 0.6)
                local flag = create("Frame", {
                    Position = UDim2.fromOffset(6, 8), Size = UDim2.new(1, -12, 0, 60),
                    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
                    ClipsDescendants = true,
                }, btn)
                round(flag, 8)
                drawFlag(flag)
                local nameLbl = label(btn, {
                    Position = UDim2.fromOffset(4, 74), Size = UDim2.new(1, -8, 0, 22),
                    Text = nameText, TextColor3 = C.muted, TextSize = 12,
                    Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center,
                })
                local dot = create("Frame", {
                    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 14),
                    Size = UDim2.fromOffset(10, 10), BackgroundColor3 = accent,
                    BorderSizePixel = 0, Visible = false, ZIndex = 5,
                }, btn)
                round(dot, 10)
                outline(dot, 1.5, 0, Color3.new(1, 1, 1))
                tiles[code] = {stroke = stroke, name = nameLbl, dot = dot}
                btn.MouseButton1Click:Connect(function()
                    if langCode ~= code then setLang(code, false) end
                end)
            end
            makeLangTile("id", "Indonesia", 0, drawIndonesia)
            makeLangTile("en", "English", 1, drawEnglish)
            refreshTiles()
            onAccent(refreshTiles)
            task.delay(1, function() task.spawn(applyAll) end)
        end

        -- ===== Game didukung (thumbnail map asli) =====
        local about = makeCard("Home", "Game Didukung", 1)
        local thumb = create("Frame", {
            Size = UDim2.new(1, 0, 0, 140),
            BackgroundColor3 = C.bg,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, about)
        round(thumb, 10)
        outline(thumb, 1, 0.6)
        local mapImg = create("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            -- sementara: ikon game; diganti thumbnail map asli begitu selesai diunduh
            Image = "rbxthumb://type=GameIcon&id=" .. tostring(game.PlaceId) .. "&w=256&h=256",
            ScaleType = Enum.ScaleType.Crop,
        }, thumb)
        round(mapImg, 10)
        addShade(thumb, 0.55, 0.02)
        local mapTitle = label(thumb, {
            Position = UDim2.new(0, 14, 1, -50), Size = UDim2.new(1, -28, 0, 24),
            Text = HOME_GAME, TextColor3 = C.text, TextSize = 17, Font = Enum.Font.GothamBold,
        })
        local mapSub = label(thumb, {
            Position = UDim2.new(0, 14, 1, -26), Size = UDim2.new(1, -28, 0, 16),
            Text = "Memuat...", TextColor3 = C.sub, TextSize = 11,
        })
        local badge = create("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -10, 0, 10),
            Size = UDim2.fromOffset(104, 22),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.35,
            BorderSizePixel = 0,
        }, thumb)
        round(badge, 11)
        local badgeText = label(badge, {
            Size = UDim2.fromScale(1, 1), Text = "● Memuat", TextColor3 = C.muted, TextSize = 11,
            Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Center,
        })
        makeInfoRow(about, "Game didukung", HOME_GAME)
        local rowGame = makeInfoRow(about, "Game saat ini", gameName)
        makeInfoRow(about, "Pembuat", HOME_CREATOR)
        makeInfoRow(about, "Versi", HUB_VERSION)

        task.spawn(function()
            local ok, info = pcall(function()
                return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
            end)
            if ok and info and info.Name then gameName = tostring(info.Name) end
            rowGame.SetValue(gameName)
            local low = string.lower(gameName)
            local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
            -- nama game bisa diterjemahkan Roblox, jadi cek juga isi game-nya
            local supported = string.find(low, string.lower(HOME_GAME), 1, true) ~= nil
                or string.find(low, "distrik kekerasan", 1, true) ~= nil
                or (remotes ~= nil and remotes:FindFirstChild("KillerPerks") ~= nil)
            badgeText.Text = supported and "● Didukung" or "● Tidak dikenal"
            badgeText.TextColor3 = supported and GOOD or WARN
            mapTitle.Text = supported and HOME_GAME or gameName
            mapSub.Text = supported and "Game saat ini" or "Game ini belum didukung"
        end)

        -- Thumbnail map asli: ambil dari API thumbnail Roblox, simpan ke file lokal, lalu dipakai lewat getcustomasset.
        -- Kalau executor tidak mendukung / gagal, tetap pakai ikon game di atas.
        task.spawn(function()
            pcall(function()
                if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then return end
                local uid = game.GameId
                if not uid or uid == 0 then return end
                if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CONFIG_FOLDER) then
                    makefolder(CONFIG_FOLDER)
                end
                local path = CONFIG_FOLDER .. "/home_map_" .. tostring(uid) .. ".png"
                if not (type(isfile) == "function" and isfile(path)) then
                    local body = game:HttpGet("https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds="
                        .. tostring(uid) .. "&countPerUniverse=1&defaults=true&size=768x432&format=Png&isCircular=false")
                    local data = game:GetService("HttpService"):JSONDecode(body)
                    local th = data and data.data and data.data[1] and data.data[1].thumbnails and data.data[1].thumbnails[1]
                    if not (th and th.imageUrl and th.state == "Completed") then return end
                    writefile(path, game:HttpGet(th.imageUrl))
                end
                local asset = getcustomasset(path)
                if asset and mapImg.Parent then mapImg.Image = asset end
            end)
        end)

        -- ===== Sesi (kartu statistik) =====
        local sesi = makeCard("Home", "Sesi", 2)
        local grid = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, sesi)
        create("UIGridLayout", {
            CellSize = UDim2.new(0.5, -4, 0, 56),
            CellPadding = UDim2.fromOffset(8, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, grid)
        local function statTile(title, order)
            local t = create("Frame", {
                BackgroundColor3 = C.bg, BackgroundTransparency = 0.35,
                BorderSizePixel = 0, LayoutOrder = order,
            }, grid)
            round(t, 10)
            outline(t, 1, 0.6)
            local v = label(t, {
                Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 26),
                Text = "--", TextColor3 = C.text, TextSize = 20, Font = Enum.Font.GothamBold,
            })
            label(t, {
                Position = UDim2.fromOffset(10, 33), Size = UDim2.new(1, -20, 0, 16),
                Text = title, TextColor3 = C.muted, TextSize = 11,
            })
            return v
        end
        local tFps, tPing = statTile("FPS", 1), statTile("Ping", 2)
        local tPlayers, tTime = statTile("Pemain", 3), statTile("Waktu main", 4)
        local rowRole = makeInfoRow(sesi, "Role", "-")
        task.spawn(function()
            while gui.Parent do
                tFps.Text = tostring(currentFps)
                tFps.TextColor3 = currentFps >= 50 and GOOD or (currentFps >= 30 and WARN or BAD)
                tPing.Text = currentPing .. " ms"
                tPing.TextColor3 = currentPing <= 80 and GOOD or (currentPing <= 150 and WARN or BAD)
                tPlayers.Text = #Players:GetPlayers() .. " / " .. Players.MaxPlayers
                rowRole.SetValue(player.Team and player.Team.Name or "-")
                local sec = math.floor(os.clock() - startTime)
                if sec >= 3600 then
                    tTime.Text = string.format("%d:%02d:%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60)
                else
                    tTime.Text = string.format("%02d:%02d", math.floor(sec / 60), sec % 60)
                end
                task.wait(1)
            end
        end)

        -- ===== Pemain di Map =====
        do
            local card = makeCard("Home", "Pemain di Map", 2)
            local rows = {}
            local function itemImage(name)
                local items = game:GetService("ReplicatedStorage"):FindFirstChild("Items")
                local item = items and (items:FindFirstChild(name) or items:FindFirstChild(name, true))
                if not item then return "" end
                local raw
                pcall(function()
                    if item:IsA("Decal") or item:IsA("Texture") then
                        raw = item.Texture
                    else
                        local t = item:FindFirstChildWhichIsA("Decal", true) or item:FindFirstChildWhichIsA("Texture", true)
                        raw = t and t.Texture
                    end
                end)
                local id = raw and tostring(raw):match("(%d+)")
                return id and ("rbxthumb://type=Asset&id=" .. id .. "&w=150&h=150") or (raw or "")
            end
            local function newRow()
                local f = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 82), BackgroundColor3 = C.bg,
                    BackgroundTransparency = 0.35, BorderSizePixel = 0,
                }, card)
                round(f, 10)
                local stroke = outline(f, 1.5, 0.45)
                local img = create("ImageLabel", {
                    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 38, 0.5, 0),
                    Size = UDim2.fromOffset(52, 52), ScaleType = Enum.ScaleType.Fit,
                    BackgroundColor3 = C.bg, BackgroundTransparency = 0.4, BorderSizePixel = 0,
                }, f)
                round(img, 10)
                local function line(y, size, color, font)
                    return label(f, {
                        Position = UDim2.fromOffset(76, y), Size = UDim2.new(1, -82, 0, 16),
                        Text = "", TextSize = size, TextColor3 = color, Font = font,
                    })
                end
                local icon = create("ImageLabel", {
                    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8),
                    Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1,
                }, f)
                return {
                    frame = f, img = img, icon = icon, stroke = stroke,
                    name = label(f, {
                        Position = UDim2.fromOffset(76, 6), Size = UDim2.new(1, -124, 0, 16),
                        Text = "", TextSize = 13, TextColor3 = C.text, Font = Enum.Font.GothamBold,
                    }),
                    info = line(24, 11, C.sub),
                    item = line(42, 11, C.muted),
                    perk = line(60, 11, C.muted),
                    stats = line(78, 11, C.text),
                }
            end
            local function update(plr, r)
                local hidden = UI.homeHidden
                local team = plr.Team and plr.Team.Name or "-"
                r.img.Image = hidden and "" or ("rbxthumb://type=AvatarHeadShot&id=" .. plr.UserId .. "&w=150&h=150")
                r.name.Text = hidden and "Pemain" or (plr.DisplayName .. "  @" .. plr.Name)
                r.info.Text = "Lv " .. tostring(plr:GetAttribute("Level") or "?") .. "  •  " .. team

                local use = plr:GetAttribute("EquippedItem")
                local t = string.lower(team)
                local color = C.muted
                if string.find(t, "killer", 1, true) then
                    color = Color3.fromRGB(240, 100, 100)
                elseif string.find(t, "surviv", 1, true) then
                    color = Color3.fromRGB(100, 200, 255)
                end
                r.stroke.Color = color
                r.info.TextColor3 = color
                local low0 = string.lower(tostring(use or ""))
                local empty = low0 == "" or low0 == "none" or low0 == "nil"
                r.item.TextColor3 = (empty and not string.find(t, "killer", 1, true)) and Color3.fromRGB(240, 200, 90) or C.text
                r.icon.Image = ""
                if string.find(string.lower(team), "killer", 1, true) then
                    local sel = plr:FindFirstChild("SelectedKiller")
                    use = plr:GetAttribute("SelectedKiller") or (sel and sel:IsA("ValueBase") and sel.Value)
                    r.item.Text = "Killer: " .. tostring(use or "?")
                else
                    local low = string.lower(tostring(use or ""))
                    local has = low ~= "" and low ~= "none" and low ~= "nil"
                    r.item.Text = has and ("Item: " .. tostring(use)) or "Tidak pakai item"
                    if has then r.icon.Image = itemImage(tostring(use)) end
                end

                local isKiller = string.find(t, "killer", 1, true) ~= nil
                r.perk.Visible = isKiller
                r.frame.Size = UDim2.new(1, 0, 0, isKiller and 100 or 82)
                -- KillerChance / Screws / Gears di baris paling bawah
                local ls = plr:FindFirstChild("leaderstats")
                local function stat(key)
                    local v = plr:GetAttribute(key)
                    local original = plr == player and TianHubState.FakeProfileOn and TianHubState.ProfileOriginal
                    if original and (key == "Screws" or key == "Gears") then v = original[key] end
                    if v == nil and ls then
                        local item = ls:FindFirstChild(key)
                        if item and item:IsA("ValueBase") then v = item.Value end
                    end
                    if type(v) == "number" then v = math.floor(v * 10 + 0.5) / 10 end
                    return v == nil and "-" or tostring(v)
                end
                r.stats.Position = UDim2.fromOffset(76, isKiller and 78 or 60)
                r.stats.Text = "KC " .. stat("KillerChance") .. "  •  Screws " .. stat("Screws") .. "  •  Gears " .. stat("Gears")
                r.img.Size = isKiller and UDim2.fromOffset(60, 60) or UDim2.fromOffset(52, 52)
                if isKiller then
                    local names = {}
                    local reader = TianHubState and TianHubState.ReadKillerPerks
                    if reader then
                        local ok, perks = pcall(reader, plr)
                        if ok and type(perks) == "table" then
                            for _, p in ipairs(perks) do
                                names[#names + 1] = p.Name .. (p.Level and (" " .. p.Level) or "")
                            end
                        end
                    end
                    r.perk.Text = "Perk: " .. (#names > 0 and table.concat(names, ", ") or "tidak terbaca")
                end
            end
            local prev = UI.setStreamer
            UI.setStreamer = function(on)
                if prev then prev(on) end
                UI.homeHidden = on
            end
            task.spawn(function()
                while gui.Parent do
                    local alive = {}
                    for _, plr in ipairs(Players:GetPlayers()) do
                        alive[plr] = true
                        rows[plr] = rows[plr] or newRow()
                        pcall(update, plr, rows[plr])
                    end
                    for plr, r in pairs(rows) do
                        if not alive[plr] then
                            r.frame:Destroy()
                            rows[plr] = nil
                        end
                    end
                    task.wait(3)
                end
            end)
        end

        -- ===== Links =====
        local links = makeCard("Home", "Links", 2)
        local setclip = setclipboard or toclipboard or (syn and syn.write_clipboard)
        local function copyLink(name, value)
            if not hasText(value) then toast(name .. " belum diatur"); return end
            if type(setclip) == "function" and pcall(setclip, value) then
                toast(name .. " disalin")
            else
                toast("Executor tidak mendukung salin: " .. value)
            end
        end
        do
            -- Kartu link: ikon aplikasi asli + judul + link + tombol salin.
            local function makeLinkCard(title, subtitle, brand, appId, glyph, customIcon, onClick)
                local row = create("TextButton", {
                    Size = UDim2.new(1, 0, 0, 68),
                    BackgroundColor3 = C.bg,
                    BackgroundTransparency = 0.35,
                    Text = "",
                    AutoButtonColor = false,
                }, links)
                round(row, 12)
                local rowStroke = outline(row, 1.5, 0.45, C.muted)

                -- thumbnail: ikon penuh; warna brand + huruf dipakai selama belum termuat
                local badge = create("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 10, 0.5, 0),
                    Size = UDim2.fromOffset(48, 48),
                    BackgroundColor3 = brand,
                    BorderSizePixel = 0,
                    ZIndex = 3,
                }, row)
                round(badge, 12)
                local badgeLetter = create("TextLabel", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = glyph,
                    TextColor3 = Color3.fromRGB(255, 255, 255),
                    TextSize = 22,
                    Font = Enum.Font.GothamBlack,
                    ZIndex = 4,
                }, badge)
                local badgeImg = create("ImageLabel", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    ScaleType = Enum.ScaleType.Fit,
                    Visible = false,
                    ZIndex = 5,
                }, badge)
                round(badgeImg, 12)

                local function showIcon(image)
                    badgeImg.Image = image
                    badgeImg.Visible = true
                    badgeLetter.Visible = false
                    badge.BackgroundTransparency = 1
                end

                if hasText(customIcon) then
                    showIcon(customIcon)
                else
                    task.spawn(function()
                        -- ikon resmi dari App Store: unduh sekali, simpan lokal
                        local ok, asset = pcall(function()
                            local path = "TianHub_appicon_" .. appId .. ".jpg"
                            if not (isfile and isfile(path)) then
                                local body = game:HttpGet("https://itunes.apple.com/lookup?id=" .. appId)
                                local info = game:GetService("HttpService"):JSONDecode(body)
                                writefile(path, game:HttpGet(info.results[1].artworkUrl512))
                            end
                            return getcustomasset(path)
                        end)
                        if ok and asset and badgeImg.Parent then showIcon(asset) end
                    end)
                end

                create("TextLabel", {
                    Position = UDim2.fromOffset(70, 16),
                    Size = UDim2.new(1, -140, 0, 18),
                    BackgroundTransparency = 1,
                    Text = title,
                    TextColor3 = C.text,
                    TextSize = 13,
                    Font = Enum.Font.GothamBold,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 3,
                }, row)
                create("TextLabel", {
                    Position = UDim2.fromOffset(70, 36),
                    Size = UDim2.new(1, -140, 0, 16),
                    BackgroundTransparency = 1,
                    Text = subtitle,
                    TextColor3 = C.sub,
                    TextSize = 11,
                    Font = Enum.Font.Gotham,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 3,
                }, row)

                -- pill "Salin"
                local pill = create("TextLabel", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -10, 0.5, 0),
                    Size = UDim2.fromOffset(54, 26),
                    BackgroundColor3 = C.muted,
                    BackgroundTransparency = 0.78,
                    Text = "Salin",
                    TextColor3 = Color3.fromRGB(255, 255, 255),
                    TextSize = 12,
                    Font = Enum.Font.GothamBold,
                    ZIndex = 3,
                }, row)
                round(pill, 13)
                outline(pill, 1, 0.35, C.muted)

                row.MouseEnter:Connect(function()
                    tween(row, 0.12, {BackgroundTransparency = 0.05})
                    tween(rowStroke, 0.12, {Color = C.text, Transparency = 0.1})
                    tween(pill, 0.12, {BackgroundTransparency = 0.45})
                end)
                row.MouseLeave:Connect(function()
                    tween(row, 0.12, {BackgroundTransparency = 0.35})
                    tween(rowStroke, 0.12, {Color = C.muted, Transparency = 0.45})
                    tween(pill, 0.12, {BackgroundTransparency = 0.78})
                end)
                row.Activated:Connect(function()
                    tween(pill, 0.08, {BackgroundTransparency = 0.2})
                    task.delay(0.15, function()
                        if pill.Parent then tween(pill, 0.2, {BackgroundTransparency = 0.78}) end
                    end)
                    if onClick then onClick() end
                end)
                return row
            end

            -- tampilkan link pendek; yang disalin tetap link lengkap
            local function shortLink(url)
                if not hasText(url) then return "Belum diatur" end
                return (url:gsub("^https?://", ""):gsub("%?.*$", ""))
            end

            makeLinkCard(
                "Discord", shortLink(HOME_DISCORD),
                Color3.fromRGB(88, 101, 242), "985746746", "D", HOME_DISCORD_ICON,
                function() copyLink("Discord", HOME_DISCORD) end
            )
            makeLinkCard(
                "Saluran WhatsApp", shortLink(HOME_WHATSAPP),
                Color3.fromRGB(37, 211, 102), "310633997", "W", HOME_WHATSAPP_ICON,
                function() copyLink("WhatsApp", HOME_WHATSAPP) end
            )
        end
        if hasText(HOME_LINK) then
            makeButton(links, "Salin Link", function() copyLink("Link", HOME_LINK) end)
        end

    end, function(e) logQuiet("[TianHub] home tab error: " .. tostring(e)) end)

    -- ===== MUSIC (TIAN) TAB =====
    xpcall(function() -- fungsi sendiri: menghindari batas 200 local di fungsi utama
        local host = pages["music(tian)"]
        if not host then return end
        for _, col in ipairs(host.columns) do col.Visible = false end

        local Players = game:GetService("Players")
        local RunService = game:GetService("RunService")
        local UIS = game:GetService("UserInputService")
        local HttpService = game:GetService("HttpService")
        local SoundService = game:GetService("SoundService")
        local AssetService = game:GetService("AssetService")
        local TweenService = game:GetService("TweenService")
        local genv = (typeof(getgenv) == "function" and getgenv()) or _G

        if genv.TianMusicStop then pcall(genv.TianMusicStop) end

        local DIR = "TianHub/music"
        local LIB = DIR .. "/tianmusic.json"
        local canFile = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
        local customAsset = getcustomasset or getsynasset
        if canFile and makefolder and isfolder then
            for _, p in ipairs({ "TianHub", DIR }) do
                if not isfolder(p) then pcall(makefolder, p) end
            end
        end

        local favs, mine, arts, volume = {}, {}, {}, 0.7
        if canFile and isfile(LIB) then
            pcall(function()
                local d = HttpService:JSONDecode(readfile(LIB))
                favs, mine, arts, volume = d.favs or {}, d.mine or {}, d.arts or {}, d.volume or 0.7
            end)
        end
        local function save()
            if not canFile then return end
            pcall(function()
                writefile(LIB, HttpService:JSONEncode({ favs = favs, mine = mine, arts = arts, volume = volume }))
            end)
        end

        local function hash(s)
            local h = 5381
            for i = 1, #s do h = (h * 33 + s:byte(i)) % 2147483647 end
            return tostring(h)
        end
        local function keyOf(t) return t.id and ("id" .. t.id) or ("url" .. hash(t.url or t.title)) end

        -- ---------- UI dasar ----------
        local C = {
            bg = Color3.fromRGB(9, 9, 11), panel = Color3.fromRGB(18, 18, 22), line = Color3.fromRGB(46, 48, 54),
            text = Color3.fromRGB(245, 243, 255), muted = Color3.fromRGB(140, 143, 152), white = Color3.fromRGB(255, 255, 255),
            accent = Color3.fromRGB(255, 255, 255), accent2 = Color3.fromRGB(165, 165, 172),
        }
        local function new(class, props, parent)
            local o = Instance.new(class)
            for k, v in pairs(props) do o[k] = v end
            o.Parent = parent
            return o
        end
        local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
        local function stroke(o) return new("UIStroke", { Color = C.line, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
        local function box(parent, x, y, w, h, color, r)
            local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
                BackgroundColor3 = color or C.panel, BorderSizePixel = 0 }, parent)
            round(f, r)
            return f
        end
        local function label(parent, x, y, w, h, text, size, color, bold)
            return new("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
                Text = text, TextSize = size, TextColor3 = color or C.text, Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
                TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
        end
        local function button(parent, x, y, w, h, text, size, fn, r)
            local b = new("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Text = text,
                TextSize = size, Font = Enum.Font.GothamBold, TextColor3 = C.text, BackgroundColor3 = C.panel,
                BorderSizePixel = 0, AutoButtonColor = true }, parent)
            round(b, r)
            b.Activated:Connect(fn)
            return b
        end
        local function gradient(o, rot)
            return new("UIGradient", { Rotation = rot or 0, Color = ColorSequence.new(C.accent, C.accent2) }, o)
        end
        local function selected(b, on)
            local g = b:FindFirstChildOfClass("UIGradient") or gradient(b)
            g.Enabled = on
            b.BackgroundColor3 = on and C.white or C.panel
            b.TextColor3 = on and C.bg or C.text
        end
        local function fmt(s) s = math.max(0, math.floor(s or 0)) return string.format("%d:%02d", s // 60, s % 60) end
        local function isPress(i)
            return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
        end

        local conns, alive, dirty = {}, true, false
        local sound = new("Sound", { Name = "TianMusic", Volume = volume * 4 }, SoundService)

        -- ukuran UI musik: ~95% dari area tab (area tab 708x495 -> 672x470), tanpa background / close / minimize
        local W, H = 672, 470
        local win = new("Frame", { Name = "TianMusicRoot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true }, host.scroll)

        local function destroy()
            alive = false
            if dirty then save() end
            for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
            pcall(function() sound:Stop() end)
            pcall(function() sound:Destroy() end)
            pcall(function() win:Destroy() end)
        end
        genv.TianMusicStop = destroy
        win.Destroying:Connect(function()
            if alive then
                alive = false
                if dirty then save() end
                for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
                pcall(function() sound:Destroy() end)
            end
        end)

        local TIAN_ART = "rbxassetid://87780910057088"

        local function image(parent, x, y, w, h, asset, tr, r)
            local img = new("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Image = asset,
                ImageTransparency = tr or 0, BackgroundTransparency = 1, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop }, parent)
            round(img, r or 12)
            return img
        end

        -- panel kaca gelap tipis di belakang tiap kolom: background Tian tetap kelihatan tapi tulisan jelas
        for _, pn in ipairs({ { 2, 124 }, { 130, 316 }, { 450, 220 } }) do
            local f = box(win, pn[1], 2, pn[2], H - 4, C.bg, 12)
            f.BackgroundTransparency = 0.3
            stroke(f).Transparency = 0.4
        end
        local banner = new("Frame", { Position = UDim2.fromOffset(138, 8), Size = UDim2.fromOffset(300, 88),
            BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true }, win)
        round(banner, 12)
        image(banner, 0, 0, 300, 88, TIAN_ART, 0.1)
        -- bayangan bawah banner dibuat gradasi biar teks jelas dan tampilan halus
        local shadeB = box(banner, 0, 30, 300, 58, C.bg, 0)
        new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.05) }) }, shadeB)
        gradient(label(banner, 10, 46, 220, 24, "TIAN MUSIC", 22, C.white, true))
        local status = label(banner, 10, 70, 282, 14, "", 10, C.muted)
        label(win, 460, 8, 150, 22, "Daftar lagu", 14, C.white, true)

        local function slider(parent, x, y, w, onSet)
            local hit = new("TextButton", { Position = UDim2.fromOffset(x, y - 10), Size = UDim2.fromOffset(w, 24),
                BackgroundTransparency = 1, Text = "" }, parent)
            local bar = box(hit, 0, 10, w, 4, C.line, 2)
            local fill = box(bar, 0, 0, 0, 4, C.white, 2)
            gradient(fill)
            local knob = box(bar, 0, -4, 12, 12, C.white, 6)
            knob.AnchorPoint = Vector2.new(0.5, 0)
            local drag
            local function apply(i)
                onSet(math.clamp((i.Position.X - hit.AbsolutePosition.X) / math.max(1, hit.AbsoluteSize.X), 0, 1))
            end
            hit.InputBegan:Connect(function(i)
                if isPress(i) then drag = i apply(i) end
            end)
            conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
                if drag and (i == drag or i.UserInputType == Enum.UserInputType.MouseMovement) then apply(i) end
            end)
            conns[#conns + 1] = UIS.InputEnded:Connect(function(i) if i == drag then drag = nil end end)
            return function(a)
                fill.Size = UDim2.fromScale(a, 1)
                knob.Position = UDim2.new(a, 0, 0, -4)
            end
        end

        -- ---------- cover (Deezer): hanya dimuat untuk baris yang terlihat ----------
        local artQueue, queued, covers = {}, {}, {}
        local preQueue = {}
        local rows, rowByKey, visible = {}, {}, {}
        local inflight, tries, termMemo, assetMemo = {}, {}, {}, {}
        local visibleCheck

        local function setImage(img, asset)
            if not img.Parent then return end
            img.Image = asset
            img.ImageTransparency = 0
            local ph = img:FindFirstChild("ph")
            if not ph then return end
            task.spawn(function()
                while alive and img.Parent and not img.IsLoaded do task.wait() end
                ph.Visible = false
            end)
        end

        local function artOf(t)
            local path = arts[keyOf(t)]
            if not (path and path ~= "" and customAsset) then return "" end
            if assetMemo[path] then return assetMemo[path] end
            local good, a = pcall(function() return isfile(path) and customAsset(path) or "" end)
            if good and a ~= "" then assetMemo[path] = a return a end
            return ""
        end
        local function paint(k, asset)
            for img, key in pairs(covers) do
                if not img.Parent then
                    covers[img] = nil
                elseif key == k then
                    setImage(img, asset ~= "" and asset or TIAN_ART)
                end
            end
        end
        local function norm(s) return (tostring(s or ""):lower():gsub("%b()", ""):gsub("%b[]", ""):gsub("[^%w]", "")) end
        local nextReq = 0
        local function throttle()
            local at = math.max(os.clock(), nextReq)
            nextReq = at + 0.11
            if at > os.clock() then task.wait(at - os.clock()) end
        end
        local function clean(s)
            local c = tostring(s or ""):lower():gsub("%b()", " "):gsub("%b[]", " ")
            for _, w in ipairs({ "slowed", "reverb", "sped up", "nightcore", "remix", "lyrics", "tiktok" }) do
                c = c:gsub("%f[%a]" .. w .. "%f[%A]", " ")
            end
            c = c:gsub("%s+", " "):match("^%s*(.-)%s*$")
            return c ~= "" and c or tostring(s or "")
        end
        local function fetchArt(t)
            local k = keyOf(t)
            if arts[k] or inflight[k] or not (canFile and customAsset) then return end
            inflight[k] = true
            local good = pcall(function()
                local term = clean(t.title) .. " " .. (t.artist or "")
                if termMemo[term] then arts[k] = termMemo[term] return end
                throttle()
                local r = HttpService:JSONDecode(game:HttpGet(
                    "https://api.deezer.com/search?limit=5&q=" .. HttpService:UrlEncode(term)))
                if r.error then
                    nextReq = os.clock() + 2
                    error("batas request")
                end
                local found = ""
                local want = norm(t.artist)
                for _, hit in ipairs(r.data or {}) do
                    local got = norm(hit.artist and hit.artist.name)
                    local art = hit.album and hit.album.cover_small
                    if art then art = art:gsub("/%d+x%d+", "/120x120") end
                    if art and art ~= "" and (want == "" or (got ~= "" and (got:find(want, 1, true) or want:find(got, 1, true)))) then
                        local path = DIR .. "/art_" .. hash(art) .. ".jpg"
                        if not isfile(path) then writefile(path, game:HttpGet(art)) end
                        found = path
                        if not t.artist or t.artist == "" then t.artist = hit.artist.name end
                        break
                    end
                end
                arts[k] = found
                termMemo[term] = found
            end)
            inflight[k] = nil
            if good then
                dirty = true
                paint(k, artOf(t))
            else
                tries[k] = (tries[k] or 0) + 1
                if tries[k] <= 3 then
                    task.delay(2 * tries[k], function()
                        local row = rowByKey[k]
                        if alive and row and visible[k] then
                            row.done = false
                            visibleCheck()
                        end
                    end)
                end
            end
        end
        local function cover(parent, x, y, size)
            local img = new("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size),
                BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = C.line, Image = "" }, parent)
            round(img, 8)
            new("TextLabel", { Name = "ph", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "♪",
                TextSize = math.max(12, size * 0.4), Font = Enum.Font.GothamBold, TextColor3 = C.muted }, img)
            return img
        end
        for n = 1, 8 do
            task.spawn(function()
                while alive do
                    local t = table.remove(artQueue)
                    if t then
                        local k = keyOf(t)
                        if visible[k] then
                            fetchArt(t)
                            queued[k] = nil
                        else
                            queued[k] = nil
                            local r = rowByKey[k]
                            if r then r.done = false end
                        end
                    elseif n <= 2 and #preQueue > 0 then
                        fetchArt(table.remove(preQueue, 1))
                    else
                        task.wait(0.05)
                    end
                end
            end)
        end
        task.spawn(function()
            while alive do
                task.wait(3)
                if dirty then dirty = false save() end
            end
        end)

        -- ---------- daftar ----------
        local TABS = {
            { "Populer", { "top hits", "blinding lights", "as it was", "shape of you", "perfect", "someone you loved", "stay",
                "flowers", "levitating", "dance monkey", "cupid", "espresso", "die with a smile", "apt", "pop", "billboard",
                "tiktok", "viral", "trending", "dance pop" } },
            { "Sad", { "sad", "sad song", "sad songs", "sedih", "galau", "broken heart", "heartbreak", "lonely", "cry", "sad piano",
                "sad lofi", "sad boy", "tears", "depressed", "lagu galau", "miss you", "goodbye", "sad slowed", "slowed reverb",
                "sad indonesia", "sad edit", "sad guitar", "sad violin", "emotional", "breakup", "alone", "pain", "regret", "lost love" } },
            { "Alan Walker", { { kw = "alone", must = "alone" }, { kw = "faded", must = "faded" }, "the spectre", "darkside",
                "on my way", "lily", "sing me to sleep", { artist = "Alan Walker" }, "alan walker", "different world", "diamond heart",
                "all falls down", "ignite", "play", "tired", "force", "spectre remix", "end of time", "heading home", "live fast",
                "alone pt ii", "lost control", "sweet dreams", "paradise", "man on the moon", "fake a smile", "hello world",
                "dreamer", "unity", "alan walker remix", "alan walker slowed", "alan walker nightcore" },
                only = "alanwalker" },
            { "DJ 2021", { { kw = "american dream slowed", must = "americandream" }, { kw = "american dream", must = "americandream" },
                "dj 2021", "dj remix 2021", "dj tiktok 2021", "dj viral 2021", "dj full bass 2021", "dj slow 2021",
                "dj tiktok", "dj viral", "dj slow bass", "breakbeat", "jungle dutch" } },
            { "Lawee Remix", { "lawee remix", "dj lawee", "dj lawee remix", { artist = "lawee" }, { artist = "DJ Lawee" }, "lawee",
                "ydffyyghi", { artist = "ydffyyghi" } } },
            { "Doujeans", { "doujeans", { artist = "doujeans" }, "dj doujeans", "doujeans remix" } },
            { "Funkot", { "funkot", "dj funkot", "funkot remix", "funkot indonesia", "funkot viral", "dj funkot 2021",
                "funky kota", "funkot mix", "funkot full bass", "funkot tiktok", "single funkot", "dugem", "breakfunk" } },
            { "DJ", { { kw = "american dream slowed", must = "americandream" }, { kw = "american dream", must = "americandream" },
                "dj remix", "dj tiktok", "dj viral", "dj slow bass", "dj breakbeat", "dj angklung", "dj jungle dutch",
                "dj full bass", "dj santuy", "dj mashup", "dj indo", "dj thailand", "dj remix terbaru", "dj party", "dj club" } },
            { "Dola Dola", { "dola dola", "dola re dola", "dj dola dola", "dola", "dj india", "bollywood remix", "dj bollywood",
                "dj viral india", "india remix", "dj arabic", "dj mashup viral", "dj tiktok viral", "hindi song", "dj hindi", "arabic remix" } },
            { "Old", { "80s", "90s", "2000s", "80s pop", "90s pop", "love songs", "oldies", "classic hits", "retro", "disco",
                "city pop", "soft rock", "slow rock", "70s", "60s", "lagu lama", "lagu nostalgia", "evergreen", "ballad", "synthwave" } },
            { "Phonk", { "phonk", "drift", "funk", "bass", "brazilian phonk", "aggressive phonk", "memphis", "drift phonk", "phonk remix",
                "cowbell", "gym phonk", "funk brasil", "mega funk" } },
            { "Lofi", { "lofi", "study", "jazz hop", "beats", "lofi hip hop", "lofi chill", "lofi sleep", "lofi rain", "chillhop", "lofi anime", "lofi night" } },
            { "EDM", { "electronic", "house", "trap", "future bass", "dubstep", "edm", "progressive house", "big room", "melodic dubstep",
                "techno", "trance", "festival", "drum and bass", "electro house" } },
            { "Santai", { "chill", "acoustic", "piano", "relax", "calm", "instrumental", "soft", "peaceful", "guitar", "cafe", "sleep music", "ambient" } },
            { "Nightcore", { "nightcore", "anime", "speed", "happy hardcore", "nightcore remix", "sped up", "anime opening", "anime ending", "japanese", "j-pop" } },
            { "Sholawat", {
                { kw = "love and life", must = "loveandlife" },
                { kw = "kun anta", must = "kunanta" },
                { kw = "wedding nasheed", must = "weddingnasheed" },
                { kw = "kalam einih", must = "kalameinih" },
                { kw = "kalam eineh", must = "kalameineh" },
                { kw = "tawwel al shawq", must = "tawwelalshawq" },
                { kw = "tawwal al shawq", must = "tawwalalshawq" },
                { kw = "hobbo ganna", must = "hobboganna" },
                { kw = "hobbo janna", must = "hobbojanna" },
                "sholawat", "shalawat", "salawat", "nasheed", "sholawat nabi", "ya habibal qalbi", "deen assalam",
                "maher zain", "sabyan", "tala al badru", "qasidah", "islamic", "arabic song", "arabic music", "ramadan" } },
            { "Favorit" }, { "Lagu saya" },
        }
        local MAX = math.huge
        local STEP = 100
        local tabBtns, shown, queue, index, tab = {}, {}, {}, 0, "Populer"
        local shuffle, loop = false, false
        local current
        local render, showTab, play, fetchInto
        local active
        local moreBtn, rowTok, building = nil, 0, false

        local LIST_H = H - 76
        local search = new("TextBox", { Position = UDim2.fromOffset(456, 34), Size = UDim2.fromOffset(206, 28),
            BackgroundColor3 = C.panel, BorderSizePixel = 0, PlaceholderText = "Cari lagu, lalu Enter",
            PlaceholderColor3 = C.muted, Text = "", TextColor3 = C.text, TextSize = 12, Font = Enum.Font.Gotham,
            ClearTextOnFocus = false }, win)
        round(search)
        stroke(search)

        local list = new("ScrollingFrame", { Position = UDim2.fromOffset(456, 68), Size = UDim2.fromOffset(210, LIST_H),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.line,
            AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, win)
        new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)

        -- form lagu sendiri
        local form = new("Frame", { Position = UDim2.fromOffset(456, H - 106), Size = UDim2.fromOffset(206, 100),
            BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, win)
        local function field(y, hint)
            local b = new("TextBox", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(206, 30), BackgroundColor3 = C.panel,
                BorderSizePixel = 0, PlaceholderText = hint, PlaceholderColor3 = C.muted, Text = "", TextColor3 = C.text,
                TextSize = 11, Font = Enum.Font.Gotham, ClearTextOnFocus = false, ClipsDescendants = true }, form)
            round(b)
            stroke(b)
            return b
        end
        local inName, inSrc = field(0, "Judul - Penyanyi"), field(34, "Link .mp3 / ID audio")
        local add = button(form, 0, 68, 206, 30, "+ Tambah", 12, function()
            local name, src = inName.Text:match("^%s*(.-)%s*$"), inSrc.Text:match("^%s*(.-)%s*$")
            local title, artist = name:match("^(.-)%s+%-%s+(.+)$")
            local t = { title = title or (name ~= "" and name or ("Lagu " .. (#mine + 1))), artist = artist or "" }
            if src:match("^%d+$") then t.id = src
            elseif src:match("^https?://") then t.url = src
            else status.Text = "Isi link http atau angka ID audio" return end
            mine[#mine + 1] = t
            inName.Text, inSrc.Text = "", ""
            save() showTab("Lagu saya")
        end)
        selected(add, true)

        local function favIndex(t)
            for i, f in ipairs(favs) do
                if keyOf(f) == keyOf(t) then return i end
            end
        end

        local function highlight()
            local ck = current and keyOf(current)
            for _, r in pairs(rows) do
                local on = ck ~= nil and r.key == ck
                r.row.BackgroundColor3 = on and C.line or C.panel
                r.mark.Visible = on
            end
        end

        local function ensureCover(r)
            if r.done then return end
            r.done = true
            if not (canFile and customAsset) then
                setImage(r.img, TIAN_ART)
                return
            end
            local a = artOf(r.t)
            if a ~= "" then setImage(r.img, a) return end
            if arts[r.key] ~= nil then setImage(r.img, TIAN_ART) return end
            setImage(r.img, TIAN_ART)
            if not queued[r.key] then
                queued[r.key] = true
                artQueue[#artQueue + 1] = r.t
            end
        end

        local function makeRow(i, t)
            local key = keyOf(t)
            local row = new("TextButton", { Size = UDim2.fromOffset(200, 46), Text = "", BorderSizePixel = 0,
                BackgroundColor3 = C.panel, LayoutOrder = i }, list)
            round(row)
            local mark = box(row, 0, 10, 3, 26, C.white, 2)
            mark.Visible = false
            local img = cover(row, 6, 5, 36)
            covers[img] = key
            label(row, 48, 6, 118, 18, t.title, 12, C.text, true)
            label(row, 48, 25, 118, 15, ((t.artist and t.artist ~= "") and t.artist or "-") .. (t.dur and ("  " .. fmt(t.dur)) or ""), 10, C.muted)
            local heart
            heart = button(row, 168, 8, 28, 30, favIndex(t) and "♥" or "♡", 18, function()
                local f = favIndex(t)
                if f then table.remove(favs, f) else favs[#favs + 1] = t end
                save()
                if tab == "Favorit" then showTab("Favorit") else heart.Text = favIndex(t) and "♥" or "♡" end
            end)
            heart.BackgroundTransparency = 1
            row.Activated:Connect(function()
                queue, index = table.clone(shown), i
                play()
            end)
            gradient(mark, 90)
            local function hover(on)
                if current and keyOf(current) == key then return end
                TweenService:Create(row, TweenInfo.new(0.12), { BackgroundColor3 = on and C.line or C.panel }):Play()
            end
            row.MouseEnter:Connect(function() hover(true) end)
            row.MouseLeave:Connect(function() hover(false) end)
            local r = { row = row, img = img, mark = mark, key = key, t = t, done = false }
            rows[i] = r
            rowByKey[key] = r
            if current and keyOf(current) == key then
                row.BackgroundColor3 = C.line
                mark.Visible = true
            end
        end

        local function canLoadMore(st)
            return st and not st.stop and #st.out > 0 and #st.out < MAX and #st.srcs > 0
        end
        local function updateMore()
            if moreBtn then moreBtn:Destroy() moreBtn = nil end
            local st = active
            if canLoadMore(st) then
                moreBtn = new("TextButton", { Size = UDim2.fromOffset(200, 34), Text = "Muat lagi (" .. #st.out .. " lagu)",
                    BorderSizePixel = 0, BackgroundColor3 = C.white, TextColor3 = C.bg, TextSize = 12, Font = Enum.Font.GothamBold,
                    LayoutOrder = 100000 }, list)
                round(moreBtn)
                moreBtn.Activated:Connect(function() fetchInto(st) end)
            end
        end

        local function appendRows()
            if building then return end
            building = true
            local tok = rowTok
            while #rows < #shown do
                local n = 0
                while #rows < #shown and n < 30 do
                    makeRow(#rows + 1, shown[#rows + 1])
                    n += 1
                end
                visibleCheck()
                task.wait()
                if tok ~= rowTok or not alive then return end
            end
            building = false
            updateMore()
            visibleCheck()
        end

        render = function()
            rowTok += 1
            building = false
            for _, c in ipairs(list:GetChildren()) do
                if c:IsA("TextButton") then c:Destroy() end
            end
            for _, t in ipairs(artQueue) do queued[keyOf(t)] = nil end
            table.clear(artQueue)
            table.clear(preQueue)
            table.clear(rows)
            table.clear(rowByKey)
            visible = {}
            moreBtn = nil
            list.CanvasPosition = Vector2.zero
            task.spawn(appendRows)
        end

        local function autoMore()
            local st = active
            if canLoadMore(st) and not st.busy then fetchInto(st) end
        end
        visibleCheck = function()
            if not alive then return end
            local y = list.CanvasPosition.Y
            local winH = list.AbsoluteWindowSize.Y
            local first = math.max(1, math.floor(y / 50) + 1 - 2)
            local last = math.min(#rows, math.floor((y + winH) / 50) + 1 + 10)
            visible = {}
            for i = first, last do
                local r = rows[i]
                if r then visible[r.key] = true end
            end
            for i = last, first, -1 do
                local r = rows[i]
                if r then ensureCover(r) end
            end
            if #rows > 0 and y + winH >= list.AbsoluteCanvasSize.Y - 200 then autoMore() end
        end
        local scrollTok = 0
        conns[#conns + 1] = list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            scrollTok += 1
            local my = scrollTok
            task.delay(0.05, function()
                if my == scrollTok and alive then visibleCheck() end
            end)
        end)

        -- ---------- pustaka: dimuat 100-100 (otomatis saat scroll ke bawah) ----------
        local cache = {}

        local function openPages(q)
            if type(q) == "table" and q.kw then q = q.kw end
            local p = Instance.new("AudioSearchParams")
            if type(q) == "table" then p.Artist = q.artist else p.SearchKeyword = q end
            local good, pages2 = pcall(function() return AssetService:SearchAudioAsync(p) end)
            if not good then good, pages2 = pcall(function() return AssetService:SearchAudio(p) end) end
            return good, pages2
        end

        local function publish(st)
            if active ~= st or not alive then return end
            shown = table.clone(st.out)
            status.Text = "Memuat lagu... " .. #st.out
            table.clear(preQueue)
            for i = 1, math.min(#shown, 20) do
                if arts[keyOf(shown[i])] == nil then preQueue[#preQueue + 1] = shown[i] end
            end
            task.spawn(appendRows)
        end

        local function loadMore(st)
            local goal = math.min(#st.out + STEP, MAX)
            while alive and active == st and #st.out < goal and #st.srcs > 0 do
                if st.wi > #st.srcs then st.wi = 1 end
                local src = st.srcs[st.wi]
                local done = false
                if not src.pages then
                    local good, pg = openPages(src.q)
                    if good then src.pages = pg else st.err, done = tostring(pg), true end
                elseif not pcall(function() src.pages:AdvanceToNextPageAsync() end) then
                    done = true
                end
                if not done then
                    for _, a in ipairs(src.pages:GetCurrentPage()) do
                        local id = a.Id and tostring(a.Id)
                        local title = a.Title or "Tanpa judul"
                        local tk = norm(title) .. "|" .. norm(a.Artist)
                        local must = type(src.q) == "table" and src.q.must
                        local cocok = (not st.only or tk:find(st.only, 1, true) ~= nil)
                            and (not must or norm(title):find(must, 1, true) ~= nil)
                        if id and cocok and not st.seen[id] and not st.seenT[tk] and (a.Duration or 0) >= 60 and #st.out < MAX then
                            st.seen[id] = true
                            st.seenT[tk] = true
                            st.out[#st.out + 1] = { id = id, title = title, artist = a.Artist or "", dur = a.Duration }
                        end
                    end
                    done = src.pages.IsFinished
                    publish(st)
                end
                if done then table.remove(st.srcs, st.wi) else st.wi += 1 end
                task.wait(0.05)
            end
        end

        fetchInto = function(st)
            if st.busy then return end
            st.busy = true
            status.Text = "Memuat lagu..."
            task.spawn(function()
                local good, e = pcall(loadMore, st)
                st.busy = false
                if not good then st.stop = true end
                if active ~= st or not alive then return end
                publish(st)
                if #st.out == 0 and (st.err or not good) then
                    status.Text = "Pustaka Roblox tidak bisa dibuka di executor ini"
                    warn("[TianMusic] " .. tostring(st.err or e))
                    st.err = nil
                elseif #st.out == 0 then
                    status.Text = "Tidak ada di pustaka Roblox, coba menu Lagu saya"
                else
                    status.Text = #st.out .. " lagu"
                end
            end)
        end

        local function showSearch(key, words, only)
            local st = cache[key]
            if not st then
                local srcs = {}
                for _, q in ipairs(words) do srcs[#srcs + 1] = { q = q } end
                st = { srcs = srcs, only = only, wi = 1, out = {}, seen = {}, seenT = {} }
                cache[key] = st
            end
            active = st
            shown = table.clone(st.out)
            render()
            if #st.out == 0 and not st.stop then fetchInto(st) else status.Text = #st.out .. " lagu" end
        end

        local function setForm(on)
            form.Visible = on
            list.Size = UDim2.fromOffset(210, on and (LIST_H - 106) or LIST_H)
        end
        showTab = function(name)
            tab = name
            for n, b in pairs(tabBtns) do
                selected(b, n == name)
                b.BackgroundTransparency = n == name and 0 or 1
            end
            local custom = name == "Lagu saya"
            setForm(custom)
            active = nil
            if name == "Favorit" or custom then
                shown = table.clone(custom and mine or favs)
                status.Text = #shown .. " lagu"
                render()
            else
                for _, d in ipairs(TABS) do
                    if d[1] == name then showSearch(d[1], d[2], d.only) end
                end
            end
        end

        -- daftar kategori (1 kolom, bisa digulir)
        local tabHolder = new("ScrollingFrame", { Position = UDim2.fromOffset(8, 10), Size = UDim2.fromOffset(116, H - 20),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = C.line,
            AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, win)
        for i, d in ipairs(TABS) do
            tabBtns[d[1]] = button(tabHolder, 0, (i - 1) * 34, 110, 30, d[1], 11, function() showTab(d[1]) end)
        end
        search.FocusLost:Connect(function(enter)
            local word = search.Text:match("^%s*(.-)%s*$")
            if not enter or word == "" then return end
            tab = "Cari"
            for _, b in pairs(tabBtns) do
                selected(b, false)
                b.BackgroundTransparency = 1
            end
            setForm(false)
            showSearch("cari:" .. word, { word, word .. " remix", word .. " slowed", word .. " full", word .. " lyrics",
                word .. " dj", word .. " cover", word .. " mix", word .. " nightcore", word .. " sad" })
        end)

        -- ---------- pemutar tengah ----------
        local nowCover = cover(win, 146, 108, 104)
        nowCover:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
        local ring = stroke(nowCover)
        ring.Color, ring.Thickness = C.white, 3
        gradient(ring, 45)
        setImage(nowCover, TIAN_ART)
        local nowTitle = label(win, 262, 112, 172, 24, "Pilih lagu", 15, C.white, true)
        local nowArtist = label(win, 262, 138, 172, 16, "TianHub", 12, C.muted)
        local bars = {}
        local function addBars(count, x, y, gap, maxH)
            for i = 1, count do
                local b = box(win, x + (i - 1) * gap, y, gap - 3, 3, C.white, 2)
                b.AnchorPoint = Vector2.new(0, 1)
                gradient(b, -90)
                bars[#bars + 1] = { b, i, maxH, gap - 3 }
            end
        end
        addBars(24, 262, 208, 7, 52)
        addBars(36, 146, 458, 8, 84)

        local function nowPlaying(t)
            nowTitle.Text = t.title
            nowArtist.Text = t.artist or ""
            covers[nowCover] = keyOf(t)
            local a = artOf(t)
            setImage(nowCover, a ~= "" and a or TIAN_ART)
        end

        local token, fails = 0, 0
        local function step(dir)
            if #queue == 0 then
                if #shown == 0 then return end
                queue, index = table.clone(shown), 0
            end
            if shuffle and #queue > 1 then
                local i = index
                repeat i = math.random(#queue) until i ~= index
                index = i
            else
                index = (index + dir - 1) % #queue + 1
            end
            play()
        end

        play = function()
            local t = queue[index]
            if not t then return end
            current = t
            token += 1
            local myToken = token
            sound:Stop()
            sound.SoundId = ""
            nowPlaying(t)
            highlight()
            task.spawn(function() fetchArt(t) end)
            for i = 1, 3 do
                local nx = queue[index + i]
                if nx then task.spawn(function() fetchArt(nx) end) end
            end
            task.spawn(function()
                local asset
                pcall(function()
                    if t.id then
                        asset = "rbxassetid://" .. t.id
                    elseif canFile and customAsset then
                        local path = DIR .. "/" .. hash(t.url) .. (t.url:lower():find("%.ogg") and ".ogg" or ".mp3")
                        if not isfile(path) then
                            status.Text = "Download lagu..."
                            local body = game:HttpGet(t.url)
                            if #body > 2048 then writefile(path, body) end
                        end
                        if isfile(path) then asset = customAsset(path) end
                    end
                end)
                if myToken ~= token or not alive then return end
                if asset then
                    sound.SoundId = asset
                    sound.TimePosition = 0
                    sound:Play()
                    local t0 = os.clock()
                    while alive and myToken == token and not sound.IsLoaded and os.clock() - t0 < 6 do task.wait(0.2) end
                    if myToken ~= token or not alive then return end
                    if sound.IsLoaded then fails = 0 status.Text = "Memutar" return end
                end
                fails += 1
                if fails < 5 then
                    status.Text = "Lagu ini tidak bisa diputar, lanjut..."
                    task.wait(0.5)
                    if myToken == token and alive then step(1) end
                else
                    fails = 0
                    status.Text = "Beberapa lagu gagal diputar, coba kategori lain"
                end
            end)
        end

        local sh, rp
        sh = button(win, 147, 272, 48, 28, "Acak", 11, function() shuffle = not shuffle selected(sh, shuffle) end)
        button(win, 203, 268, 48, 36, "◀◀", 13, function() step(-1) end, 18)
        local pp = button(win, 261, 259, 54, 54, "▶", 20, function()
            if not current then step(1)
            elseif sound.IsPlaying then sound:Pause()
            elseif sound.SoundId ~= "" then sound:Resume() end
        end, 27)
        selected(pp, true)
        button(win, 325, 268, 48, 36, "▶▶", 13, function() step(1) end, 18)
        rp = button(win, 381, 272, 48, 28, "Ulang", 11, function() loop = not loop selected(rp, loop) end)

        local setSeek = slider(win, 146, 232, 288, function(a)
            if sound.TimeLength > 0 then sound.TimePosition = a * sound.TimeLength end
        end)
        local tNow = label(win, 146, 241, 50, 16, "0:00", 11, C.muted)
        local tEnd = label(win, 384, 241, 50, 16, "0:00", 11, C.muted)
        tEnd.TextXAlignment = Enum.TextXAlignment.Right
        label(win, 146, 328, 50, 16, "Volume", 10, C.muted)
        local setVol
        setVol = slider(win, 198, 336, 236, function(a)
            volume, sound.Volume = a, a * 4
            dirty = true
            setVol(a)
        end)
        setVol(volume)

        conns[#conns + 1] = sound.Ended:Connect(function()
            if loop then sound.TimePosition = 0 sound:Play() else step(1) end
        end)
        local acc = 0
        conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
            if sound.IsPlaying then nowCover.Rotation = (nowCover.Rotation + dt * 30) % 360 end
            acc += dt
            if acc < 0.05 then return end
            acc = 0
            if not win.Visible or not host.scroll.Visible then return end
            local loud = math.clamp(sound.PlaybackLoudness / 400, 0, 1)
            local now = os.clock()
            for _, v in ipairs(bars) do
                local b, i, maxH, bw = v[1], v[2], v[3], v[4]
                local h = sound.IsPlaying and (3 + loud * maxH * math.abs(math.noise(i * 0.37, now * 4)) * 2) or 3
                b.Size = UDim2.fromOffset(bw, math.clamp(h, 3, maxH))
            end
            local len = sound.TimeLength
            setSeek(len > 0 and math.clamp(sound.TimePosition / len, 0, 1) or 0)
            tNow.Text, tEnd.Text = fmt(sound.TimePosition), fmt(len)
            pp.Text = sound.IsPlaying and "II" or "▶"
        end)

        -- kategori dimuat saat tab music(tian) pertama kali dibuka (tidak membebani saat script start)
        local started = false
        local function start()
            if started then return end
            started = true
            showTab("Populer")
        end
        if host.scroll.Visible then start() end
        host.scroll:GetPropertyChangedSignal("Visible"):Connect(function()
            if host.scroll.Visible then start() end
        end)
    end, function(e) logQuiet("[TianHub] music tab error: " .. tostring(e)) end)

    search:GetPropertyChangedSignal("Text"):Connect(function()
        local query = string.lower(search.Text)
        local counts = {}
        for pageName, p in pairs(pages) do
            local visibleCount = 0
            for _, d in ipairs(p.scroll:GetDescendants()) do
                if d:IsA("Frame") and d.Name:match("Card$") then
                    local match = (query == "")
                    if not match then
                        for _, t in ipairs(d:GetDescendants()) do
                            if (t:IsA("TextLabel") or t:IsA("TextButton") or t:IsA("TextBox"))
                                    and t.Text ~= ""
                                    and string.find(string.lower(t.Text), query, 1, true) then
                                match = true
                                break
                            end
                        end
                    end
                    d.Visible = match
                    if match then visibleCount += 1 end
                end
            end
            counts[pageName] = visibleCount
        end

        if query ~= "" and selectedTab and (counts[selectedTab] or 0) == 0 then
            for _, tab in ipairs(TABS) do
                if (counts[tab.Name] or 0) > 0 then
                    setPage(tab.Name)
                    break
                end
            end
        end
    end)

    minimize.Activated:Connect(function()
        hideUI()
    end)
    local confirmOverlay = nil

    local function askClose()
        if confirmOverlay and confirmOverlay.Parent then return end

        local overlay = create("TextButton", {
            Name = "CloseConfirm",
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 50,
        }, main)
        round(overlay, 14)
        confirmOverlay = overlay
        tween(overlay, 0.15, {BackgroundTransparency = 0.4})

        local dialog = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(290, 138),
            BackgroundColor3 = C.panel,
            BorderSizePixel = 0,
            ZIndex = 51,
        }, overlay)
        round(dialog, 12)
        outline(dialog, 1, 0.2)
        local dialogScale = create("UIScale", {Scale = 0.92}, dialog)
        tween(dialogScale, 0.15, {Scale = 1})

        create("TextLabel", {
            Position = UDim2.fromOffset(18, 14),
            Size = UDim2.new(1, -36, 0, 22),
            BackgroundTransparency = 1,
            Text = "Close TianHub?",
            TextColor3 = C.text,
            TextSize = 15,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 52,
        }, dialog)
        create("TextLabel", {
            Position = UDim2.fromOffset(18, 40),
            Size = UDim2.new(1, -36, 0, 34),
            BackgroundTransparency = 1,
            Text = "The window will be hidden. Tap the floating button to open it again.",
            TextColor3 = C.muted,
            TextSize = 12,
            Font = Enum.Font.Gotham,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            ZIndex = 52,
        }, dialog)

        local function dialogButton(text, anchorX, posX, bgColor, hoverColor, onClick)
            local b = create("TextButton", {
                AnchorPoint = Vector2.new(anchorX, 0),
                Position = UDim2.new(anchorX, posX, 0, 92),
                Size = UDim2.new(0.5, -23, 0, 32),
                BackgroundColor3 = bgColor,
                Text = text,
                TextColor3 = C.text,
                TextSize = 13,
                Font = Enum.Font.GothamMedium,
                AutoButtonColor = false,
                ZIndex = 52,
            }, dialog)
            round(b, 8)
            b.MouseEnter:Connect(function()
                if canHover() then tween(b, 0.1, {BackgroundColor3 = hoverColor}) end
            end)
            b.MouseLeave:Connect(function()
                tween(b, 0.1, {BackgroundColor3 = bgColor})
            end)
            b.Activated:Connect(onClick)
            return b
        end

        local function dismiss()
            if confirmOverlay == overlay then confirmOverlay = nil end
            if overlay.Parent then overlay:Destroy() end
        end

        dialogButton("Cancel", 0, 18, C.panel2, C.hover, dismiss)
        dialogButton("Yes, close", 1, -18, C.red, Color3.fromRGB(240, 96, 108), function()
            dismiss()
            hideUI()
        end)
    end

    close.Activated:Connect(askClose)

    local btnDragging, btnMoved = false, false
    local btnStart, btnStartPos
    openButton.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            btnDragging = true
            btnMoved = false
            btnStart = input.Position
            btnStartPos = openButton.AbsolutePosition - gui.AbsolutePosition
        end
    end)
    keep(UserInputService.InputChanged:Connect(function(input)
        if btnDragging and btnStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - btnStart
            if not btnMoved and delta.Magnitude > 8 then
                btnMoved = true
            end
            if btnMoved then
                local g = gui.AbsoluteSize
                local sz = openButton.AbsoluteSize
                local x = math.clamp(btnStartPos.X + delta.X, 0, math.max(g.X - sz.X, 0))
                local y = math.clamp(btnStartPos.Y + delta.Y, 0, math.max(g.Y - sz.Y, 0))
                openButton.Position = UDim2.fromOffset(x, y)
            end
        end
    end))
    keep(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            btnDragging = false
        end
    end))
    openButton.Activated:Connect(function()
        if btnMoved or dragging then return end
        if isOpen then
            hideUI()
        else
            openUI()
        end
    end)

    local grip = create("TextButton", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -8, 1, -8),
        Size = UDim2.fromOffset(24, 24),
        BackgroundColor3 = C.panel2,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5,
    }, main)
    round(grip, 7)
    outline(grip, 1, 0.5)
    local gripBars = {
        bar(grip, 13, 1.6, 12, 12, -45, C.muted),
        bar(grip, 6, 1.6, 16, 16, -45, C.muted),
    }
    for _, g in ipairs(gripBars) do g.ZIndex = 6 end
    grip.MouseEnter:Connect(function()
        if not canHover() then return end
        for _, g in ipairs(gripBars) do tween(g, 0.1, {BackgroundColor3 = C.text}) end
    end)
    grip.MouseLeave:Connect(function()
        for _, g in ipairs(gripBars) do tween(g, 0.1, {BackgroundColor3 = C.muted}) end
    end)

    local resizing = false
    local rStart, rW, rH, rPos
    local lastGripTap = 0

    grip.InputBegan:Connect(function(input)
        if guiLocked then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if os.clock() - lastGripTap < 0.35 then
                lastGripTap = 0
                setSize(DESIGN_W, DESIGN_H)
                shell.Position = UDim2.fromScale(0.5, 0.5)
                return
            end
            lastGripTap = os.clock()
            resizing = true
            rStart = input.Position
            rW, rH = curW, curH
            rPos = shell.Position
            setScrollLock(true)
        end
    end)

    keep(UserInputService.InputChanged:Connect(function(input)
        if resizing and rStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local k = math.max(scale.Scale, 0.01)
            local delta = (input.Position - rStart) / k
            setSize(rW + delta.X, rH + delta.Y)

            shell.Position = UDim2.new(
                rPos.X.Scale, rPos.X.Offset + (curW - rW) / 2,
                rPos.Y.Scale, rPos.Y.Offset + (curH - rH) / 2
            )
        end
    end))
    keep(UserInputService.InputEnded:Connect(function(input)
        if resizing and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            resizing = false
            rStart = nil
            setScrollLock(false)
        end
    end))

    local dragStart, startPos
    local function bindDrag(handle)
        handle.InputBegan:Connect(function(input)
            if guiLocked then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = shell.Position
            end
        end)
    end
    bindDrag(topbar)
    bindDrag(sidebar)

    keep(UserInputService.InputChanged:Connect(function(input)
        if dragging and dragStart and startPos and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = (input.Position - dragStart) / math.max(scale.Scale, 0.01)
            shell.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
            local gp, gs = gui.AbsolutePosition, gui.AbsoluteSize
            local sp, ss = shell.AbsolutePosition, shell.AbsoluteSize
            local kk = math.max(scale.Scale, 0.01)
            local minX, maxX = gp.X - ss.X + 120, gp.X + gs.X - 120

            local minY, maxY = gp.Y - 34 * kk, gp.Y + gs.Y - 60
            local cx = math.clamp(sp.X, minX, maxX) - sp.X
            local cy = math.clamp(sp.Y, minY, maxY) - sp.Y
            if cx ~= 0 or cy ~= 0 then
                local k = math.max(scale.Scale, 0.01)
                shell.Position = shell.Position + UDim2.fromOffset(cx / k, cy / k)
            end
        end
    end))
    keep(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
            dragStart = nil
            startPos = nil
        end
    end))

    UI.gui, UI.main, UI.shell, UI.C, UI.controls, UI.pages = gui, main, shell, C, controls, pages
    UI.makeCard, UI.makeToggle, UI.makeSlider, UI.makeDropdown = makeCard, makeToggle, makeSlider, makeDropdown
    UI.resolveIcon = resolveIcon
    UI.logoAsset = LOGO_ASSETS[1]
    UI.makeButton, UI.makeNote, UI.makeInfoRow = makeButton, makeNote, makeInfoRow
    UI.toast, UI.openUI, UI.hideUI, UI.startLogoResolver, UI.setPage = toast, openUI, hideUI, startLogoResolver, setPage
end

return UI
