--[[ ENG STORE · Mutation Hunter (Chop a Tree and Grow an Egg)
     Scan buah mutasi di server ini + hop ke server lain (lama & sepi). TANPA auto farm, TANPA Discord:
     temuan ditampilkan di layar & ditandai di pohonnya, kamu sendiri yang jalan ke sana dan menebang.
     loadstring(game:HttpGet("https://raw.githubusercontent.com/deangisham77/eng-scripts/main/hunt.lua"))()
]]
local VERSI = "1.3.0"
local URL   = "https://raw.githubusercontent.com/deangisham77/eng-scripts/main/hunt.lua"

if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(4)   -- beri waktu game selesai memuat server baru; kerja berat di detik-detik awal bikin Roblox crash
local G = getgenv and getgenv() or _G
if G.ENG_HUNT and G.ENG_HUNT.stop then pcall(G.ENG_HUNT.stop) end
local ST = { run = true }
G.ENG_HUNT = ST

local Players = game:GetService("Players")
local Http    = game:GetService("HttpService")
local RS      = game:GetService("ReplicatedStorage")
local TS      = game:GetService("TeleportService")
local UIS     = game:GetService("UserInputService")
local lp      = Players.LocalPlayer
local PLACE   = game.PlaceId
local JOB     = game.JobId

local okCfg, Config = pcall(function() return require(RS:WaitForChild("EggGame", 20):WaitForChild("Config", 20)) end)
local TreeZones = workspace:WaitForChild("Lobby", 20) and workspace.Lobby:WaitForChild("TreeZones", 20)
local PUSAT = {136,189,245,301,354,411,468,523,578,637,691,749,805,858,917,973,1029,1085,1141,1197,1253,1309,1365,1421,1477,1533,1589,1645,1701}   -- 26-28 = Cyber Lab, Orbital Station, Quantum Core (19 Des), 29 = Galaxy Graveyard (26 Des)

----------------------------------------------------------------- setting (tersimpan di file executor)
local FILE_SET, FILE_DIKUNJUNGI, FILE_GAGAL = "ENG_hunt_setting.json", "ENG_hunt_server.json", "ENG_hunt_gagal.json"
local SET = {
    target = { Glitched = true, Divine = true, Nebula = true, Astral = true, Void = true, ["Dark Matter"] = true, Frozen = true, Volcanic = true },
    giant = 800,            -- 0 = Giant tidak dicari
    mode = "Lama & sepi",   -- cara pilih server berikutnya
    auto = false,           -- auto hop kalau server ini tidak ada target
    minUmur = 20,           -- menit; server lebih muda dari ini langsung dilewati saat auto hop
    tanda = true,           -- teks + sorot di atas pohon temuan
    bukaUlang = true,       -- hop dengan menutup & membuka ulang Roblox (butuh helper PC) — jauh lebih stabil dari teleport
    hemat = true,           -- render hemat: grafik minimum + layar 3D dimatikan saat loading/scan/hop
    jauh = true,            -- scan zona jauh (pelan, satu per satu)
}
pcall(function()
    if isfile and isfile(FILE_SET) then
        local d = Http:JSONDecode(readfile(FILE_SET))
        for k, v in pairs(d) do SET[k] = v end
    end
end)
if type(SET.target) == "table" and SET.target.Nebula == nil and (SET.target.Astral or SET.target.Divine) then SET.target.Nebula = true end   -- mutasi baru update 19 Des
local function simpan() pcall(function() if writefile then writefile(FILE_SET, Http:JSONEncode(SET)) end end) end

local MUTASI = { "Aurora", "Glitched", "Jolly", "Divine", "Nebula", "Astral", "Void", "Dark Matter", "Frozen", "Volcanic", "Gingerbread", "Sugarplum", "Candy Cane", "Rainbow", "Diamond", "Toxic", "Gold", "Chocolate", "Electric", "Bloom" }
local WARNA = { Divine = Color3.fromRGB(255,215,90), Astral = Color3.fromRGB(123,97,255), Void = Color3.fromRGB(148,163,184),
    ["Dark Matter"] = Color3.fromRGB(170,90,255), Frozen = Color3.fromRGB(165,210,255), Volcanic = Color3.fromRGB(255,90,40),
    Rainbow = Color3.fromRGB(255,64,200), Glitched = Color3.fromRGB(0,255,180), Diamond = Color3.fromRGB(120,225,255),
    Toxic = Color3.fromRGB(110,230,60), Gold = Color3.fromRGB(255,205,45), Chocolate = Color3.fromRGB(160,100,60),
    Electric = Color3.fromRGB(255,230,60), Giant = Color3.fromRGB(255,150,40),
    Nebula = Color3.fromRGB(255,120,230), ["Candy Cane"] = Color3.fromRGB(240,70,80), Bloom = Color3.fromRGB(255,160,200),
    Aurora = Color3.fromRGB(110,235,200), Jolly = Color3.fromRGB(232,244,255), Gingerbread = Color3.fromRGB(225,140,80), Sugarplum = Color3.fromRGB(214,136,255) }
