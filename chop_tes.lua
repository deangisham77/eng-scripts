--[[  ENG STORE · Chop a Tree and Grow an Egg — Notifier Mutasi Buah
      Hanya MEMBACA pohon lalu mengirim kartu ke Discord ENG STORE. Tidak menebang/teleport/membeli.
      Pakai:  loadstring(game:HttpGet("https://raw.githubusercontent.com/deangisham77/eng-scripts/main/chop.lua"))()
      Opsional sebelumnya:
        getgenv().ENG_CHOP_CFG = { NAMA_BOT = "engbinatang", AKUN_BOT = {"akun1","akun2"}, LOMPAT_MIN = 120, LOMPAT_MAX = 300 }
      Pembeli (notif ke server sendiri):
        getgenv().ENG_CHOP_CFG = { KUNCI = "kunci-dari-eng", PING = "<@ID_DISCORD_KAMU>", SETELAN = "ENG" }
      Banyak akun bot: pakai config yang SAMA di semua akun. Nama di kartu = username Roblox masing-masing
      (NAMA_BOT tidak wajib). Kalau 2+ akun bot di server yang sama, hanya 1 yang mengirim (otomatis).

      Dua jalur deteksi:
        1. INSTAN  — pengumuman server game ("A ... appeared in the ...!") untuk Divine, Astral, Void,
                     Dark Matter, Rainbow & Giant ≥800%  → kartu terkirim dalam ±1-2 detik
        2. SCAN    — keliling 22 zona terus-menerus (cadangan + mutasi/Giant yang tidak diumumkan game)
]]

local VERSI      = "3.9.1-tes"
local URL_SCRIPT = "https://raw.githubusercontent.com/deangisham77/eng-scripts/main/chop_tes.lua"

local CFG        = (getgenv and getgenv().ENG_CHOP_CFG) or {}
-- v3.6.6: script dijalankan ulang → hentikan dulu salinan lama (loop & koneksinya dulu tetap jalan = berat & tab tertutup)
pcall(function() if getgenv and type(getgenv().ENG_CHOP_STOP) == "function" then getgenv().ENG_CHOP_STOP(); task.wait(0.5) end end)
-- mode hemat dipasang PALING AWAL supaya lonjakan memori saat mulai lebih kecil
if CFG.HEMAT ~= false then
    pcall(function() if setfpscap then setfpscap(tonumber(CFG.FPS) or 10) end end)
    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)
    pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = 0 end)
end
-- KUNCI pembeli → notif masuk ke channel Discord server pembeli (bukan ke ENG STORE)
local KUNCI      = (type(CFG.KUNCI) == "string" and CFG.KUNCI:match("^[%w%-]+$")) or nil
local URL_NOTIF  = "https://engstore.id/s/chop-hook" .. (KUNCI and ("/" .. KUNCI) or "")
-- tag: "<@USER_ID>" untuk orang, "<@&ROLE_ID>" untuk role; kosongkan "" kalau tidak mau tag
local PING       = CFG.PING or (KUNCI and "" or "<@1299706451069239360>")          -- di-tag untuk semua temuan
local PING_VIP   = CFG.PING_VIP or (KUNCI and "" or "<@705421689386827847>")      -- hanya Divine / Astral / Glitched / Giant ≥1000%
local VIP_MUTASI = { Divine = true, Nebula = true, Astral = true, Glitched = true, Jolly = true, Aurora = true }
local VIP_GIANT  = 1000
local AKUN_BOT   = CFG.AKUN_BOT or {}
local LAPOR_JAM  = tonumber(CFG.LAPOR_JAM) or 6
-- target zona: 0 = semua zona; N = hanya N zona paling ujung (mis. 3 → zona 20, 21, 22 kalau totalnya 22)
local ZONA_UJUNG = tonumber(CFG.ZONA_UJUNG) or 0
-- target KHUSUS zona ujung (mis. Volcanic, Dark Matter, Frozen, Void) — hanya dikabari kalau muncul di zona ujung
local MUTASI_UJUNG, HANYA_UJUNG = {}, false

local G = getgenv and getgenv() or _G
if G.ENG_CHOP and G.ENG_CHOP.stop then pcall(G.ENG_CHOP.stop) end
local STATE = { run = true, putaran = 0, zona = 0, detak = os.clock(), terakhir = nil, notif = "-", kirimTotal = 0 }
G.ENG_CHOP = STATE

local Players = game:GetService("Players")
local Http    = game:GetService("HttpService")
local RS      = game:GetService("ReplicatedStorage")
local UIS     = game:GetService("UserInputService")
local TweenS  = game:GetService("TweenService")
local lp      = Players.LocalPlayer
local NAMA_CFG = (type(CFG.NAMA_BOT) == "string" and CFG.NAMA_BOT ~= "" and CFG.NAMA_BOT:lower() ~= "nama-bot-kamu") and CFG.NAMA_BOT or nil
-- nama di kartu: "NAMA_BOT (username)" supaya selalu jelas akun Roblox mana yang menemukan
local LABEL   = (NAMA_CFG and NAMA_CFG ~= lp.Name) and (NAMA_CFG .. " (" .. lp.Name .. ")") or lp.Name
local req     = (syn and syn.request) or http_request or request or (http and http.request) or (fluxus and fluxus.request)

local okCfg, Config = pcall(function() return require(RS:WaitForChild("EggGame", 20):WaitForChild("Config", 20)) end)
local TreeZones = workspace:WaitForChild("Lobby", 20) and workspace.Lobby:WaitForChild("TreeZones", 20)

local PUSAT = {136,189,245,301,354,411,468,523,578,637,691,749,805,858,917,973,1029,1085,1141,1197,1253,1309,1365,1421,1477,1533,1589,1645,1701}   -- 26-28 = Cyber Lab, Orbital Station, Quantum Core (19 Des), 29 = Galaxy Graveyard (26 Des)
local function jumlahZona() local n = #PUSAT; pcall(function() n = math.max(n, #TreeZones:GetChildren()) end); return n end
local function zonaMin()                     -- zona pertama yang dipantau (target zona ujung)
    local nz = jumlahZona()
    if ZONA_UJUNG and ZONA_UJUNG > 0 and ZONA_UJUNG < nz then return nz - ZONA_UJUNG + 1 end
    return 1
end
local function ujungAktif() return ZONA_UJUNG and ZONA_UJUNG > 0 and zonaMin() > 1 end
local function zonaAwalScan() return (HANYA_UJUNG and ujungAktif()) and zonaMin() or 1 end
local function teksZona()
    local nz, a = jumlahZona(), zonaMin()
    if not ujungAktif() then return ("semua %d zona"):format(nz) end
    return HANYA_UJUNG and ("hanya zona ujung %d–%d"):format(a, nz) or ("%d zona · ujung %d–%d"):format(nz, a, nz)
end
local WARNA = { Divine = 0xFFD75A, Astral = 0x7B61FF, Void = 0x94A3B8, ["Dark Matter"] = 0xAA5AFF, Frozen = 0xA5D2FF,
    Volcanic = 0xFF5A28, Rainbow = 0xFF40C8, Glitched = 0x00FFB4, Diamond = 0x78E1FF, Toxic = 0x6EE63C, Gold = 0xFFCD2D, Giant = 0xFF9628, Nebula = 0xFF78E6, ["Candy Cane"] = 0xF04650,
    Aurora = 0x6EDCCD, Jolly = 0xE8F4FF, Gingerbread = 0xBD5E27, Sugarplum = 0xD688FF, Chocolate = 0xA0643C, Bloom = 0xFFA0C8, Electric = 0xFFE63C }
local EMOJI = setmetatable({ Divine = "👑", Astral = "🌌", Void = "🕳️", ["Dark Matter"] = "🌑", Frozen = "❄️", Volcanic = "🌋",
    Rainbow = "🌈", Glitched = "👾", Diamond = "💎", Toxic = "☣️", Gold = "🥇", Giant = "🍈", Nebula = "🌠", ["Candy Cane"] = "🍬",
    Aurora = "🎆", Jolly = "🎅", Gingerbread = "🍪", Sugarplum = "🍭", Chocolate = "🍫", Bloom = "🌸", Electric = "⚡" }, { __index = function() return "🌳" end })