local EMOJI = setmetatable({ Divine = "👑", Astral = "🌌", Void = "🕳️", ["Dark Matter"] = "🌑", Frozen = "❄️", Volcanic = "🌋",
    Rainbow = "🌈", Glitched = "👾", Diamond = "💎", Toxic = "☣️", Gold = "🥇", Chocolate = "🍫", Electric = "⚡", Giant = "🍈",
    Nebula = "🌠", ["Candy Cane"] = "🍬", Bloom = "🌸", Aurora = "🎆", Jolly = "🎅", Gingerbread = "🍪", Sugarplum = "🍭" },
    { __index = function() return "🌳" end })

-- mutasi baru dari update game ikut otomatis: masuk daftar tombol, dan yang langka (harga >= x1300 / khusus event) langsung jadi target
do
    local kenal = {}
    for _, m in ipairs(type(SET.kenal) == "table" and SET.kenal or { "Glitched", "Divine", "Nebula", "Astral", "Void", "Dark Matter", "Frozen",
        "Volcanic", "Rainbow", "Diamond", "Candy Cane", "Toxic", "Gold", "Chocolate", "Electric", "Bloom", "Normal", "Shiny", "Wet" }) do kenal[m] = true end
    if type(SET.target) ~= "table" then SET.target = {} end
    local mau = SET.target.Divine or SET.target.Astral or SET.target.Glitched
    for _, m in ipairs(okCfg and type(Config) == "table" and type(Config.Mutations) == "table" and Config.Mutations or {}) do
        local n = m.Name
        if type(n) == "string" then
            if n ~= "Normal" and n ~= "Shiny" and n ~= "Wet" and not table.find(MUTASI, n) then
                table.insert(MUTASI, 1, n)
                if typeof(m.Color) == "Color3" and not WARNA[n] then WARNA[n] = m.Color end
            end
            if not kenal[n] then
                local langka = (tonumber(m.PriceMultiplier) or 0) >= 1300 or (m.Limited == true and (tonumber(m.Chance) or 0) == 0)
                if mau and langka then SET.target[n] = true end
                kenal[n] = true
            end
        end
    end
    SET.kenal = {}
    for n in pairs(kenal) do table.insert(SET.kenal, n) end
    simpan()
end

----------------------------------------------------------------- render hemat
local RunS, Lighting = game:GetService("RunService"), game:GetService("Lighting")
local efekMati = {}
local function render3D(on) pcall(function() RunS:Set3dRenderingEnabled(on) end) end
local function grafikRingan()
    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function() Lighting.GlobalShadows = false end)
    for _, e in ipairs(Lighting:GetChildren()) do
        if e:IsA("PostEffect") and e.Enabled then e.Enabled = false; table.insert(efekMati, e) end
    end
    pcall(function() workspace.Terrain.Decoration = false end)
end
local function grafikPulih()
    for _, e in ipairs(efekMati) do pcall(function() e.Enabled = true end) end
    efekMati = {}
    pcall(function() Lighting.GlobalShadows = true end)
end

----------------------------------------------------------------- GUI
local C = { bg = Color3.fromRGB(14,16,24), kartu = Color3.fromRGB(24,27,40), garis = Color3.fromRGB(50,55,80),
    teks = Color3.fromRGB(235,238,245), redup = Color3.fromRGB(135,143,160), biru = Color3.fromRGB(0,150,255),
    hijau = Color3.fromRGB(0,200,120), kuning = Color3.fromRGB(255,190,60), merah = Color3.fromRGB(235,70,80) }
local function new(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function tombol(parent, teks, warna, props)
    local b = new("TextButton", { BackgroundColor3 = warna or C.kartu, BorderSizePixel = 0, AutoButtonColor = true,
        Font = Enum.Font.GothamBold, Text = teks, TextColor3 = C.teks, TextSize = 12, TextWrapped = true }, parent)
    for k, v in pairs(props or {}) do b[k] = v end
    round(b, 7)
    return b
end

local gui = new("ScreenGui", { Name = "ENG_Hunt", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local okPar = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not okPar then gui.Parent = lp:WaitForChild("PlayerGui") end

local cam = workspace.CurrentCamera
local LEBAR = math.clamp(math.floor((cam and cam.ViewportSize.X or 800) * 0.9), 260, 320)
local main = new("Frame", { BackgroundColor3 = C.bg, BorderSizePixel = 0, Size = UDim2.fromOffset(LEBAR, 420),
    Position = UDim2.new(0, 12, 0.5, -210), Active = true }, gui)
round(main, 12)
new("UIStroke", { Color = C.garis, Thickness = 1.5 }, main)

-- header (juga pegangan geser)
local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40) }, main)
new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -90, 0, 20),
    Font = Enum.Font.GothamBlack, Text = "🎯 MUTATION HUNTER", TextColor3 = C.teks, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left }, head)
new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -90, 0, 14),
    Font = Enum.Font.Gotham, Text = "ENG STORE · v" .. VERSI .. " · tanpa auto farm", TextColor3 = C.redup, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left }, head)
local bKecil = tombol(head, "–", C.kartu, { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -66, 0, 6) })
local bTutup = tombol(head, "✕", C.kartu, { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -34, 0, 6) })

do -- geser jendela (mouse & sentuh)
    local seret, awal, posAwal
    head.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            seret, awal, posAwal = true, i.Position, main.Position
            i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then seret = false end end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if seret and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - awal
            main.Position = UDim2.new(posAwal.X.Scale, posAwal.X.Offset + d.X, posAwal.Y.Scale, posAwal.Y.Offset + d.Y)
        end
    end)
end

local isi = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 40),
    Size = UDim2.new(1, 0, 1, -40), ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, main)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, isi)
new("UIPadding", { PaddingBottom = UDim.new(0, 10) }, isi)

local urut = 0
local function blok(judul, tinggi)
    urut += 1
    local f = new("Frame", { BackgroundColor3 = C.kartu, BorderSizePixel = 0, Size = UDim2.new(1, -20, 0, tinggi), LayoutOrder = urut,
        AutomaticSize = tinggi == 0 and Enum.AutomaticSize.Y or Enum.AutomaticSize.None }, isi)
    round(f, 9)
    new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, f)
    if judul then
        new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), Font = Enum.Font.GothamBold, Text = judul,
            TextColor3 = C.redup, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0 }, f)
    end
    return f
end

-- 1. status server
local kStatus = blok(nil, 0)
new("UIListLayout", { Padding = UDim.new(0, 2) }, kStatus)
local lServer = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Font = Enum.Font.GothamBold, RichText = true,
    TextColor3 = C.teks, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left }, kStatus)
local lStatus = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), Font = Enum.Font.Gotham, TextWrapped = true,
    TextColor3 = C.redup, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, kStatus)
local function status(t, w) lStatus.Text = t; lStatus.TextColor3 = w or C.redup end

-- 2. temuan
local kTemu = blok("🍎 TEMUAN DI SERVER INI  (ketuk = tandai di pohon)", 0)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, kTemu)
local lKosong = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Font = Enum.Font.Gotham, LayoutOrder = 1,
    Text = "Belum ada — sedang scan…", TextColor3 = C.redup, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left }, kTemu)

-- 3. hop
local kHop = blok("🔁 PINDAH SERVER", 0)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, kHop)
local barisA = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1 }, kHop)
local bHop  = tombol(barisA, "HOP SEKARANG", C.biru, { Size = UDim2.new(0.5, -3, 1, 0) })
local bAuto = tombol(barisA, "", C.kartu, { Size = UDim2.new(0.5, -3, 1, 0), Position = UDim2.new(0.5, 3, 0, 0) })
new("UIStroke", { Color = C.garis }, bAuto)
local barisB = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 2 }, kHop)
local bMode = tombol(barisB, "", C.bg, { Size = UDim2.new(0.6, -3, 1, 0), TextSize = 11 })
local bUmur = tombol(barisB, "", C.bg, { Size = UDim2.new(0.4, -3, 1, 0), Position = UDim2.new(0.6, 3, 0, 0), TextSize = 11 })
new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 3, Font = Enum.Font.Gotham, TextWrapped = true,
    TextColor3 = C.redup, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
    Text = "Auto hop pindah kalau server ini tidak ada target, dan BERHENTI otomatis begitu target ketemu." }, kHop)

-- 4. target
local kTarget = blok("🎯 TARGET MUTASI", 0)
local grid = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, kTarget)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, kTarget)
new("UIGridLayout", { CellSize = UDim2.new(0.5, -3, 0, 28), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
local bGiant = tombol(kTarget, "", C.bg, { Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 2, TextSize = 11 })
local kOpsi = blok("⚙️ TAMPILAN & SCAN", 0)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, kOpsi)
local bTanda = tombol(kOpsi, "", C.bg, { Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1, TextSize = 11 })
local bJauh  = tombol(kOpsi, "", C.bg, { Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 2, TextSize = 11 })
local bHemat = tombol(kOpsi, "", C.bg, { Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 3, TextSize = 11 })
local bCara  = tombol(kOpsi, "", C.bg, { Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 4, TextSize = 11, Visible = false })

local tirai = new("TextLabel", { BackgroundColor3 = Color3.fromRGB(8, 9, 14), Size = UDim2.fromScale(1, 1), ZIndex = 0,
    Visible = false, Font = Enum.Font.GothamBold, TextColor3 = C.redup, TextSize = 14,
    Text = "🔋 Render hemat — layar 3D dimatikan selama scan / pindah server" }, gui)
local function hemat(aktif)                       -- aktif=true: matikan 3D (scan/hop) · false: tampilkan lagi
    local mati = aktif and SET.hemat
    render3D(not mati)
    tirai.Visible = mati and true or false
end
local mini = tombol(gui, "🎯", C.biru, { Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0, 12, 0.5, -22), Visible = false, TextSize = 20 })