----------------------------------------------------------------- setting (tersimpan di executor)
local MUTASI, GIANT_ON, GIANT_MIN = { Divine = true, Nebula = true, Astral = true, Glitched = true }, true, tonumber(CFG.GIANT_MIN) or 800
local FILE_SET = "ENG_chop_setting.json"
local KENAL = {}   -- mutasi istimewa yang sudah pernah ditawarkan (yang dimatikan pembeli tidak menyala lagi)
-- istimewa = harga >= x1300, atau mutasi khusus event (Limited, peluang pohon 0): Aurora, Jolly, Gingerbread, Sugarplum
local function istimewa(m) return (tonumber(m.PriceMultiplier) or 0) >= 1300 or (m.Limited == true and (m.Chance or 0) == 0 and not m.TreeChance) end
pcall(function()
    if isfile and isfile(FILE_SET) then
        local d = Http:JSONDecode(readfile(FILE_SET))
        if type(d.mutasi) == "table" then MUTASI = {} for _, m in ipairs(d.mutasi) do MUTASI[m] = true end end
        if type(d.kenal) == "table" then for _, m in ipairs(d.kenal) do KENAL[m] = true end
        else for _, m in ipairs({ "Divine", "Astral", "Glitched" }) do KENAL[m] = true end end
        if tonumber(d.giant) then GIANT_MIN = tonumber(d.giant) end
        if d.giantOn ~= nil then GIANT_ON = d.giantOn and true or false end
        if tonumber(d.zonaUjung) and CFG.ZONA_UJUNG == nil then ZONA_UJUNG = tonumber(d.zonaUjung) end
        if type(d.mutasiUjung) == "table" then MUTASI_UJUNG = {} for _, m in ipairs(d.mutasiUjung) do MUTASI_UJUNG[m] = true end end
        if d.hanyaUjung ~= nil then HANYA_UJUNG = d.hanyaUjung and true or false end
    end
end)
-- v3.6.9: mutasi istimewa BARU dari update game otomatis jadi target, sekali saja; kalau dimatikan tetap mati
pcall(function()
    local mau = MUTASI.Astral or MUTASI.Divine or MUTASI.Glitched
    for _, m in ipairs(Config.Mutations or {}) do
        if istimewa(m) and m.Name ~= "Normal" and not KENAL[m.Name] then
            KENAL[m.Name] = true
            if mau then MUTASI[m.Name] = true end
        end
    end
end)
-- v3.7.0: setelan siap pakai lewat config, tanpa buka menu:  SETELAN = "ENG"
-- atau buatan sendiri: SETELAN = { MUTASI = {"Astral"}, GIANT = 1000, UJUNG = 1, MUTASI_UJUNG = {"Void"}, HANYA_UJUNG = false }   (GIANT = 0 → mati)
-- Dipasang sekali per setelan: perubahan lewat menu sesudahnya tetap tersimpan sampai setelannya diganti.
local SETELAN_SIAP = {
    ENG = {
        MUTASI = { "Sugarplum", "Candy Cane", "Jolly", "Glitched", "Gingerbread", "Aurora", "Divine", "Nebula", "Astral" },
        GIANT = 1000, UJUNG = 1, HANYA_UJUNG = false,
        MUTASI_UJUNG = { "Sugarplum", "Candy Cane", "Jolly", "Glitched", "Gingerbread", "Aurora", "Divine", "Nebula", "Astral",
            "Void", "Dark Matter", "Frozen", "Volcanic" },
    },
}
local SIDIK_SETELAN = nil
pcall(function()
    pcall(function() SIDIK_SETELAN = Http:JSONDecode(readfile(FILE_SET)).setelan end)
    local s = CFG.SETELAN
    if type(s) == "string" then s = SETELAN_SIAP[s:upper()] end
    if type(s) ~= "table" then return end
    local function daftar(t) local r = {} for _, m in ipairs(type(t) == "table" and t or {}) do table.insert(r, tostring(m)) end table.sort(r) return table.concat(r, ",") end
    local sidik = table.concat({ daftar(s.MUTASI), tostring(s.GIANT), tostring(s.UJUNG), daftar(s.MUTASI_UJUNG), tostring(s.HANYA_UJUNG) }, "|")
    if sidik == SIDIK_SETELAN then return end
    SIDIK_SETELAN = sidik
    if type(s.MUTASI) == "table" then
        local baru = {}
        for _, m in ipairs(Config.Mutations or {}) do if istimewa(m) and MUTASI[m.Name] then baru[m.Name] = true end end   -- mutasi event baru tetap ikut
        for _, m in ipairs(s.MUTASI) do baru[m] = true end
        MUTASI = baru
    end
    if type(s.MUTASI_UJUNG) == "table" then MUTASI_UJUNG = {} for _, m in ipairs(s.MUTASI_UJUNG) do MUTASI_UJUNG[m] = true end end
    local g = tonumber(s.GIANT)
    if g then GIANT_ON = g > 0; if g > 0 then GIANT_MIN = g end end
    if tonumber(s.UJUNG) then ZONA_UJUNG = tonumber(s.UJUNG) end
    if s.HANYA_UJUNG ~= nil then HANYA_UJUNG = s.HANYA_UJUNG and true or false end
end)
local function simpanSetting()
    pcall(function()
        if not writefile then return end
        local l, u, kn = {}, {}, {}
        for m in pairs(KENAL) do table.insert(kn, m) end
        for m, v in pairs(MUTASI) do if v then table.insert(l, m) end end
        for m, v in pairs(MUTASI_UJUNG) do if v then table.insert(u, m) end end
        writefile(FILE_SET, Http:JSONEncode({ mutasi = l, giant = GIANT_MIN, giantOn = GIANT_ON, zonaUjung = ZONA_UJUNG,
            mutasiUjung = u, hanyaUjung = HANYA_UJUNG, kenal = kn, setelan = SIDIK_SETELAN }))
    end)
end
simpanSetting()

local function jamWIB(fmt) return os.date("!" .. (fmt or "%H:%M:%S"), os.time() + 7 * 3600) end
local function rgb(hex) return Color3.fromRGB(bit32.band(bit32.rshift(hex, 16), 255), bit32.band(bit32.rshift(hex, 8), 255), bit32.band(hex, 255)) end
local function pct(c)
    if not c or c <= 0 then return "-" end
    local p = c * 100
    if p >= 1 then return ("%.1f%%"):format(p) elseif p >= 0.01 then return ("%.2f%%"):format(p) end
    return ("%.4f%%"):format(p)
end