----------------------------------------------------------------- penanda pohon (hanya tampilan di layarmu)
local tanda = {}
local function hapusTanda(id)
    local t = tanda[id]
    if t then for _, o in ipairs(t) do pcall(function() o:Destroy() end) end; tanda[id] = nil end
end
local function jumlahTanda() local n = 0 for _ in pairs(tanda) do n += 1 end return n end
local function pasangTanda(id, t, teks, warna)
    hapusTanda(id)
    if not SET.tanda or not t or not t.pos or jumlahTanda() >= 12 then return end
    local jangkar = new("Part", { Name = "ENG_hunt_tanda", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
        Transparency = 1, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(t.pos + Vector3.new(0, 9, 0)) }, workspace)
    local bb = new("BillboardGui", { Adornee = jangkar, Size = UDim2.fromOffset(190, 34), AlwaysOnTop = true, MaxDistance = 100000 }, gui)
    local lb = new("TextLabel", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1),
        Font = Enum.Font.GothamBold, Text = teks, TextColor3 = warna, TextScaled = true }, bb)
    round(lb, 6)
    local list = { jangkar, bb }
    if t.tree and t.tree.Parent then
        table.insert(list, new("Highlight", { Adornee = t.tree, FillColor = warna, FillTransparency = 0.55, OutlineColor = warna,
            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, gui))
    end
    tanda[id] = list
end

----------------------------------------------------------------- deteksi
local TEMU = {}            -- id → { tree, zona, nama, utama, buah, giant, baris }
local function cocok(tree)
    if tree:GetAttribute("OnlyFor") ~= nil or tree:GetAttribute("State") == "Fallen" then return nil end
    if not tree:FindFirstChild("HangingFruit") then return nil end
    local mut = tree:GetAttribute("Mutation")
    if typeof(mut) ~= "string" then mut = "Normal" end
    local giant = tonumber(tree:GetAttribute("Giant")) or 0
    local parts = (Config and Config.mutationParts and Config.mutationParts(mut)) or { mut }
    local kena = {}
    for _, p in ipairs(parts) do if SET.target[p] then table.insert(kena, p) end end
    local besar = (tonumber(SET.giant) or 0) > 0 and giant >= SET.giant
    if #kena == 0 and not besar then return nil end
    local nama = table.concat(kena, " + ")
    if besar then nama = (nama ~= "" and (nama .. " · ") or "") .. "Giant " .. giant .. "%" end
    return nama, kena[1] or "Giant", giant
end

local suara = new("Sound", { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 1 }, gui)
local adaTarget = false

local function jarak(pos)
    local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    if not (hrp and pos) then return nil end
    return math.floor((hrp.Position - pos).Magnitude)
end
-- pohon dengan TreeId ini masih ada di zonanya? (nil = zona sedang tidak termuat, tidak bisa dipastikan)
local function masihAda(t, id)
    local z = TreeZones and TreeZones:FindFirstChild("Zone" .. t.zona)
    local tr = z and z:FindFirstChild("Trees")
    if not tr or #tr:GetChildren() == 0 then return nil end
    for _, tree in ipairs(tr:GetChildren()) do
        if tree:GetAttribute("TreeId") == id then return tree end
    end
    return false
end

local function gambarDaftar()
    local n = 0
    for id, t in pairs(TEMU) do
        local jauh = false
        if not t.tree.Parent then                      -- dilepas streaming: cek ulang kalau zonanya termuat lagi
            local ada = masihAda(t, id)
            if ada then t.tree = ada elseif ada == nil then jauh = true end
        end
        local hilang = not jauh and (not t.tree.Parent or not cocok(t.tree))
        if hilang then
            if t.baris then t.baris:Destroy() end
            hapusTanda(id); TEMU[id] = nil
        else
            n += 1
            local d = jarak(t.pos)
            t.baris.Text = ("%s %s · %s · Zona %d%s%s%s"):format(EMOJI[t.utama], t.nama, t.buah, t.zona,
                d and (" · " .. d .. "m") or "", jauh and " · jauh" or "", tanda[id] and "  📍" or "")
        end
    end
    lKosong.Visible = n == 0
    adaTarget = n > 0
    return n
end

local function tambah(tree, zona)
    local nama, utama, giant = cocok(tree)
    if not nama then return end
    local id = tree:GetAttribute("TreeId") or tree
    if TEMU[id] and TEMU[id].nama == nama then
        if TEMU[id].tree ~= tree then              -- zona dimuat ulang: objek pohon baru, TreeId sama
            TEMU[id].tree = tree
            if tanda[id] then pasangTanda(id, TEMU[id], EMOJI[utama] .. " " .. nama, WARNA[utama] or C.teks) end
        end
        return
    end
    if TEMU[id] and TEMU[id].baris then TEMU[id].baris:Destroy() end
    local okPos, pos = pcall(function() return tree:GetPivot().Position end)
    local warna = WARNA[utama] or C.teks
    local b = tombol(kTemu, "", C.bg, { Size = UDim2.new(1, 0, 0, 30), TextSize = 11, TextColor3 = warna, LayoutOrder = 2,
        TextXAlignment = Enum.TextXAlignment.Left })
    new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, b)
    local t = { tree = tree, zona = zona or 0, nama = nama, utama = utama, buah = tostring(tree:GetAttribute("Fruit") or tree.Name), baris = b,
        pos = okPos and pos or nil }
    TEMU[id] = t
    b.MouseButton1Click:Connect(function()
        if tanda[id] then hapusTanda(id) else pasangTanda(id, t, EMOJI[utama] .. " " .. nama, warna) end
        gambarDaftar()
    end)
    pasangTanda(id, t, EMOJI[utama] .. " " .. nama, warna)   -- langsung ditandai
    if not adaTarget then pcall(function() suara:Play() end) end
    if tirai.Visible then hemat(false) end
    gambarDaftar()
    if SET.auto then status("🎯 Target ketemu! Auto hop DIJEDA — silakan ambil buahnya.", C.hijau) end
end

local function zonaDari(tree)
    local z = tree.Parent and tree.Parent.Parent
    return z and (tonumber(z:GetAttribute("Zone")) or tonumber(string.match(z.Name, "%d+")))
end
local function scanTermuat()
    if not TreeZones then return end
    for _, z in ipairs(TreeZones:GetChildren()) do
        local tr = z:FindFirstChild("Trees")
        if tr then for _, tree in ipairs(tr:GetChildren()) do pcall(tambah, tree, zonaDari(tree)) end end
    end
end

-- sapu semua zona sekali (memuat zona jauh satu per satu; game bisa patah-patah sebentar)
local sapuSelesai = false
local function sapuSemua()
    if not TreeZones then return end
    scanTermuat()                                  -- zona yang sudah termuat: instan, tanpa beban
    if not SET.jauh then sapuSelesai = true; return end
    local nz = #TreeZones:GetChildren()
    for i = 1, nz do
        if not ST.run or ST.pindah then return end
        local z = TreeZones:FindFirstChild("Zone" .. i)
        if z and z:FindFirstChild("Trees") and #z.Trees:GetChildren() == 0 then
            status(("Scan zona jauh %d/%d… (pelan supaya tidak crash)"):format(i, nz), C.kuning)
            -- tunggu FPS pulih dulu (HP / PC kentang)
            local tunggu = os.clock()
            while ST.run and workspace:GetRealPhysicsFPS() < 25 and os.clock() - tunggu < 5 do task.wait(0.5) end
            task.spawn(function() pcall(function() lp:RequestStreamAroundAsync(Vector3.new(PUSAT[i] or (136 + (i - 1) * 56.8), 0, 0), 4) end) end)
            local t0 = os.clock()
            repeat task.wait(0.2) until not ST.run or #z.Trees:GetChildren() > 0 or os.clock() - t0 > 3
            task.wait(0.6)                             -- jeda antar zona: beban memori tidak menumpuk
        end
        if z and z:FindFirstChild("Trees") then for _, tree in ipairs(z.Trees:GetChildren()) do pcall(tambah, tree, i) end end
    end
    sapuSelesai = true
end

----------------------------------------------------------------- pilih & pindah server
local function bacaDikunjungi()
    local d = {}
    pcall(function() if isfile and isfile(FILE_DIKUNJUNGI) then d = Http:JSONDecode(readfile(FILE_DIKUNJUNGI)) end end)
    if type(d) ~= "table" then d = {} end
    local now = os.time()
    for k, v in pairs(d) do if type(v) ~= "number" or now - v > 45 * 60 then d[k] = nil end end
    return d
end
local function catatDikunjungi(job)
    local d = bacaDikunjungi()
    d[job] = os.time()
    pcall(function() if writefile then writefile(FILE_DIKUNJUNGI, Http:JSONEncode(d)) end end)
end
catatDikunjungi(JOB)

local function bacaGagal()
    local d = {}
    pcall(function() if isfile and isfile(FILE_GAGAL) then d = Http:JSONDecode(readfile(FILE_GAGAL)) end end)
    if type(d) ~= "table" then d = {} end
    local now = os.time()
    for k, v in pairs(d) do if type(v) ~= "number" or now - v > 3 * 3600 then d[k] = nil end end
    return d
end
local function catatGagal(job)
    if not job then return end
    local d = bacaGagal(); d[job] = os.time()
    pcall(function() if writefile then writefile(FILE_GAGAL, Http:JSONEncode(d)) end end)
end
local CALON = {}           -- sisa kandidat dari pengambilan terakhir (dipakai lagi kalau server gagal dimasuki)
local tujuan = nil
local function ambilHalaman(urutan, cursor)
    local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100&excludeFullGames=true"):format(PLACE, urutan)
        .. (cursor and ("&cursor=" .. cursor) or "")
    for coba = 1, 3 do                             -- Roblox kadang menolak sementara (terlalu sering) → tunggu & ulang
        local ok, raw = pcall(function() return game:HttpGet(url) end)
        if ok and raw then
            local ok2, data = pcall(function() return Http:JSONDecode(raw) end)
            if ok2 and type(data) == "table" and type(data.data) == "table" then return data end
        end
        task.wait(2 * coba)
    end
    return nil