----------------------------------------------------------------- GUI
local UI = {}
local C = {
    bg = Color3.fromRGB(14, 17, 23), panel = Color3.fromRGB(22, 26, 35), garis = Color3.fromRGB(42, 48, 62),
    teks = Color3.fromRGB(230, 234, 242), redup = Color3.fromRGB(135, 143, 160), hijau = Color3.fromRGB(74, 222, 128),
    merah = Color3.fromRGB(239, 68, 68), kuning = Color3.fromRGB(250, 204, 21), aksen = Color3.fromRGB(34, 197, 94),
}
local function new(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function stroke(o, c, t) new("UIStroke", { Color = c or C.garis, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
local function label(parent, props)
    local l = new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.teks,
        TextXAlignment = Enum.TextXAlignment.Left, RichText = true, TextWrapped = true }, parent)
    for k, v in pairs(props) do l[k] = v end
    return l
end

do
    local parent
    pcall(function() parent = gethui and gethui() end)
    if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
    if not parent then parent = lp:WaitForChild("PlayerGui") end
    pcall(function() local o = parent:FindFirstChild("ENG_ChopNotifier"); if o then o:Destroy() end end)

    local sg = new("ScreenGui", { Name = "ENG_ChopNotifier", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
        IgnoreGuiInset = true })
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
    sg.Parent = parent
    UI.sg = sg

    -- ukuran menyesuaikan layar (HP / cloud phone / PC)
    local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 600)
    local W = math.floor(math.clamp(vp.X * 0.92, 270, 340))
    local H = math.floor(math.clamp(vp.Y * 0.72, 280, 470))
    local main = new("Frame", { Name = "Main", Size = UDim2.new(0, W, 0, H), Position = UDim2.new(0, math.min(16, vp.X * 0.04), 0, math.max(10, vp.Y * 0.12)),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, Active = true, ClipsDescendants = true }, sg)
    round(main, 14); stroke(main, Color3.fromRGB(34, 197, 94), 1)
    UI.main = main

    -- header (bisa digeser)
    local head = new("Frame", { Name = "Head", Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Color3.fromRGB(20, 83, 45), BorderSizePixel = 0, Active = true }, main)
    new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(22, 101, 52), Color3.fromRGB(15, 60, 40)) }, head)
    local logo = new("TextLabel", { Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(0, 10, 0.5, -14), BackgroundColor3 = Color3.fromRGB(10, 40, 24),
        Text = "🌳", TextSize = 15, Font = Enum.Font.GothamBold, TextColor3 = C.teks }, head)
    round(logo, 8)
    label(head, { Size = UDim2.new(1, -100, 0, 18), Position = UDim2.new(0, 46, 0, 5), Text = "<b>ENG STORE</b> · Chop Notifier", TextSize = 13, TextWrapped = false })
    label(head, { Size = UDim2.new(1, -100, 0, 14), Position = UDim2.new(0, 46, 0, 23), Text = "Mutation alert · v" .. VERSI, TextSize = 10, TextColor3 = Color3.fromRGB(167, 243, 208) })
    UI.dot = new("Frame", { Size = UDim2.new(0, 9, 0, 9), Position = UDim2.new(1, -54, 0.5, -4), BackgroundColor3 = C.hijau }, head); round(UI.dot, 5)
    local bMin = new("TextButton", { Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(1, -40, 0.5, -16), BackgroundColor3 = Color3.fromRGB(10, 40, 24),
        Text = "–", TextSize = 18, Font = Enum.Font.GothamBold, TextColor3 = C.teks, AutoButtonColor = true }, head)
    round(bMin, 8)

    -- tab menu
    local tabs = new("Frame", { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.new(0, 8, 0, 50), BackgroundColor3 = C.panel }, main)
    round(tabs, 9)
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Center }, tabs)
    new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, tabs)
    local isi = new("Frame", { Size = UDim2.new(1, 0, 1, -92), Position = UDim2.new(0, 0, 0, 90), BackgroundTransparency = 1 }, main)
    local halaman, tombolTab = {}, {}
    local function buatHalaman(nama)
        local sf = new("ScrollingFrame", { Name = nama, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 4, ScrollBarImageColor3 = C.garis, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false }, isi)
        new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 12) }, sf)
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, sf)
        halaman[nama] = sf
        return sf
    end
    local function pilihTab(nama)
        for n, h in pairs(halaman) do h.Visible = (n == nama) end
        for n, b in pairs(tombolTab) do
            b.BackgroundColor3 = (n == nama) and Color3.fromRGB(21, 128, 61) or C.panel
            b.TextColor3 = (n == nama) and Color3.new(1, 1, 1) or C.redup
        end
    end
    for i, t in ipairs({ { "status", "📊 Status" }, { "target", "🎯 Target" }, { "zona", "📍 Zona" } }) do
        local b = new("TextButton", { LayoutOrder = i, Size = UDim2.new(1 / 3, -3, 0, 28), BackgroundColor3 = C.panel, Text = t[2], TextSize = 12,
            Font = Enum.Font.GothamBold, TextColor3 = C.redup, AutoButtonColor = true }, tabs)
        round(b, 7)
        tombolTab[t[1]] = b
        buatHalaman(t[1])
        b.MouseButton1Click:Connect(function() pilihTab(t[1]) end)
    end
    local function judul(parent, order, teks, warna)
        return label(parent, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 16), Text = teks, TextSize = 11, TextColor3 = warna or Color3.fromRGB(125, 211, 252) })
    end
    local function catatan(parent, order, teks)
        return label(parent, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = teks, TextSize = 10, TextColor3 = C.redup })
    end

    -- ===== STATUS
    local hs = halaman.status
    local st = new("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.panel }, hs)
    round(st, 8); stroke(st)
    UI.status = label(st, { Size = UDim2.new(1, -16, 1, 0), Position = UDim2.new(0, 10, 0, 0), Text = "Memulai...", TextSize = 12, Font = Enum.Font.GothamMedium, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
    local stats = new("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1 }, hs)
    new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -4, 1, 0), CellPadding = UDim2.new(0, 6, 0, 0) }, stats)
    local function stat(j)
        local f = new("Frame", { BackgroundColor3 = C.panel }, stats); round(f, 8); stroke(f)
        label(f, { Size = UDim2.new(1, -12, 0, 12), Position = UDim2.new(0, 8, 0, 6), Text = j, TextSize = 9, TextColor3 = C.redup, Font = Enum.Font.GothamMedium })
        return label(f, { Size = UDim2.new(1, -12, 0, 18), Position = UDim2.new(0, 8, 0, 21), Text = "-", TextSize = 13, Font = Enum.Font.GothamBold })
    end
    UI.sPutaran, UI.sNotif, UI.sScan = stat("PUTARAN"), stat("NOTIF"), stat("SCAN")
    UI.akun = label(hs, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 14), TextSize = 11, TextColor3 = C.redup })
    UI.target = label(hs, { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 11, TextColor3 = C.teks })
    judul(hs, 5, "<b>TEMUAN TERAKHIR</b>", C.kuning)
    local tf = new("Frame", { LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.panel }, hs)
    round(tf, 8); stroke(tf)
    new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, tf)
    UI.temuan = label(tf, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = "<font color='#878fa0'>Belum ada temuan</font>", TextSize = 11, TextYAlignment = Enum.TextYAlignment.Top })
    local bar = new("Frame", { LayoutOrder = 7, Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1 }, hs)
    new("UIGridLayout", { CellSize = UDim2.new(0.5, -3, 1, 0), CellPadding = UDim2.new(0, 6, 0, 0) }, bar)
    local function btn(teks, warna)
        local b = new("TextButton", { BackgroundColor3 = warna, Text = teks, TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = true }, bar)
        round(b, 9)
        return b
    end
    UI.bTes = btn("🧪  Tes Notif", Color3.fromRGB(21, 128, 61))
    UI.bStop = btn("⏹  Stop", Color3.fromRGB(185, 28, 28))

    -- ===== TARGET (semua zona)
    local ht = halaman.target
    judul(ht, 1, "<b>TARGET · SEMUA ZONA</b>")
    catatan(ht, 2, "Tekan untuk ON/OFF. Dikabari di zona mana pun.")
    UI.grid = new("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, ht)
    new("UIGridLayout", { CellSize = UDim2.new(0.5, -3, 0, 34), CellPadding = UDim2.new(0, 6, 0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, UI.grid)
    judul(ht, 4, "<b>GIANT</b>")
    UI.rowG = new("Frame", { LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, ht)

    -- ===== ZONA
    local hz = halaman.zona
    judul(hz, 1, "<b>ZONA UJUNG</b>")
    catatan(hz, 2, "Atur berapa zona paling ujung yang dianggap \"zona ujung\" (exp paling besar).")
    UI.rowZ = new("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, hz)
    UI.bHanya = new("TextButton", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.panel, RichText = true, Text = "", TextSize = 12,
        Font = Enum.Font.GothamBold, TextColor3 = C.teks, AutoButtonColor = true }, hz)
    round(UI.bHanya, 8); stroke(UI.bHanya)
    judul(hz, 5, "<b>🎯 TARGET KHUSUS ZONA UJUNG</b>", Color3.fromRGB(251, 146, 60))
    catatan(hz, 6, "Hanya dikabari kalau muncul di zona ujung — cocok untuk Volcanic, Dark Matter, Frozen, Void, dll.")
    UI.gridU = new("Frame", { LayoutOrder = 7, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, hz)
    new("UIGridLayout", { CellSize = UDim2.new(0.5, -3, 0, 34), CellPadding = UDim2.new(0, 6, 0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, UI.gridU)

    pilihTab("status")

    -- drag (mouse & sentuh)
    local drag, mulai, awal
    head.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag, mulai, awal = true, i.Position, main.Position
            i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then drag = false end end)
        end
    end)
    UI.cSeret = UIS.InputChanged:Connect(function(i)   -- disimpan: diputus saat stop (dulu bocor tiap script diulang)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - mulai
            main.Position = UDim2.new(awal.X.Scale, awal.X.Offset + d.X, awal.Y.Scale, awal.Y.Offset + d.Y)
        end
    end)
    local kecil = false
    bMin.MouseButton1Click:Connect(function()
        kecil = not kecil
        tabs.Visible, isi.Visible = not kecil, not kecil
        main.Size = kecil and UDim2.new(0, W, 0, 44) or UDim2.new(0, W, 0, H)
        bMin.Text = kecil and "+" or "–"
    end)
end

local daftarTemuan = {}
local function setStatus(teks, warna)
    pcall(function() UI.status.Text = teks; UI.dot.BackgroundColor3 = warna or C.hijau end)
end
local function refreshInfo()
    pcall(function()
        UI.sPutaran.Text = tostring(STATE.putaran)
        UI.sNotif.Text = tostring(STATE.kirimTotal) .. (STATE.notif == "OK" and " <font color='#4ade80'>✓</font>" or (STATE.notif ~= "-" and " <font color='#ef4444'>✗</font>" or ""))
        UI.sScan.Text = STATE.terakhir or "-"
        UI.akun.Text = ("Akun <b>%s</b>  ·  Server %s"):format(LABEL, string.sub(game.JobId, 1, 8))
        UI.temuan.Text = #daftarTemuan > 0 and table.concat(daftarTemuan, "\n") or "<font color='#878fa0'>Belum ada temuan</font>"
    end)
end

----------------------------------------------------------------- kirim ke Discord
local FOTO   -- foto profil bot (nil = belum diambil, false = gagal)
local fotoAntre = false
local function ambilFoto()
    local t0 = os.clock()
    while fotoAntre and os.clock() - t0 < 6 do task.wait(0.1) end   -- pesan lain sedang mengambil fotonya
    if FOTO == nil then
        FOTO, fotoAntre = false, true
        pcall(function()
            for _ = 1, 3 do
                local r = req({ Url = "https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=" .. lp.UserId .. "&size=150x150&format=Png&isCircular=false", Method = "GET" })
                local d = Http:JSONDecode(r.Body).data[1]
                if d and d.state == "Completed" and d.imageUrl then FOTO = d.imageUrl; break end
                task.wait(1)
            end
        end)
        fotoAntre = false
    end
end
local function kirim(body)
    if not req then STATE.notif = "executor tidak dukung request"; return false end
    -- v3.8.0: profil pengirim = akun Roblox bot (nama + foto), jadi langsung kelihatan bot mana yang kirim
    if not string.find(string.lower(lp.Name), "discord", 1, true) then body.username = lp.Name end
    ambilFoto()
    if FOTO then body.avatar_url = FOTO end
    local isi = Http:JSONEncode(body)
    local ok, r, code
    -- v3.6.8: kartu temuan dicoba ulang kalau Discord menolak sementara (429, banyak bot kirim bersamaan) / server gagal
    for coba = 1, (body.embeds and 4 or 1) do
        ok, r = pcall(req, { Url = URL_NOTIF, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = isi })
        code = ok and r and tonumber(r.StatusCode or r.Status) or nil
        if code and code ~= 429 and code < 500 then break end
        if coba < 4 and body.embeds then
            local tunggu = 2 * coba
            if code == 429 then pcall(function() tunggu = tonumber(Http:JSONDecode(r.Body).retry_after) or tunggu end) end
            task.wait(math.clamp(tunggu, 1, 8) + math.random() * 2)
            if not STATE.run then break end
        end
    end
    STATE.notif = (code and code >= 200 and code < 300) and "OK" or ("gagal " .. tostring(code))
    refreshInfo()
    return STATE.notif == "OK"
end

local IKON
-- kartu info (aktif / masih jalan / dihentikan / tes). eng_info = server tidak menambahkan tag ke kartu ini
local function kirimInfo(judul, warna, baris)
    return kirim({ eng_info = 1, embeds = { { color = warna, description = ("## Username : ``%s``\n**%s**\n%s"):format(lp.Name, judul, baris),
        footer = { text = "ENG STORE • Chop a Tree and Grow an Egg", icon_url = IKON }, timestamp = DateTime.now():ToIsoDate() } } })
end
task.spawn(function()
    pcall(function()
        local r = req({ Url = "https://thumbnails.roblox.com/v1/games/icons?universeIds=" .. game.GameId .. "&size=150x150&format=Png", Method = "GET" })
        IKON = Http:JSONDecode(r.Body).data[1].imageUrl
    end)
end)


local function harga(n) return (Config and Config.formatCash and Config.formatCash(n)) or tostring(n) end

----------------------------------------------------------------- deteksi
local TEMUAN, sudah = {}, {}
-- v3.8.0: nama zona & XP buah untuk kartu (dibaca dari data game; kalau tidak ketemu, barisnya dilewati)
local okTrees, Trees = pcall(function() return require(RS.EggGame:WaitForChild("Trees", 10)) end)
local function namaZona(z)
    local ok, n = pcall(function() return Trees.Zones[z].Name end)
    return okTrees and ok and type(n) == "string" and n or nil
end
local function xpBuah(tree, z, parts, mut, giant)
    local ok, x = pcall(function()
        local f = tree:FindFirstChild("HangingFruit")
        local langsung = f and tonumber(f:GetAttribute("XP")) or tonumber(tree:GetAttribute("XP"))
        if langsung then return langsung end
        local dasar = tonumber(Config.Fruits[z].XP)
        local kali = tonumber(Config.fruitXPMultiplier(mut, giant))
        return dasar * kali
    end)
    return ok and tonumber(x) or nil
end

local function cekPohon(tree, zonaNo)
    if tree:GetAttribute("OnlyFor") ~= nil then return end   -- pohon pribadi tutorial: tidak terlihat pemain lain
    local diUjung = ujungAktif() and zonaNo ~= nil and zonaNo >= zonaMin()
    if HANYA_UJUNG and ujungAktif() and not diUjung then return end   -- mode "hanya zona ujung"
    local id    = tree:GetAttribute("TreeId")
    local mut   = tree:GetAttribute("Mutation")
    local giant = tonumber(tree:GetAttribute("Giant")) or 0
    if typeof(mut) ~= "string" then mut = "Normal" end
    local parts = (Config and Config.mutationParts and Config.mutationParts(mut)) or { mut }
    local kena = {}
    local lewatUjung = false
    for _, p in ipairs(parts) do
        if MUTASI[p] then table.insert(kena, p)
        elseif diUjung and MUTASI_UJUNG[p] then table.insert(kena, p); lewatUjung = true end
    end
    local besar = GIANT_ON and giant >= GIANT_MIN
    if #kena == 0 and not besar then return end
    if not tree:FindFirstChild("HangingFruit") then return end
    local kunci = mut .. "|" .. giant
    if id and sudah[id] and sudah[id][1] == kunci then return end
    if id then sudah[id] = { kunci, os.time() } end

    local buah = tostring(tree:GetAttribute("Fruit") or tree.Name)
    local hargaBuah = tree.HangingFruit:GetAttribute("Price")
    local kali = 0
    for _, p in ipairs(kena) do local m = Config and Config.mutation and Config.mutation(p); kali = math.max(kali, m and m.PriceMultiplier or 0) end
    local nama = table.concat(kena, " + ")
    if besar then nama = (nama ~= "" and (nama .. " · ") or "") .. "Giant +" .. giant .. "%" end
    local t = { buah = buah, zona = zonaNo, xp = xpBuah(tree, zonaNo, parts, mut, giant), kena = kena, giant = besar and giant or 0, harga = hargaBuah, kali = kali,
        nama = nama .. (lewatUjung and " 🎯" or ""), utama = kena[1] or "Giant", ujung = lewatUjung }
    table.insert(TEMUAN, t)
    table.insert(daftarTemuan, 1, ("%s <b>%s</b> %s · Z%d · <font color='#878fa0'>%s</font>"):format(EMOJI[t.utama], nama, buah, zonaNo, jamWIB("%H:%M")))
    while #daftarTemuan > 5 do table.remove(daftarTemuan) end
end

local function sisaReset()
    local ok, det = pcall(function()
        local tt = lp.PlayerGui:FindFirstChild("TreeTimer")
        if not tt then return nil end
        for _, d in ipairs(tt:GetDescendants()) do
            if d:IsA("TextLabel") and d.Visible then
                local m, s = string.match(d.Text, "(%d+):(%d%d)")
                if m then return tonumber(m) * 60 + tonumber(s) end
            end
        end
    end)
    return ok and det or nil
end

-- Banyak akun bot di 1 PC: folder executor dipakai bersama, jadi dipakai sebagai "papan klaim".
-- Per server Roblox hanya 1 akun (yang klaim duluan & masih di server itu) yang mengirim notif → tidak dobel,
-- tanpa perlu menulis daftar AKUN_BOT.
local FILE_KLAIM = "ENG_chop_klaim.json"
local function klaimServer()
    if not (readfile and writefile and isfile) then return true end
    local d = {}
    pcall(function() if isfile(FILE_KLAIM) then d = Http:JSONDecode(readfile(FILE_KLAIM)) end end)
    if type(d) ~= "table" then d = {} end
    local now = os.time()
    for job, v in pairs(d) do
        if type(v) ~= "table" or now - (tonumber(v.t) or 0) > 90 then d[job] = nil end
    end
    local k = d[game.JobId]
    if k and k.u ~= lp.UserId and Players:GetPlayerByUserId(k.u) then return false end
    d[game.JobId] = { u = lp.UserId, t = now }
    pcall(writefile, FILE_KLAIM, Http:JSONEncode(d))
    return true
end
task.spawn(function()
    while STATE.run do pcall(klaimServer); task.wait(30) end
end)

local function sayaPengirim()
    if not klaimServer() then return false end
    for _, nama in ipairs(AKUN_BOT) do
        local p = Players:FindFirstChild(nama)
        if p and p ~= lp and p.UserId < lp.UserId then return false end
    end
    return true
end

local sedangKirim = false
local kirimKartu0
-- pembungkus: kalau pembuatan kartu error, sedangKirim tetap dilepas (dulu bisa nyangkut true → notif berhenti total)
local function kirimKartu(cepat)
    if #TEMUAN == 0 or sedangKirim then return end
    sedangKirim = true
    local ok, e = pcall(kirimKartu0, cepat)
    sedangKirim = false
    if not ok then warn("[ENG notif] kirimKartu: " .. tostring(e)) end
end
kirimKartu0 = function(cepat)
    local daftar = TEMUAN
    TEMUAN = {}
    if not sayaPengirim() then sedangKirim = false; return end
    local join = ("https://www.roblox.com/games/start?placeId=%d&gameInstanceId=%s"):format(game.PlaceId, game.JobId)
    -- v3.7.2: bot di private server → tombol JOIN memakai link private server dari config (ID server biasa tidak bisa dipakai masuk)
    --   LINK_PS = "https://www.roblox.com/share?code=...&type=Server"          semua bot di private server yang sama
    --   LINK_PS = { akunbot1 = "https://...", akunbot2 = "https://..." }        tiap akun beda private server (SEMUA = "..." untuk sisanya)
    local function linkPS(akun)
        local l = CFG.LINK_PS
        if type(l) == "table" then
            local pas, umum
            for nama, url in pairs(l) do
                local n = tostring(nama):lower()
                if n == akun:lower() then pas = url elseif n == "semua" then umum = url end
            end
            l = pas or umum
        end
        l = type(l) == "string" and l:match("^%s*(.-)%s*$") or ""
        return l:match("^https://www%.roblox%.com/[%w%-%._~/%?=&%%]+$")
    end
    local diPS = game.PrivateServerId ~= "" and game.PrivateServerOwnerId ~= 0
    if diPS then join = linkPS(lp.Name) or join end
    local catatanPS = (diPS and not linkPS(lp.Name)) and "\n-# 🔒 Bot di private server, tapi LINK_PS belum diisi / salah: tombol JOIN tidak bisa dipakai" or ""
    local sisa = sisaReset()
    local hilang = sisa and ("<t:%d:R>"):format(os.time() + sisa) or "beberapa menit"
    table.sort(daftar, function(a, b) return (a.kali * 1000 + a.giant) > (b.kali * 1000 + b.giant) end)
    local t = daftar[1]
    local function xpTeks(n) return (Config.formatXP and Config.formatXP(n)) or (Config.formatNumber and Config.formatNumber(n)) or tostring(n) end
    local embed = {
        color = WARNA[t.utama] or 0xFFFFFF,
        footer = { text = "ENG STORE • Chop a Tree and Grow an Egg", icon_url = IKON },
        timestamp = DateTime.now():ToIsoDate(),
    }
    -- judul besar "👑 DIVINE — Iron Pinecone" di tiap temuan supaya pembeli langsung paham
    local isi = {}
    for i, x in ipairs(daftar) do
        if i > 10 then table.insert(isi, ("…dan %d lainnya"):format(#daftar - 10)); break end
        local nz = namaZona(x.zona)
        table.insert(isi, ("%s %s %s — %s\n📍 **Zona %d**%s\n💰 Harga: **%s**%s"):format(#daftar == 1 and "##" or "###", EMOJI[x.utama], x.nama:upper(), x.buah,
            x.zona, nz and (" • " .. nz) or "", x.harga and harga(x.harga) or "-", x.xp and (" • XP: " .. tostring(xpTeks(x.xp))) or ""))
    end
    local tag = PING
    for _, x in ipairs(daftar) do
        local vip = x.giant >= VIP_GIANT
        for _, p in ipairs(x.kena) do if VIP_MUTASI[p] then vip = true end end
        if vip and PING_VIP ~= "" then tag = (tag ~= "" and (tag .. " ") or "") .. PING_VIP; break end
    end
    embed.description = ("## Username : ``%s``\n**[Masuk ke server ini](%s)**\n👥 Pemain **%d/%d** • ⏱️ Pohon reset %s\n🔎 Total temuan **%d**"):format(
        lp.Name, join, #Players:GetPlayers(), Players.MaxPlayers, hilang, STATE.kirimTotal + 1) .. catatanPS .. "\n" .. string.rep("─", 22) .. "\n" .. table.concat(isi, "\n")
    local ringkas = (#daftar == 1) and ("%s %s %s · Zona %d"):format(EMOJI[t.utama], t.nama, t.buah, t.zona)
        or ("%s %d buah langka"):format(EMOJI[t.utama], #daftar)
    if kirim({ content = ringkas .. (tag ~= "" and (" " .. tag) or ""), embeds = { embed }, allowed_mentions = { parse = { "users", "roles" } } }) then STATE.kirimTotal += 1 end
    refreshInfo()
    sedangKirim = false
end

-- minta zona dimuat TANPA menunggu (RequestStreamAroundAsync kadang menggantung → penyebab scan macet)
local function muatZona(i, batas)
    local z = TreeZones and TreeZones:FindFirstChild("Zone" .. i)
    if not z or not z:FindFirstChild("Trees") then return nil end
    if #z.Trees:GetChildren() == 0 then
        task.spawn(function() pcall(function() lp:RequestStreamAroundAsync(Vector3.new(PUSAT[i] or (136 + (i - 1) * 56.8), 0, 0), 8) end) end)
        local t0 = os.clock()
        repeat task.wait(0.15) until not STATE.run or #z.Trees:GetChildren() > 0 or os.clock() - t0 > (batas or 3)
    end
    return z
end
local function scanZona(i, batas)
    local z = muatZona(i, batas)
    if not z then return end
    for _, tree in ipairs(z.Trees:GetChildren()) do
        if tree:GetAttribute("State") ~= "Fallen" then pcall(cekPohon, tree, i) end
    end
end

----------------------------------------------------------------- JALUR INSTAN: pengumuman server "A ... appeared in the ...!"
local conns = {}
local function zonaDariTeks(teks)
    local cocok, panjang = nil, 0
    for _, z in ipairs(TreeZones:GetChildren()) do
        local f = z:GetAttribute("Fruit")
        if typeof(f) == "string" and #f > panjang and string.find(string.lower(teks), string.lower(f), 1, true) then
            cocok, panjang = tonumber(z:GetAttribute("Zone")) or tonumber(string.match(z.Name, "%d+")), #f
        end
    end
    return cocok
end
-- v3.9.0: pengumuman yang bukan target diabaikan TANPA memuat zonanya (dulu tiap pengumuman = satu zona dimuat)
local function pengumumanTarget(polos, zn)
    local t = string.lower(polos)
    local g = tonumber(string.match(t, "giant%s*%+?(%d+)%%"))
    if GIANT_ON and g and g >= GIANT_MIN then return true end
    for m, on in pairs(MUTASI) do if on and string.find(t, string.lower(m), 1, true) then return true end end
    if ujungAktif() and (zn == nil or zn >= zonaMin()) then
        for m, on in pairs(MUTASI_UJUNG) do if on and string.find(t, string.lower(m), 1, true) then return true end end
    end
    return false
end
local function onPengumuman(teks)
    if typeof(teks) ~= "string" or not STATE.run then return end
    local polos = string.gsub(teks, "<[^>]->", "")
    if not string.find(string.lower(polos), "appeared", 1, true) then return end
    task.spawn(function()
        local zn = zonaDariTeks(polos)
        if not pengumumanTarget(polos, zn) then return end
        if zn then
            if zn >= zonaAwalScan() then scanZona(zn, 4) end   -- mode hanya zona ujung: zona depan diabaikan
        else
            for i = zonaAwalScan(), jumlahZona() do   -- zona tak dikenal: cek zona yang sudah termuat saja (tanpa memuat paksa = tanpa lag)
                local z = TreeZones:FindFirstChild("Zone" .. i)
                if z and z:FindFirstChild("Trees") and #z.Trees:GetChildren() > 0 then scanZona(i, 0) end
            end
        end
        kirimKartu(true)
    end)
end
pcall(function()
    local rem = RS:WaitForChild("EggGame", 20):WaitForChild("Remotes", 20):WaitForChild("Announce", 20)
    if rem then table.insert(conns, rem.OnClientEvent:Connect(onPengumuman)) end
end)

----------------------------------------------------------------- mode hemat (bot AFK di cloud phone)
-- layar 3D mati + FPS 15 + grafik minimum + suara mati → HP/cloudphone ringan, tidak panas, jarang crash.
-- Bot tetap MEMBACA pohon & mengirim notif (data game tetap masuk walau layar 3D mati).
-- Matikan: getgenv().ENG_CHOP_CFG = { HEMAT = false }   ·   layar 3D tetap nyala: { LAYAR3D = true }   ·   FPS lain: { FPS = 20 }
local HEMAT = CFG.HEMAT ~= false
if HEMAT then
    pcall(function() if setfpscap then setfpscap(tonumber(CFG.FPS) or 10) end end)
    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)
    pcall(function()
        local L = game:GetService("Lighting")
        L.GlobalShadows = false
        for _, e in ipairs(L:GetChildren()) do if e:IsA("PostEffect") or e:IsA("Atmosphere") then pcall(function() e.Enabled = false end) end end
    end)
    pcall(function() workspace.Terrain.Decoration = false end)
    pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = 0 end)
    if CFG.LAYAR3D ~= true then
        pcall(function() game:GetService("RunService"):Set3dRenderingEnabled(false) end)
        -- v3.9.0: layar 3D toh mati → tekstur & efek dilepas dari memori (±130 MB per tab), GUI game disembunyikan.
        -- Dicicil sedikit demi sedikit supaya tidak bikin macet; diulang tiap 5 menit untuk benda yang baru dimuat.
        -- Tampilan kembali normal setelah masuk ulang ke game. Matikan: { RINGAN = false }
        if CFG.RINGAN ~= false then
            local function lepas(d)
                if d:IsA("Decal") then if d.Texture ~= "" then d.Texture = "" end          -- termasuk Texture
                elseif d:IsA("MeshPart") then if d.TextureID ~= "" then d.TextureID = "" end
                elseif d:IsA("SpecialMesh") then if d.TextureId ~= "" then d.TextureId = "" end
                elseif d:IsA("SurfaceAppearance") then d:Destroy()
                elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") then if d.Enabled then d.Enabled = false end
                elseif d:IsA("Sound") then if d.Playing then d:Stop() end end
            end
            task.spawn(function()
                task.wait(12)
                while STATE.run do
                    for i, d in ipairs(workspace:GetDescendants()) do
                        pcall(lepas, d)
                        if i % 300 == 0 then task.wait(0.1); if not STATE.run then return end end
                    end
                    for _ = 1, 30 do if not STATE.run then return end task.wait(10) end
                end
            end)
            STATE.guiMati = {}
            task.delay(6, function()
                if not STATE.run then return end
                pcall(function()
                    for _, g in ipairs(lp.PlayerGui:GetChildren()) do
                        if g:IsA("ScreenGui") and g.Enabled and g ~= UI.sg then g.Enabled = false; table.insert(STATE.guiMati, g) end
                    end
                end)
            end)
        end
    end
end

----------------------------------------------------------------- anti AFK + auto rejoin
do
    local VU = game:GetService("VirtualUser")
    table.insert(conns, lp.Idled:Connect(function()
        pcall(function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end)
    end))
    -- lompat sesekali (jeda acak 2-5 menit) supaya cloud phone (Redfinger) tetap dianggap aktif.
    -- Hanya lompat di tempat seperti tekan spasi: tidak pindah posisi, tidak teleport.
    local LOMPAT_MIN, LOMPAT_MAX = tonumber(CFG.LOMPAT_MIN) or 120, tonumber(CFG.LOMPAT_MAX) or 300
    task.spawn(function()
        while STATE.run do
            task.wait(math.random(LOMPAT_MIN, LOMPAT_MAX))
            if not STATE.run then break end
            pcall(function()
                local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 and hum.FloorMaterial ~= Enum.Material.Air then
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                end
            end)
        end
    end)
    local TS, GS = game:GetService("TeleportService"), game:GetService("GuiService")
    local sedangRejoin, initGagal = false, false
    local JOB = game.JobId
    local function kodeError() local ok, kode = pcall(function() return GS:GetErrorCode() end); return ok and tostring(kode) or "" end
    -- benar-benar terputus? (bukan sekadar pesan error biasa dari game)
    local function benarTerputus()
        local k = kodeError()
        return k:find("Disconnect") ~= nil or k:find("Timeout") ~= nil or k:find("ServerShutdown") ~= nil
            or k:find("ConnectionLost") ~= nil or k:find("Kick") ~= nil
    end
    -- v3.9.1: terus mencoba sampai berhasil. Dulu berhenti selamanya kalau teleport diam tanpa pesan gagal
    -- atau pesan gagalnya terlambat. Jeda makin lama (maks 5 menit) + acak supaya banyak bot tidak masuk bersamaan.
    local function masukLagi(alasan)
        if not STATE.run or sedangRejoin then return end
        sedangRejoin, STATE.putus = true, true
        local diPS = false
        pcall(function() diPS = game.PrivateServerId ~= "" end)
        local tutup = kodeError():find("ServerShutdown") ~= nil      -- server ditutup (mis. update game): server lama sudah tidak ada
        task.spawn(function()
            kirim({ content = ("⚠️ Notifier **%s** terputus (%s) — masuk lagi ke %s..."):format(LABEL, alasan, diPS and "PRIVATE SERVER yang sama" or (tutup and "server baru" or "server yang sama")) })
        end)
        task.spawn(function()
            local n = 0
            task.wait(5 + math.random() * 5)
            while STATE.run do
                n += 1
                initGagal = false
                if n > 1 then pcall(function() TS:TeleportCancel() end) end
                pcall(function() GS:ClearError() end)
                -- PS: JANGAN pindah ke server publik, kecuali pembeli mengizinkan lewat { PS_KE_PUBLIK = true }
                local sama
                if diPS then sama = not (CFG.PS_KE_PUBLIK == true and n > 5) else sama = n <= 2 and not tutup end
                local ok = pcall(function()
                    if sama then TS:TeleportToPlaceInstance(game.PlaceId, JOB, lp) else TS:Teleport(game.PlaceId, lp) end
                end)
                STATE.cobaMasuk = n
                pcall(setStatus, ("Terputus — mencoba masuk lagi (%d)…"):format(n), C.kuning)
                local t0 = os.clock()
                while ok and STATE.run and not initGagal and os.clock() - t0 < 45 do task.wait(0.5) end
                if not STATE.run then return end
                if n == 5 then
                    task.spawn(kirim, { content = (diPS
                        and "🚨 Notifier **%s** belum bisa masuk lagi ke PRIVATE SERVER (%d kali) — kemungkinan PS di-restart (mis. update game). Bot tetap mencoba. Kalau belum aktif juga, masukkan manual lewat link PS."
                        or "🚨 Notifier **%s** belum bisa masuk lagi (%d kali). Bot tetap mencoba. Kalau belum aktif juga, buka ulang Roblox di HP/cloud phone itu."):format(LABEL, n)
                        .. (PING ~= "" and (" " .. PING) or "") })
                end
                local jeda = math.min(300, 5 * 2 ^ math.min(n, 6)) + math.random(0, 10)
                local t1 = os.clock()
                while STATE.run and os.clock() - t1 < jeda do task.wait(0.5) end
            end
        end)
    end
    table.insert(conns, TS.TeleportInitFailed:Connect(function(p)
        if p == lp then initGagal = true end
    end))
    table.insert(conns, GS.ErrorMessageChanged:Connect(function(msg)
        if not STATE.run or not msg or msg == "" then return end
        task.wait(1)
        if benarTerputus() then masukLagi("koneksi") end
    end))
    pcall(function()
        local NC = game:GetService("NetworkClient")
        table.insert(conns, NC.ChildRemoved:Connect(function() task.wait(2); masukLagi("koneksi hilang") end))
    end)
    local q = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if q then
        local cfgStr = ""
        pcall(function() cfgStr = "getgenv().ENG_CHOP_CFG=game:GetService('HttpService'):JSONDecode([==[" .. Http:JSONEncode(CFG) .. "]==]);" end)
        pcall(function() local hapus = clear_teleport_queue or clearteleportqueue; if hapus then hapus() end end)
        -- script yang pernah dijalankan berkali-kali punya banyak antrean → hanya yang terakhir yang jalan; unduhan gagal dicoba lagi
        pcall(q, cfgStr .. 'local t={};getgenv().ENG_CHOP_ANTRE=t;if not game:IsLoaded() then game.Loaded:Wait() end;task.wait(2);'
            .. 'for i=1,8 do if getgenv().ENG_CHOP_ANTRE~=t then break end;local ok,s=pcall(function() return game:HttpGet("' .. URL_SCRIPT .. '?v="..os.time()) end);'
            .. 'local f=ok and loadstring(s);if f then f();break end;task.wait(10*i) end')
    end
end

-- v3.8.0: tanda hidup tiap menit ke server ENG STORE. Kalau berhenti ±4 menit (crash, keluar game, internet putus),
-- server mengirim notif 🔴 OFFLINE ke channel yang sama. Dihentikan sengaja = tidak dianggap offline.
local function memoriMB()
    local ok, m = pcall(function() return math.floor(game:GetService("Stats"):GetTotalMemoryUsageMb()) end)
    return ok and m or nil
end
local function detak(berhenti)
    if not req then return end
    if not berhenti then ambilFoto() end
    pcall(req, { Url = URL_NOTIF, Method = "POST", Headers = { ["Content-Type"] = "application/json" },
        Body = Http:JSONEncode({ detak = 1, akun = lp.Name, sid = STATE.sid, ping = PING, foto = FOTO or nil, mem = memoriMB(), stop = berhenti or nil }) })
end
STATE.sid = Http:GenerateGUID(false)
if CFG.OFFLINE ~= false then
    task.spawn(function()
        while STATE.run do
            if not STATE.putus then detak() end       -- terputus dari game = jangan dianggap hidup (dulu tab "Koneksi Terputus" terlihat online)
            for _ = 1, 60 do if not STATE.run then break end task.wait(1) end
        end
    end)
end

STATE.stop = function()
    if STATE.run and CFG.OFFLINE ~= false then task.spawn(detak, true) end
    STATE.run = false
    if HEMAT then
        pcall(function() game:GetService("RunService"):Set3dRenderingEnabled(true) end)
        pcall(function() if setfpscap then setfpscap(60) end end)
        for _, g in ipairs(STATE.guiMati or {}) do pcall(function() g.Enabled = true end) end
    end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() UI.cSeret:Disconnect() end)
    pcall(function() UI.sg:Destroy() end)
    pcall(function() if getgenv and getgenv().ENG_CHOP_STOP == STATE.stop then getgenv().ENG_CHOP_STOP = nil end end)
end
pcall(function() if getgenv then getgenv().ENG_CHOP_STOP = STATE.stop end end)
UI.bStop.MouseButton1Click:Connect(function()
    kirimInfo("⏹️ Notifier dihentikan manual", 0x94A3B8, "Bot ini tidak memantau lagi sampai script dijalankan ulang.")
    STATE.stop()
end)
UI.bTes.MouseButton1Click:Connect(function()
    UI.bTes.Text = "Mengirim..."
    local ok = kirimInfo("🧪 Tes notif: koneksi OK", 0x60A5FA, ("👥 Pemain **%d/%d**"):format(#Players:GetPlayers(), Players.MaxPlayers))
    UI.bTes.Text = ok and "✓  Terkirim" or "✗  Gagal"
    task.delay(2, function() pcall(function() UI.bTes.Text = "🧪  Tes Notif" end) end)
end)

----------------------------------------------------------------- tombol mutasi + giant + zona
local gambarRingkas = function() end
pcall(function()
    local daftar = {}
    for _, m in ipairs(Config.Mutations or {}) do
        if m.Name ~= "Normal" and ((m.Chance or 0) > 0 or m.Announce or m.Limited or istimewa(m)) then table.insert(daftar, m) end
    end
    table.sort(daftar, function(a, b) return (a.Chance or 0) < (b.Chance or 0) end)
    local function buatGrid(grid, tabel, aksenUjung)
        for i, m in ipairs(daftar) do
            local b = new("TextButton", { LayoutOrder = i, AutoButtonColor = true, RichText = true, Font = Enum.Font.GothamBold, TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, grid)
            round(b, 8)
            new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 4) }, b)
            local sk = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 1 }, b)
            local function gambar()
                local on = tabel[m.Name] == true
                local w = aksenUjung and Color3.fromRGB(234, 88, 12) or rgb(WARNA[m.Name] or 0x22C55E)
                b.BackgroundColor3 = on and w:Lerp(Color3.new(0, 0, 0), 0.4) or C.panel
                sk.Color = on and w or C.garis
                b.TextColor3 = on and Color3.new(1, 1, 1) or C.redup
                b.Text = ("%s %s  <font size='9' color='%s'>%s</font>"):format(EMOJI[m.Name], m.Name, on and "#e5e7eb" or "#6b7280",
                    ((m.Chance or 0) > 0 and pct(m.Chance) or "event"))
            end
            gambar()
            b.MouseButton1Click:Connect(function() tabel[m.Name] = not tabel[m.Name] or nil; gambar(); simpanSetting(); gambarRingkas() end)
        end
    end
    buatGrid(UI.grid, MUTASI, false)
    buatGrid(UI.gridU, MUTASI_UJUNG, true)

    -- baris kontrol: [tombol utama 40%] [−] [label] [+]
    local function baris(row)
        local function k(xs, xo, ws, wo, teks)
            local b = new("TextButton", { Position = UDim2.new(xs, xo, 0, 0), Size = UDim2.new(ws, wo, 1, 0), BackgroundColor3 = C.panel, RichText = true,
                Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.teks, Text = teks, AutoButtonColor = true }, row)
            round(b, 8); stroke(b)
            return b
        end
        return k(0, 0, 0.42, -4, ""), k(0.42, 0, 0, 34, "−"), k(0.42, 38, 0.58, -76, ""), k(1, -34, 0, 34, "+")
    end

    local GZ = Config.Giant or {}
    local bOn, bMin, lblG, bPls = baris(UI.rowG); lblG.AutoButtonColor = false
    local function peluang(p) return (GZ.Chance or 0.03) / ((GZ.RarerPer100 or 2.1) ^ ((p - (GZ.MinPercent or 100)) / 100)) end
    local function gambarG()
        bOn.BackgroundColor3 = GIANT_ON and rgb(WARNA.Giant):Lerp(Color3.new(0, 0, 0), 0.35) or C.panel
        bOn.TextColor3 = GIANT_ON and Color3.new(1, 1, 1) or C.redup
        bOn.Text = "🍈 Giant " .. (GIANT_ON and "ON" or "OFF")
        lblG.Text = ("≥%d%%  <font size='9' color='#878fa0'>~%s</font>"):format(GIANT_MIN, pct(peluang(GIANT_MIN)))
    end
    gambarG()
    local minP, maxP = GZ.MinPercent or 100, GZ.MaxPercent or 1000
    bOn.MouseButton1Click:Connect(function() GIANT_ON = not GIANT_ON; gambarG(); simpanSetting(); gambarRingkas() end)
    bMin.MouseButton1Click:Connect(function() GIANT_MIN = math.max(minP, GIANT_MIN - 100); gambarG(); simpanSetting(); gambarRingkas() end)
    bPls.MouseButton1Click:Connect(function() GIANT_MIN = math.min(maxP, GIANT_MIN + 100); gambarG(); simpanSetting(); gambarRingkas() end)

    local zOn, zMin, lblZ, zPls = baris(UI.rowZ); lblZ.AutoButtonColor = false
    local function gambarZ()
        local on = ZONA_UJUNG > 0
        zOn.BackgroundColor3 = on and Color3.fromRGB(154, 52, 18) or C.panel
        zOn.TextColor3 = on and Color3.new(1, 1, 1) or C.redup
        zOn.Text = on and "📍 Ujung ON" or "📍 Ujung OFF"
        lblZ.Text = on and ("%d zona <font size='9' color='#fdba74'>Z%d–%d</font>"):format(ZONA_UJUNG, zonaMin(), jumlahZona())
            or ("<font color='#878fa0'>semua %d zona</font>"):format(jumlahZona())
        UI.bHanya.BackgroundColor3 = (HANYA_UJUNG and on) and Color3.fromRGB(154, 52, 18) or C.panel
        UI.bHanya.TextColor3 = on and C.teks or C.redup
        UI.bHanya.Text = HANYA_UJUNG and "✅ Hanya pantau zona ujung (zona depan diabaikan)" or "⬜ Hanya pantau zona ujung (zona depan diabaikan)"
    end
    gambarZ()
    local function ubahZ(v) ZONA_UJUNG = math.clamp(v, 0, math.max(1, jumlahZona() - 1)); gambarZ(); simpanSetting(); gambarRingkas() end
    zOn.MouseButton1Click:Connect(function() ubahZ(ZONA_UJUNG > 0 and 0 or 3) end)
    zMin.MouseButton1Click:Connect(function() if ZONA_UJUNG > 1 then ubahZ(ZONA_UJUNG - 1) end end)
    zPls.MouseButton1Click:Connect(function() if ZONA_UJUNG > 0 then ubahZ(ZONA_UJUNG + 1) else ubahZ(3) end end)
    UI.bHanya.MouseButton1Click:Connect(function() HANYA_UJUNG = not HANYA_UJUNG; gambarZ(); simpanSetting(); gambarRingkas() end)

    gambarRingkas = function()
        pcall(function()
            local a, u = {}, {}
            for _, m in ipairs(daftar) do
                if MUTASI[m.Name] then table.insert(a, EMOJI[m.Name] .. " " .. m.Name) end
                if MUTASI_UJUNG[m.Name] then table.insert(u, EMOJI[m.Name] .. " " .. m.Name) end
            end
            if GIANT_ON then table.insert(a, ("🍈 Giant ≥%d%%"):format(GIANT_MIN)) end
            local t = "<b>🎯 Target:</b> " .. (#a > 0 and table.concat(a, ", ") or "<font color='#878fa0'>belum ada</font>")
            if ujungAktif() then
                t ..= ("\n<b><font color='#fb923c'>📍 Zona ujung %d–%d:</font></b> "):format(zonaMin(), jumlahZona())
                    .. (#u > 0 and table.concat(u, ", ") or "<font color='#878fa0'>belum ada target khusus</font>")
                    .. (HANYA_UJUNG and " <font color='#878fa0'>(zona depan diabaikan)</font>" or "")
            end
            UI.target.Text = t
        end)
    end
    gambarRingkas()
end)

----------------------------------------------------------------- mulai
refreshInfo()
if not okCfg or not TreeZones then
    setStatus("Bukan game Chop a Tree / gagal memuat", C.merah)
    return
end

kirimInfo("✅ Notifier aktif", 0x22C55E, ("📍 Memantau **%s**\n👥 Pemain **%d/%d** • 🔖 v%s"):format(teksZona(), #Players:GetPlayers(), Players.MaxPlayers, VERSI))

task.spawn(function()
    while STATE.run and LAPOR_JAM > 0 do
        for _ = 1, LAPOR_JAM * 360 do if not STATE.run then return end; task.wait(10) end
        kirimInfo("💚 Notifier masih jalan", 0x22C55E, ("🔁 Putaran **%d** • 🔎 Total temuan **%d**\n👥 Pemain **%d/%d**"):format(STATE.putaran, STATE.kirimTotal, #Players:GetPlayers(), Players.MaxPlayers))
    end
end)

-- JALUR LANGSUNG: pohon baru yang muncul di zona yang sudah termuat dicek saat itu juga (tanpa menunggu putaran)
local antriKirim = false
local function jadwalKirim()
    if antriKirim then return end
    antriKirim = true
    task.delay(1.5, function() antriKirim = false; if STATE.run then pcall(kirimKartu, true) end end)
end
local function zonaDari(obj)
    local z = obj and obj.Parent and obj.Parent.Parent
    return z and (tonumber(z:GetAttribute("Zone")) or tonumber(string.match(z.Name, "%d+")))
end
pcall(function()
    table.insert(conns, TreeZones.DescendantAdded:Connect(function(d)
        if not STATE.run or not d.Parent or d.Parent.Name ~= "Trees" then return end
        task.delay(0.4, function()   -- beri waktu atribut pohon terisi
            if not STATE.run or not d.Parent then return end
            local zn = zonaDari(d)
            if zn and d:GetAttribute("State") ~= "Fallen" and pcall(cekPohon, d, zn) then jadwalKirim() end
        end)
    end))
end)

-- satu putaran = baca semua zona yang SUDAH termuat (sangat ringan, ±1 ms).
-- Memuat zona jauh itu berat (game freeze ±0,7 detik tiap zona), jadi dilakukan HANYA SATU zona sekali waktu,
-- bergiliran dengan jeda: cepat saat baru masuk (banyak zona belum termuat), lalu santai setelah sebagian besar termuat.
-- Pohon dari zona yang baru termuat otomatis dicek lewat jalur langsung (DescendantAdded).
local STREAM_JEDA = tonumber(CFG.STREAM_JEDA) or 120   -- 30→120 dtk: bot AFK tidak memuat semua zona terus-menerus (memori RF)
-- Mutasi yang DIUMUMKAN server (Divine, Astral, Glitched, Void, Dark Matter, Rainbow, Giant ≥800%) sudah tertangkap
-- instan dari pengumuman, di zona mana pun. Muat paksa zona jauh (yang bikin lag) hanya perlu kalau ada target
-- yang TIDAK diumumkan, mis. Diamond/Frozen/Gold atau Giant di bawah 800%.
local function perluMuatPaksa()
    if GIANT_ON and GIANT_MIN < 800 then return true end
    for m, on in pairs(MUTASI) do
        if on then
            if not (Config and Config.mutation) then return true end
            local info = Config.mutation(m)
            -- mutasi khusus event (Aurora, Jolly, Candy Cane, …) tidak memaksa muat zona jauh: tetap dicek di zona yang termuat
            if info and not info.Announce and (info.Chance or 0) > 0 then return true end
        end
    end
    return false
end
local streamTerakhir, giliran = os.clock(), 0   -- zona jauh pertama baru dimuat setelah STREAM_JEDA (start lebih ringan)
local function scanSemua(gen)
    local nz = jumlahZona()
    local belum = {}
    for i = zonaAwalScan(), nz do
        if not STATE.run or STATE.gen ~= gen then return end
        local z = TreeZones and TreeZones:FindFirstChild("Zone" .. i)
        if z and z:FindFirstChild("Trees") and #z.Trees:GetChildren() > 0 then
            for _, tree in ipairs(z.Trees:GetChildren()) do
                if tree:GetAttribute("State") ~= "Fallen" then pcall(cekPohon, tree, i) end
            end
        else
            table.insert(belum, i)
        end
        if i % 5 == 0 then task.wait() end   -- sebar ke beberapa frame
        STATE.zona, STATE.detak = i, os.clock()
    end
    local perluSemua = perluMuatPaksa()
    if not perluSemua then                        -- target khusus ujung yang tidak diumumkan → cukup muat zona ujung saja
        local adaUjung = false
        for m, on in pairs(MUTASI_UJUNG) do
            local info = on and Config and Config.mutation and Config.mutation(m)
            if on and not (info and info.Announce) then adaUjung = true end
        end
        if adaUjung and ujungAktif() then
            local b2 = {} for _, z in ipairs(belum) do if z >= zonaMin() then table.insert(b2, z) end end
            belum, perluSemua = b2, #b2 > 0
        end
    end
    if #belum > 0 and perluSemua and os.clock() - streamTerakhir >= STREAM_JEDA then
        streamTerakhir = os.clock()
        giliran = giliran % #belum + 1
        local i = belum[giliran]
        task.spawn(function() pcall(function() lp:RequestStreamAroundAsync(Vector3.new(PUSAT[i] or (136 + (i - 1) * 56.8), 0, 0), 8) end) end)
    end
    return nz, #belum
end

local function loopScan(gen)
    while STATE.run and STATE.gen == gen do
        STATE.putaran += 1
        local t0 = os.clock()
        local ok, nz, gagal = pcall(scanSemua, gen)
        if not ok then warn("[ENG notif] scan: " .. tostring(nz)) end
        if not STATE.run or STATE.gen ~= gen then return end
        pcall(kirimKartu, false)
        for id, v in pairs(sudah) do if os.time() - v[2] > 3 * 3600 then sudah[id] = nil end end
        STATE.terakhir = jamWIB("%H:%M:%S")
        setStatus(("Memantau · %s · %.1f dtk/putaran"):format(teksZona(), os.clock() - t0)
            .. ((tonumber(gagal) or 0) > 0 and (" · %d zona dimuat bergiliran"):format(gagal) or ""), C.hijau)
        refreshInfo()
        STATE.detak = os.clock()
        task.wait(5)   -- jeda antar putaran; pohon baru di zona termuat tetap terdeteksi langsung lewat jalur langsung
    end
end

-- penjaga: kalau scan tidak bergerak > 45 detik, mulai ulang loop
STATE.gen = 1
STATE.detak = os.clock() + 8
task.delay(8, loopScan, 1)   -- beri game 8 dtk tenang dulu setelah script dijalankan
task.spawn(function()
    while STATE.run do
        task.wait(10)
        if STATE.run and os.clock() - STATE.detak > 45 then
            setStatus("Scan tersendat — memulai ulang…", C.kuning)
            STATE.gen += 1
            STATE.detak = os.clock()
            task.spawn(loopScan, STATE.gen)
        end
    end
end)