end
local function kumpulkan(urutan, syaratMain, maxHal, minSlot)
    minSlot = minSlot or 2
    local dik, gagal = bacaDikunjungi(), bacaGagal()
    local calon, cursor, adaRespon = {}, nil, false
    for _ = 1, maxHal do
        local data = ambilHalaman(urutan, cursor)
        if not data then break end
        adaRespon = true
        for _, s in ipairs(data.data) do
            local main_ = tonumber(s.playing) or 0
            local maks = tonumber(s.maxPlayers) or 8
            -- hanya server SEHAT yang bisa dimasuki: ada slot ≥2, FPS server normal, ping terbaca, belum pernah gagal
            local sehat = (tonumber(s.fps) or 0) >= 40 and tonumber(s.ping) ~= nil
            if s.id and s.id ~= JOB and not dik[s.id] and not gagal[s.id] and main_ <= maks - minSlot and sehat and syaratMain(main_, maks) then
                table.insert(calon, s)
            end
        end
        if #calon >= 15 or not data.nextPageCursor then break end
        cursor = data.nextPageCursor
        task.wait(1)                               -- jeda antar halaman supaya tidak ditolak Roblox
    end
    return calon, adaRespon
end
local function ambilServer()
    while #CALON > 0 do                            -- pakai sisa kandidat dulu, tanpa minta daftar lagi
        local s = table.remove(CALON, 1)
        if s.id ~= JOB and not bacaGagal()[s.id] then return s end
    end
    local calon, adaRespon
    if SET.mode == "Ramai" then
        -- server ramai yang masih ada slot (kebanyakan 7/8): urut dari yang paling ramai, sisa 1 slot sudah cukup
        calon, adaRespon = kumpulkan("Desc", function(m) return m >= 4 end, 2, 1)
    elseif SET.mode == "Lama & sepi" then
        calon, adaRespon = kumpulkan("Asc", function(m) return m >= 1 end, 3)
    else
        calon, adaRespon = kumpulkan("Asc", function() return true end, 3)
    end
    if #calon == 0 and adaRespon then              -- mode pilihan kosong → ambil server apa saja yang bisa dimasuki
        calon = kumpulkan("Asc", function() return true end, 3)
    end
    if #calon == 0 then return nil, adaRespon and "kosong" or "http" end
    -- acak urutan (mode Lama & sepi / Ramai: ambil dari 12 teratas) lalu simpan sisanya sebagai cadangan
    local n = (SET.mode == "Acak") and #calon or math.min(#calon, 12)
    local pilih = {}
    for i = 1, n do table.insert(pilih, calon[i]) end
    for i = #pilih, 2, -1 do local j = math.random(1, i); pilih[i], pilih[j] = pilih[j], pilih[i] end
    CALON = pilih
    return table.remove(CALON, 1)
end

local FILE_LOMPAT, FILE_HELPER = "ENG_hunt_lompat.json", "ENG_hop_helper.txt"
local function helperHidup()
    local ok, t = pcall(function() return isfile(FILE_HELPER) and tonumber(readfile(FILE_HELPER)) end)
    return ok and t and math.abs(os.time() - t) < 15 or false
end
local sedangHop = false
local function hop(alasan)
    if sedangHop then return end
    sedangHop = true
    status((alasan or "Mencari server…"), C.kuning)
    local s, kenapa = ambilServer()
    if not s then
        status(kenapa == "kosong" and "Semua server yang cocok sudah dikunjungi / penuh. Coba lagi beberapa menit lagi."
            or "Daftar server Roblox tidak bisa diambil (koneksi / dibatasi sementara). Coba lagi sebentar.", C.merah)
        sedangHop = false
        if SET.auto and ST.run and not adaTarget then task.delay(20, function() if ST.run and SET.auto and not adaTarget then hop() end end) end
        return
    end
    catatDikunjungi(s.id)
    tujuan = s.id
    status(("Pindah ke server %d/%d pemain…"):format(tonumber(s.playing) or 0, tonumber(s.maxPlayers) or 8), C.biru)
    ST.pindah = true                               -- hentikan scan zona jauh
    hemat(true)                                    -- layar 3D mati selama teleport (beban GPU/CPU turun)
    if false and SET.bukaUlang and helperHidup() then   -- cara buka ulang dibatalkan
        -- cara stabil: minta helper PC membuka server tujuan, lalu tutup Roblox ini dengan rapi (tanpa teleport)
        local okTulis = pcall(function() writefile(FILE_LOMPAT, Http:JSONEncode({ placeId = PLACE, jobId = s.id, t = os.time() })) end)
        if okTulis then
            status("Buka ulang Roblox ke server baru… (helper PC)", C.biru)
            task.wait(1.5)
            if pcall(function() game:Shutdown() end) then return end
            pcall(function() delfile(FILE_LOMPAT) end)   -- Shutdown tidak didukung → pakai teleport biasa
        end
    end
    for id in pairs(tanda) do hapusTanda(id) end   -- bersihkan penanda sebelum teleport (cegah crash)
    task.wait(0.5)
    pcall(function()
        local q = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
        -- getgenv().ENG_HUNT_NOQUEUE = true (dipasang di autoexec) → tidak pakai queue_on_teleport, autoexec yang menjalankan ulang
        if q and not G.ENG_HUNT_NOQUEUE then q(('loadstring(game:HttpGet("%s?v=" .. os.time()))()'):format(URL)) end
    end)
    local ok = pcall(function() TS:TeleportToPlaceInstance(PLACE, s.id, lp) end)
    if not ok then status("Teleport gagal, coba server lain…", C.merah) end
    task.delay(15, function()   -- teleport tidak jadi tanpa pesan error → server itu dianggap tidak bisa dimasuki
        if not ST.run or not sedangHop then return end
        catatGagal(tujuan)
        sedangHop, ST.pindah = false, false
        hemat(false)
        if SET.auto and not adaTarget then hop("Server tidak merespons — coba server lain…")
        else status("Server tadi tidak bisa dimasuki. Tekan HOP lagi.", C.merah) end
    end)
end
local cTp = TS.TeleportInitFailed:Connect(function(p)
    if p == lp then
        catatGagal(tujuan)                         -- jangan dicoba lagi selama 3 jam
        sedangHop, ST.pindah = false, false
        status("Server tidak bisa dimasuki — coba server lain…", C.merah)
        if ST.run then task.delay(1.5, function() hop("Mencari server lain yang bisa dimasuki…") end) end
    end
end)

----------------------------------------------------------------- tombol
local tChip = {}
local function gambarTombol()
    bAuto.Text = SET.auto and "AUTO HOP: ON" or "AUTO HOP: OFF"
    bAuto.BackgroundColor3 = SET.auto and C.hijau or C.kartu
    bMode.Text = "Server: " .. SET.mode
    bUmur.Text = "Min umur: " .. SET.minUmur .. "m"
    bTanda.Text = SET.tanda and "🏷️ Teks & sorot di pohon: ON" or "🏷️ Teks & sorot di pohon: OFF"
    bTanda.BackgroundColor3 = SET.tanda and C.hijau or C.bg
    bJauh.Text = SET.jauh and "🔭 Scan zona jauh: ON (pelan)" or "🔭 Scan zona jauh: OFF (hanya sekitar + pengumuman)"
    bJauh.BackgroundColor3 = SET.jauh and C.hijau or C.bg
    bHemat.Text = SET.hemat and "🔋 Render hemat: ON" or "🔋 Render hemat: OFF"
    bHemat.BackgroundColor3 = SET.hemat and C.hijau or C.bg
    local hidup = helperHidup()
    bCara.Text = SET.bukaUlang and ("🔄 Cara hop: buka ulang Roblox" .. (hidup and " (helper ✅)" or " (helper ❌ → teleport)"))
        or "🔄 Cara hop: teleport biasa"
    bCara.BackgroundColor3 = SET.bukaUlang and (hidup and C.hijau or C.kuning) or C.bg
    bGiant.Text = (tonumber(SET.giant) or 0) > 0 and ("🍈 Giant ≥ " .. SET.giant .. "%") or "🍈 Giant: tidak dicari"
    for m, b in pairs(tChip) do
        local on = SET.target[m]
        b.BackgroundColor3 = on and (WARNA[m] or C.biru) or C.bg
        b.TextColor3 = on and Color3.new(0.05, 0.05, 0.08) or C.redup
    end
end
for i, m in ipairs(MUTASI) do
    local b = tombol(grid, EMOJI[m] .. " " .. m, C.bg, { TextSize = 11, LayoutOrder = i })
    tChip[m] = b
    b.MouseButton1Click:Connect(function()
        SET.target[m] = not SET.target[m] or nil
        simpan(); gambarTombol(); scanTermuat(); gambarDaftar()
    end)
end
local GIANT_STEP = { 0, 300, 500, 800, 1000, 1500 }
bGiant.MouseButton1Click:Connect(function()
    local idx = table.find(GIANT_STEP, SET.giant) or 1
    SET.giant = GIANT_STEP[idx % #GIANT_STEP + 1]
    simpan(); gambarTombol(); scanTermuat(); gambarDaftar()
end)
local MODE = { "Lama & sepi", "Ramai", "Acak" }
bMode.MouseButton1Click:Connect(function()
    SET.mode = MODE[(table.find(MODE, SET.mode) or 1) % #MODE + 1]; simpan(); gambarTombol()
end)
local UMUR = { 0, 10, 20, 30, 45 }
bUmur.MouseButton1Click:Connect(function()
    SET.minUmur = UMUR[(table.find(UMUR, SET.minUmur) or 1) % #UMUR + 1]; simpan(); gambarTombol()
end)
bHop.MouseButton1Click:Connect(function() hop("Mencari server…") end)
bTanda.MouseButton1Click:Connect(function()
    SET.tanda = not SET.tanda; simpan(); gambarTombol()
    if SET.tanda then
        for id, t in pairs(TEMU) do pasangTanda(id, t, EMOJI[t.utama] .. " " .. t.nama, WARNA[t.utama] or C.teks) end
    else
        for id in pairs(tanda) do hapusTanda(id) end
    end
    gambarDaftar()
end)
bJauh.MouseButton1Click:Connect(function() SET.jauh = not SET.jauh; simpan(); gambarTombol() end)
bCara.MouseButton1Click:Connect(function() SET.bukaUlang = not SET.bukaUlang; simpan(); gambarTombol() end)
bHemat.MouseButton1Click:Connect(function()
    SET.hemat = not SET.hemat; simpan(); gambarTombol()
    if SET.hemat then grafikRingan() else grafikPulih(); hemat(false) end
end)
bAuto.MouseButton1Click:Connect(function() SET.auto = not SET.auto; simpan(); gambarTombol(); if not SET.auto and not sedangHop then hemat(false) end end)
bKecil.MouseButton1Click:Connect(function() main.Visible = false; mini.Visible = true end)
mini.MouseButton1Click:Connect(function() main.Visible = true; mini.Visible = false end)
bTutup.MouseButton1Click:Connect(function() if ST.stop then ST.stop() end end)

----------------------------------------------------------------- jalan
local conns = { cTp }
ST.stop = function()
    ST.run = false
    render3D(true)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for id in pairs(tanda) do hapusTanda(id) end
    pcall(function() gui:Destroy() end)
end

gambarTombol()
if not okCfg or not TreeZones then
    status("Bukan game Chop a Tree / gagal memuat.", C.merah)
    return
end

-- pohon yang baru muncul / zona yang baru termuat langsung dicek
table.insert(conns, TreeZones.DescendantAdded:Connect(function(d)
    if not ST.run or not d.Parent or d.Parent.Name ~= "Trees" then return end
    task.delay(0.5, function() if ST.run and d.Parent then pcall(tambah, d, zonaDari(d)) end end)
end))

pcall(function()
    local rem = RS.EggGame:FindFirstChild("Remotes") and RS.EggGame.Remotes:FindFirstChild("Announce")
    if rem then table.insert(conns, rem.OnClientEvent:Connect(function(teks)
        if not ST.run or typeof(teks) ~= "string" then return end
        local polos = string.lower(string.gsub(teks, "<[^>]->", ""))
        if not string.find(polos, "appeared", 1, true) then return end
        for _, z in ipairs(TreeZones:GetChildren()) do
            local f = z:GetAttribute("Fruit")
            if typeof(f) == "string" and string.find(polos, string.lower(f), 1, true) then
                local i = tonumber(z:GetAttribute("Zone")) or tonumber(string.match(z.Name, "%d+"))
                task.spawn(function()
                    pcall(function() lp:RequestStreamAroundAsync(Vector3.new(PUSAT[i] or (136 + (i - 1) * 56.8), 0, 0), 4) end)
                    task.wait(1.5)
                    local tr = z:FindFirstChild("Trees")
                    if tr then for _, tree in ipairs(tr:GetChildren()) do pcall(tambah, tree, i) end end
                end)
            end
        end
    end)) end
end)

task.spawn(function()   -- info server + daftar temuan
    while ST.run do
        local umur = math.floor(workspace.DistributedGameTime / 60)
        lServer.Text = ("👥 %d/%d pemain · ⏱️ server %d menit"):format(#Players:GetPlayers(), Players.MaxPlayers, umur)
        if os.clock() % 5 < 1 then gambarTombol() end
        gambarDaftar()
        task.wait(1)
    end
end)

if SET.hemat then grafikRingan() end
task.spawn(function()
    task.wait(1)
    if SET.auto then hemat(true) end               -- mode auto hop: 3D mati sampai ada target
    local umur = workspace.DistributedGameTime / 60
    if SET.auto and SET.minUmur > 0 and umur < SET.minUmur then
        task.wait(3)
        if not adaTarget then hop(("Server baru %d menit (< %d) — pindah…"):format(math.floor(umur), SET.minUmur)); return end
    end
    sapuSemua()
    gambarDaftar()
    if adaTarget then
        hemat(false)
        status("🎯 Target ketemu! Ketuk baris temuan untuk tanda pohon.", C.hijau)
    elseif SET.auto then
        status("Server ini kosong target — pindah dalam 5 detik… (matikan Auto Hop untuk batal)", C.kuning)
        task.wait(5)
        if ST.run and SET.auto and not adaTarget then hop("Mencari server berikutnya…") end
    else
        hemat(false)
        status("Selesai scan semua zona. Tidak ada target — tekan HOP SEKARANG.", C.redup)
    end
end)
