--[[ ENG STORE · Mutation Hunter (Chop a Tree and Grow an Egg)
     Scan buah mutasi di server ini + hop ke server lain (lama & sepi). TANPA auto farm, TANPA Discord:
     temuan ditampilkan di layar & ditandai di pohonnya, kamu sendiri yang jalan ke sana dan menebang.
     loadstring(game:HttpGet("https://raw.githubusercontent.com/deangisham77/eng-scripts/main/hunt.lua"))()
]]
local VERSI = "2.1.17-tes"
local URL   = "https://raw.githubusercontent.com/deangisham77/eng-scripts/main/hunt_tes.lua"

if not game:IsLoaded() then game.Loaded:Wait() end
local CEPAT = (getgenv and getgenv().ENG_HUNT_CEPAT) and true or false   -- mode cepat (cloudphone): scan paralel, tunggu dipangkas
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
local PUSAT = {136,189,245,301,354,411,468,523,578,637,691,749,805,858,917,973,1029,1085,1141,1197,1253,1309,1365,1421,1477,1533,1589,1645}   -- 26-28 = Cyber Lab, Orbital Station, Quantum Core (update 19 Des)

----------------------------------------------------------------- setting (tersimpan di file executor)
-- PRESET: getgenv().ENG_HUNT_PRESET = { nama = "glitch", target = {...}, set = {...} } → disimpan, tetap aktif setelah hop
--         getgenv().ENG_HUNT_PRESET = "off" → kembali ke setting biasa
local FILE_PRESET = "ENG_hunt_preset.json"
local PRESET = nil
pcall(function()
    local p = G.ENG_HUNT_PRESET
    if p == "off" then
        if delfile and isfile and isfile(FILE_PRESET) then delfile(FILE_PRESET) end
    elseif type(p) == "table" then
        PRESET = p
        if writefile then writefile(FILE_PRESET, Http:JSONEncode(p)) end
    elseif isfile and isfile(FILE_PRESET) then
        PRESET = Http:JSONDecode(readfile(FILE_PRESET))
    end
    G.ENG_HUNT_PRESET = nil
end)
if type(PRESET) ~= "table" or type(PRESET.nama) ~= "string" then PRESET = nil end
local NAMA_PRESET = PRESET and (PRESET.nama:gsub("[^%w]", "")) or nil
local FILE_SET = NAMA_PRESET and ("ENG_hunt_setting_" .. NAMA_PRESET .. ".json") or "ENG_hunt_setting.json"
local FILE_DIKUNJUNGI, FILE_GAGAL = "ENG_hunt_server.json", "ENG_hunt_gagal.json"
local SET = {
    target = { Glitched = true, Divine = true, Nebula = true, Astral = true, Void = true, ["Dark Matter"] = true, Frozen = true, Volcanic = true },
    giant = 800,            -- 0 = Giant tidak dicari
    mode = "Lama & sepi",   -- cara pilih server berikutnya
    auto = false,           -- auto hop kalau server ini tidak ada target
    rotasi = false,         -- Auto Hop mode Rotasi: keliling server, kirim notif Discord tiap ada target, lalu langsung lanjut
    notif = false,          -- kirim temuan ke Discord
    tahan = 60,
    undang = false,         -- kirim undangan Roblox ke akun utama saat target ketemu
    rotasiDetik = 15,       -- Rotasi: detik minimal di server tanpa target sebelum pindah             -- Rotasi: detik tetap di server setelah target ketemu (waktu kamu join pakai akun utama)
    tinggal = 45,           -- detik minimal di satu server sebelum auto hop boleh pindah (hop beruntun cepat = rawan crash)
    jeda = 30,              -- detik menunggu setelah target diambil sebelum auto hop (waktu membawa buah pulang)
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
local function simpan() pcall(function() if writefile then writefile(FILE_SET, Http:JSONEncode(SET)) end end) end
if PRESET then
    local adaFile = false
    pcall(function() adaFile = isfile and isfile(FILE_SET) end)
    if not adaFile and type(PRESET.set) == "table" then for k, v in pairs(PRESET.set) do SET[k] = v end end   -- bawaan preset (sekali)
    if type(PRESET.target) == "table" then SET.target = PRESET.target end                                    -- target selalu dari preset
    simpan()
end

local MUTASI = { "Aurora", "Glitched", "Jolly", "Divine", "Nebula", "Astral", "Void", "Dark Matter", "Frozen", "Volcanic", "Rainbow", "Diamond", "Candy Cane", "Toxic", "Gold", "Chocolate", "Electric", "Bloom", "Gingerbread", "Sugarplum" }
local WARNA = { Divine = Color3.fromRGB(255,215,90), Astral = Color3.fromRGB(123,97,255), Void = Color3.fromRGB(148,163,184),
    ["Dark Matter"] = Color3.fromRGB(170,90,255), Frozen = Color3.fromRGB(165,210,255), Volcanic = Color3.fromRGB(255,90,40),
    Rainbow = Color3.fromRGB(255,64,200), Glitched = Color3.fromRGB(0,255,180), Diamond = Color3.fromRGB(120,225,255),
    Toxic = Color3.fromRGB(110,230,60), Gold = Color3.fromRGB(255,205,45), Chocolate = Color3.fromRGB(160,100,60),
    Electric = Color3.fromRGB(255,230,60), Giant = Color3.fromRGB(255,150,40),
    Nebula = Color3.fromRGB(255,120,230), ["Candy Cane"] = Color3.fromRGB(240,70,80), Bloom = Color3.fromRGB(255,160,200),
    Aurora = Color3.fromRGB(110,220,205), Jolly = Color3.fromRGB(232,244,255), Gingerbread = Color3.fromRGB(189,94,39), Sugarplum = Color3.fromRGB(214,136,255) }
local EMOJI = setmetatable({ Divine = "👑", Astral = "🌌", Void = "🕳️", ["Dark Matter"] = "🌑", Frozen = "❄️", Volcanic = "🌋",
    Rainbow = "🌈", Glitched = "👾", Diamond = "💎", Toxic = "☣️", Gold = "🥇", Chocolate = "🍫", Electric = "⚡", Giant = "🍈",
    Nebula = "🌠", ["Candy Cane"] = "🍬", Bloom = "🌸", Aurora = "🎆", Jolly = "🎅", Gingerbread = "🍪", Sugarplum = "🍭" },
    { __index = function() return "🌳" end })

-- v2.1.17: mutasi istimewa BARU dari update game otomatis masuk daftar & jadi target, sekali saja
-- istimewa = harga >= x1300, atau mutasi khusus event (Limited, peluang pohon 0): Aurora, Jolly, Gingerbread, Sugarplum
local function istimewa(m) return (tonumber(m.PriceMultiplier) or 0) >= 1300 or (m.Limited == true and (m.Chance or 0) == 0 and not m.TreeChance) end
pcall(function()
    local ada = {}
    for _, n in ipairs(MUTASI) do ada[n] = true end
    if type(SET.kenal) ~= "table" then SET.kenal = { Divine = true, Astral = true, Glitched = true } end
    if type(SET.target) ~= "table" then return end
    local mau = SET.target.Astral or SET.target.Divine or SET.target.Glitched
    local ubah = false
    for _, m in ipairs(Config.Mutations or {}) do
        if istimewa(m) and m.Name ~= "Normal" then
            if not ada[m.Name] then table.insert(MUTASI, 1, m.Name) end
            if not SET.kenal[m.Name] then
                SET.kenal[m.Name] = true; ubah = true
                if mau and not PRESET then SET.target[m.Name] = true end
            end
        end
    end
    if ubah then simpan() end
end)

----------------------------------------------------------------- notif Discord (opsional)
-- getgenv().ENG_HUNT_CFG = { KUNCI = "kunci-pembeli", PING = "<@ID>" }  → tanpa KUNCI: masuk ke channel notif ENG STORE
local CFG_N = (G.ENG_HUNT_CFG or G.ENG_CHOP_CFG or {})
local KUNCI_N = (type(CFG_N.KUNCI) == "string" and CFG_N.KUNCI:match("^[%w%-]+$")) or nil
local URL_NOTIF = "https://engstore.id/s/chop-hook" .. (KUNCI_N and ("/" .. KUNCI_N) or "")
local PING_N = CFG_N.PING or (KUNCI_N and "" or "<@1299706451069239360>")
local req = (syn and syn.request) or http_request or request or (http and http.request) or (fluxus and fluxus.request)
-- batas waktu untuk panggilan jaringan: kalau internet RF putus, request bisa menggantung selamanya
-- (laporan ke monitor berhenti & penjaga error ikut macet). Hasil sama seperti pcall: ok, nilai...
local function denganBatas(detik, fn, ...)
    local args = table.pack(...)
    local hasil
    task.spawn(function() hasil = table.pack(pcall(fn, table.unpack(args, 1, args.n))) end)
    local t0 = os.clock()
    while not hasil and os.clock() - t0 < detik do task.wait(0.1) end
    if not hasil then return false, "timeout" end
    return table.unpack(hasil, 1, hasil.n)
end
local FILE_SUDAH = "ENG_hunt_notif.json"          -- pohon yang sudah dikabari (biar tidak dobel walau server dikunjungi lagi)
local function bacaSudah()
    local d = {}
    pcall(function() if isfile and isfile(FILE_SUDAH) then d = Http:JSONDecode(readfile(FILE_SUDAH)) end end)
    if type(d) ~= "table" then d = {} end
    local now = os.time()
    for k, v in pairs(d) do if type(v) ~= "number" or now - v > 3 * 3600 then d[k] = nil end end
    return d
end
local function kirimDiscord(body)
    if not req then return false end
    local ok, r = pcall(req, { Url = URL_NOTIF, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = Http:JSONEncode(body) })
    local code = ok and r and (r.StatusCode or r.Status) or nil
    return code and code >= 200 and code < 300 or false
end
-- API engstore.id (monitor bot, daftar server bersama, anti notif dobel). Gagal → script tetap jalan seperti biasa.
local API = "https://engstore.id/s/hunt-api/"
local NAMA_BOT = (type(CFG_N.NAMA) == "string" and CFG_N.NAMA ~= "" and CFG_N.NAMA:sub(1, 40)) or lp.Name
local function api(jalur, data)
    if not req then return nil end
    local ok, r = denganBatas(10, req, { Url = API .. jalur, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = Http:JSONEncode(data) })
    if not ok or not r then return nil end
    local code = r.StatusCode or r.Status
    if not code or code < 200 or code >= 300 then return nil end
    local ok2, d = pcall(function() return Http:JSONDecode(r.Body) end)
    return ok2 and d or nil
end
local function klaimServer(job)          -- true = boleh dicek (belum dipegang bot lain); API mati → tetap true
    local d = api("klaim", { bot = NAMA_BOT, job = job })
    return not (d and d.ok == false)
end

----------------------------------------------------------------- undangan Roblox ke akun utama
-- getgenv().ENG_HUNT_CFG = { UNDANG = "ENVY0852" }  (bawaan: ENVY0852)
local UNDANG_NAMA = (type(CFG_N.UNDANG) == "string" and CFG_N.UNDANG ~= "" and CFG_N.UNDANG) or "ENVY0852"
local undangId, undangTerakhir = nil, {}
local function idUtama()
    if undangId then return undangId end
    pcall(function() undangId = Players:GetUserIdFromNameAsync(UNDANG_NAMA) end)
    return undangId
end
-- cari tombol konfirmasi di jendela undangan Roblox lalu tekan (mouse virtual)
local function tekanKonfirmasi()
    local VIM = game:GetService("VirtualInputManager")
    local GS = game:GetService("GuiService")
    local cg = game:GetService("CoreGui")
    for _ = 1, 20 do
        task.wait(0.25)
        for _, d in ipairs(cg:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible and d.AbsoluteSize.X > 20 then
                local teks = d:IsA("TextButton") and d.Text or ""
                if teks == "" then
                    local lb = d:FindFirstChildWhichIsA("TextLabel", true)
                    teks = lb and lb.Text or ""
                end
                local t = string.lower(teks)
                if d.Name == "InviteButton" or t == "invite" or t == "send invite" or t == "send" or t == "undang" or t == "kirim undangan" or t == "kirim" then
                    local inset = GS:GetGuiInset()
                    local p = d.AbsolutePosition + d.AbsoluteSize / 2 + inset
                    local U = game:GetService("UserInputService")
                    local cara = "klik"
                    if U.TouchEnabled then                         -- HP / cloudphone: ketukan layar
                        cara = "ketuk"
                        pcall(function()
                            VIM:SendTouchEvent(7, Enum.UserInputState.Begin.Value, p.X, p.Y)
                            task.wait(0.06)
                            VIM:SendTouchEvent(7, Enum.UserInputState.End.Value, p.X, p.Y)
                        end)
                    end
                    pcall(function()
                        VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 0)
                        task.wait(0.05)
                        VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 0)
                    end)
                    task.wait(0.8)
                    if d.Parent and d.Visible and getconnections then   -- tombol masih ada → panggil aksi tombolnya langsung
                        cara = cara .. "+pemicu"
                        for _, sig in ipairs({ "Activated", "MouseButton1Click" }) do
                            pcall(function() for _, c in ipairs(getconnections(d[sig])) do pcall(function() c:Fire() end) end end)
                        end
                        task.wait(0.5)
                    end
                    if d.Parent and d.Visible then return false, "tombol '" .. teks .. "' sudah ditekan (" .. cara .. ") tapi jendela tidak menutup" end
                    return true, teks .. " · " .. cara
                end
            end
        end
    end
    local diag = {}
    pcall(function()
        for _, d in ipairs(game:GetService("CoreGui"):GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible and #diag < 6 then
                local f = d:GetFullName()
                if f:find("Invite") or f:find("Social") or f:find("Prompt") then table.insert(diag, d.Name) end
            end
        end
    end)
    return false, (#diag > 0 and ("tombol terlihat: " .. table.concat(diag, ", ")) or "jendela undangan tidak muncul")
end
local function undangUtama()
    local uid = idUtama()
    if not uid then return false, "username akun utama tidak ditemukan" end
    if undangTerakhir[game.JobId] then return false, "sudah diundang ke server ini" end
    local SS = game:GetService("SocialService")
    local okBisa, bisa = pcall(function() return SS:CanSendGameInviteAsync(lp, uid) end)
    if okBisa and bisa == false then return false, "Roblox menolak (belum berteman / undangan dibatasi)" end
    local okP = pcall(function()
        local opt = Instance.new("ExperienceInviteOptions")
        opt.InviteUser = uid
        opt.PromptMessage = "Target mutasi ketemu!"
        SS:PromptGameInvite(lp, opt)
    end)
    if not okP then return false, "jendela undangan gagal dibuka" end
    local ok, teks = tekanKonfirmasi()
    if ok then undangTerakhir[game.JobId] = true end
    return ok, ok and ("terkirim ke " .. UNDANG_NAMA .. " (" .. tostring(teks) .. ")") or tostring(teks)
end
ST.undangUtama = undangUtama

----------------------------------------------------------------- render hemat
local RunS, Lighting = game:GetService("RunService"), game:GetService("Lighting")
local efekMati = {}
local function render3D(on) pcall(function() RunS:Set3dRenderingEnabled(on) end) end
local function grafikRingan()
    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)  -- mesh paling sederhana: memori grafis turun
    pcall(function() if setfpscap then setfpscap(15) end end)                       -- FPS dibatasi: RF jauh lebih ringan
    pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = 0 end) -- suara dimatikan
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
    pcall(function() if setfpscap then setfpscap(60) end end)
    pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = 1 end)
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
    ST.cSeret = UIS.InputChanged:Connect(function(i)   -- diputus saat stop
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
local barisC = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 3 }, kHop)
barisC.LayoutOrder = 3
local bRotasi = tombol(barisC, "", C.bg, { Size = UDim2.new(0.5, -3, 1, 0), TextSize = 11 })
local bNotif  = tombol(barisC, "", C.bg, { Size = UDim2.new(0.5, -3, 1, 0), Position = UDim2.new(0.5, 3, 0, 0), TextSize = 11 })
local barisD = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 4 }, kHop)
local bTahan  = tombol(barisD, "", C.bg, { Size = UDim2.new(0.5, -3, 1, 0), TextSize = 11 })
local bRDetik = tombol(barisD, "", C.bg, { Size = UDim2.new(0.5, -3, 1, 0), Position = UDim2.new(0.5, 3, 0, 0), TextSize = 11 })
local bUndang = tombol(kHop, "", C.bg, { Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 4, TextSize = 11 })
local lInfoHop = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 4, Font = Enum.Font.Gotham, TextWrapped = true,
    TextColor3 = C.redup, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, kHop)
lInfoHop.LayoutOrder = 5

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
        if not jauh then t.waktu = os.time() end
        local pasti = not jauh and (not t.tree.Parent or not cocok(t.tree))
        local hilang = pasti
            or (jauh and os.time() - (t.waktu or os.time()) > 15 * 60)     -- zona jauh tak pernah dicek ulang: anggap sudah diambil orang
        if hilang and pasti and t.dikabari and SET.notif then
            local lama = os.time() - t.dikabari
            task.spawn(kirimDiscord, {
                username = "ENG Mutation Hunter",
                content = ("❌ ~~%s %s · %s · Zona %d~~ — **sudah diambil / hilang** (%d detik setelah notif) · server `%s` · tidak usah join")
                    :format(EMOJI[t.utama], t.nama, t.buah, t.zona, lama, string.sub(JOB, 1, 8)),
                allowed_mentions = { parse = {} },
            })
        end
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
    ST.jumlahTarget = n
    return n
end

local FILE_UNDANG = "ENG_hunt_undang.json"
function ST.mintaUndang()
    if not SET.undang or ST.sedangUndang then return end
    local d = {}
    pcall(function() if isfile and isfile(FILE_UNDANG) then d = Http:JSONDecode(readfile(FILE_UNDANG)) end end)
    if type(d) ~= "table" then d = {} end
    local now = os.time()
    for k, v in pairs(d) do if type(v) ~= "number" or now - v > 3 * 3600 then d[k] = nil end end
    if d[game.JobId] or undangTerakhir[game.JobId] then return end
    ST.sedangUndang = true
    task.spawn(function()
        local ok, ket = undangUtama()
        if ok then
            d[game.JobId] = os.time()
            pcall(function() if writefile then writefile(FILE_UNDANG, Http:JSONEncode(d)) end end)
        end
        status((ok and "📨 Undangan " or "⚠️ Undangan gagal: ") .. tostring(ket), ok and C.hijau or C.merah)
        ST.sedangUndang = false
    end)
end

local ANTRI = {}                                    -- temuan yang belum dikirim ke Discord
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
        pos = okPos and pos or nil, waktu = os.time() }
    TEMU[id] = t
    b.MouseButton1Click:Connect(function()
        if tanda[id] then hapusTanda(id) else pasangTanda(id, t, EMOJI[utama] .. " " .. nama, warna) end
        gambarDaftar()
    end)
    pasangTanda(id, t, EMOJI[utama] .. " " .. nama, warna)   -- langsung ditandai
    if SET.notif then table.insert(ANTRI, { id = id, t = t, giant = giant }) end
    if SET.undang and not SET.notif then ST.mintaUndang() end
    if not adaTarget then pcall(function() suara:Play() end) end
    if tirai.Visible then hemat(false) end
    gambarDaftar()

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
local streamJalan = 0                              -- jumlah permintaan muat zona yang belum selesai
local function mintaMuat(i)
    streamJalan += 1
    task.spawn(function()
        pcall(function() lp:RequestStreamAroundAsync(Vector3.new(PUSAT[i] or (136 + (i - 1) * 56.8), 0, 0), 5) end)
        streamJalan -= 1
    end)
end
local function sapuSemua()
    if not TreeZones then return end
    scanTermuat()                                  -- zona yang sudah termuat: instan, tanpa beban
    if not SET.jauh and not SET.auto then sapuSelesai = true; return end   -- auto hop selalu scan SEMUA zona
    local nz = #TreeZones:GetChildren()
    local beres = {}
    local function zonaSiap(i)
        local z = TreeZones:FindFirstChild("Zone" .. i)
        return z and z:FindFirstChild("Trees") and #z.Trees:GetChildren() > 0 and z or nil
    end
    local function scanYangTermuat()                -- satu permintaan memuat 2-3 zona sekaligus → scan semuanya
        for k = 1, nz do
            if not beres[k] then
                local z = zonaSiap(k)
                if z then
                    beres[k] = true
                    for _, tree in ipairs(z.Trees:GetChildren()) do pcall(tambah, tree, k) end
                end
            end
        end
    end
    scanYangTermuat()
    -- v2.1.12: SEMUA zona discan tiap server, tapi PELAN (1 zona per langkah + jeda) dan DIJAGA RAM.
    -- Kalau RAM mendekati batas: tunggu turun; kalau tetap tinggi, sisa zona didahulukan di server berikutnya.
    local JEDA_ZONA = tonumber(SET.jedaZona) or 1
    local function ramMb()
        local ok, m = pcall(function() return game:GetService("Stats"):GetTotalMemoryUsageMb() end)
        return (ok and tonumber(m)) or 0
    end
    -- batas RAM: RF (awal ≤1500 MB) tetap 1600 MB — 2.1.15 sempat menaikkannya ke awal+500 (±1900) → bot RF mati di zona 18-20.
    -- Hanya perangkat yang dasarnya memang besar (PC, awal >1500) yang boleh awal+400.
    local ramAwal = ramMb()
    local BATAS_RAM = tonumber(SET.batasRam) or ((ramAwal > 1500) and (ramAwal + 400) or 1600)
    local mulai = 1
    pcall(function() if isfile and isfile("ENG_hunt_putar.txt") then mulai = tonumber(readfile("ENG_hunt_putar.txt")) or 1 end end)
    if mulai < 1 or mulai > nz then mulai = 1 end
    pcall(function() if writefile then writefile("ENG_hunt_putar.txt", "1") end end)
    local urut = {}
    for j = 0, nz - 1 do urut[j + 1] = ((mulai - 1 + j) % nz) + 1 end
    local function ramAman(k)
        if ramMb() < BATAS_RAM then return true end
        status(("🧠 RAM %d MB, tunggu turun…"):format(math.floor(ramMb())), C.kuning)
        local t = os.clock()
        repeat task.wait(1) until ramMb() < BATAS_RAM - 100 or os.clock() - t > 8 or not ST.run or ST.pindah
        if ramMb() < BATAS_RAM then return true end
        pcall(function() if writefile then writefile("ENG_hunt_putar.txt", tostring(k)) end end)
        return false
    end
    if CEPAT then
        local terpotong = false
        for _, k in ipairs(urut) do
            if not ST.run or ST.pindah then return end
            if not beres[k] then
                if not ramAman(k) then terpotong = true; break end
                status(("⚡ Scan zona %d/%d…"):format(k, nz), C.kuning)
                mintaMuat(k)
                local t0 = os.clock()
                repeat task.wait(0.15); scanYangTermuat() until beres[k] or not ST.run or ST.pindah or os.clock() - t0 > 6
                beres[k] = true
                task.wait(JEDA_ZONA)                   -- jeda: memori RF sempat lega sebelum zona berikutnya
            end
        end
        if terpotong then status("🧠 RAM mepet — sisa zona dilanjut di server berikutnya", C.kuning) end
        scanYangTermuat()
        sapuSelesai = true
        return
    end
    for i = 1, nz do
        if not ST.run or ST.pindah then return end
        if not beres[i] then
            status(("Scan zona %d/%d…"):format(i, nz), C.kuning)
            mintaMuat(i)
            local t0 = os.clock()
            repeat task.wait(0.1) until not ST.run or zonaSiap(i) or os.clock() - t0 > 4
            task.wait(0.3)
            scanYangTermuat()
            beres[i] = true
        end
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
        local ok, raw = denganBatas(12, function() return game:HttpGet(url) end)
        if ok and raw then
            local ok2, data = pcall(function() return Http:JSONDecode(raw) end)
            if ok2 and type(data) == "table" and type(data.data) == "table" then return data end
        end
        task.wait(2 * coba)
    end
    return nil
end
local function kumpulkan(urutan, syaratMain, maxHal, minSlot, lewati, longgar)
    minSlot = minSlot or 2
    -- v2.1.13: hanya server berjaringan BAGUS — ping ≤ SET.maksPing (default 150 ms) & FPS server ≥ 55
    local maksPing = tonumber(SET.maksPing) or 150
    if longgar then maksPing = maksPing * 1.6 end
    local minFps = longgar and 40 or 55
    local dik, gagal = bacaDikunjungi(), bacaGagal()
    local calon, cursor, adaRespon = {}, nil, false
    for _ = 1, (lewati or 0) do                   -- lompati beberapa halaman acak → tiap bot mulai dari titik berbeda
        local data = ambilHalaman(urutan, cursor)
        if not data or not data.nextPageCursor then break end
        cursor = data.nextPageCursor
        task.wait(1)
    end
    for _ = 1, maxHal do
        local data = ambilHalaman(urutan, cursor)
        if not data then break end
        adaRespon = true
        for _, s in ipairs(data.data) do
            local main_ = tonumber(s.playing) or 0
            local maks = tonumber(s.maxPlayers) or 8
            -- hanya server SEHAT yang bisa dimasuki: ada slot ≥2, FPS server normal, ping terbaca, belum pernah gagal
            local sehat = (tonumber(s.fps) or 0) >= minFps and tonumber(s.ping) ~= nil and tonumber(s.ping) <= maksPing
            if s.id and s.id ~= JOB and not dik[s.id] and not gagal[s.id] and main_ <= maks - minSlot and sehat and syaratMain(main_, maks) then
                table.insert(calon, s)
            end
        end
        if #calon >= ((lewati ~= nil) and 40 or 15) or not data.nextPageCursor then break end
        cursor = data.nextPageCursor
        task.wait(1)                               -- jeda antar halaman supaya tidak ditolak Roblox
    end
    return calon, adaRespon
end
local function ambilServer1()
    while #CALON > 0 do                            -- pakai sisa kandidat dulu, tanpa minta daftar lagi
        local s = table.remove(CALON, 1)           -- sisa kandidat juga diambil dari ping terendah
        if s.id ~= JOB and not bacaGagal()[s.id] then return s end
    end
    local calon, adaRespon
    if SET.mode == "Ramai" then
        -- server ramai yang masih ada slot (kebanyakan 7/8): urut dari yang paling ramai, sisa 1 slot sudah cukup
        calon, adaRespon = kumpulkan("Desc", function(m) return m >= 4 end, 2, 1)
    elseif SET.mode == "Lama & sepi" then
        calon, adaRespon = kumpulkan("Asc", function(m) return m >= 1 end, 3)
    else
        -- ACAK: urutan sepi/ramai diacak + lompat 0-3 halaman → server beragam & bot tidak saling tabrak
        local r = Random.new()
        calon, adaRespon = kumpulkan(r:NextInteger(0, 1) == 0 and "Asc" or "Desc", function() return true end, 2, 1, r:NextInteger(0, 3))
    end
    if #calon == 0 and adaRespon then              -- mode pilihan kosong → ambil server apa saja yang bisa dimasuki
        calon = kumpulkan("Asc", function() return true end, 3)
    end
    if #calon == 0 and adaRespon then              -- tidak ada yang bagus sama sekali → syarat jaringan dilonggarkan sedikit
        calon = kumpulkan("Asc", function() return true end, 3, nil, nil, true)
    end
    if #calon == 0 then return nil, adaRespon and "kosong" or "http" end
    -- acak urutan (mode Lama & sepi / Ramai: ambil dari 12 teratas) lalu simpan sisanya sebagai cadangan
    local n = (SET.mode == "Acak") and #calon or math.min(#calon, 12)
    local pilih = {}
    for i = 1, n do table.insert(pilih, calon[i]) end
    -- urutkan dari ping TERENDAH: server paling lancar dimasuki duluan
    table.sort(pilih, function(a, b) return (tonumber(a.ping) or 999) < (tonumber(b.ping) or 999) end)
    CALON = pilih
    return table.remove(CALON, 1)
end
local function ambilServer()
    for _ = 1, 15 do
        local s, kenapa = ambilServer1()
        if not s then return nil, kenapa end
        if klaimServer(s.id) then return s end   -- server ini sedang/baru dicek bot lain → ambil yang lain
        catatDikunjungi(s.id)
    end
    return nil, "kosong"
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
    local tp = os.clock()
    while ST.prefetch and os.clock() - tp < 10 do task.wait(0.2) end   -- daftar server sedang disiapkan di latar
    local s, kenapa = ambilServer()
    if not s then
        status(kenapa == "kosong" and "Semua server yang cocok sudah dikunjungi / penuh. Coba lagi beberapa menit lagi."
            or "Daftar server Roblox tidak bisa diambil (koneksi / dibatasi sementara). Coba lagi sebentar.", C.merah)
        sedangHop = false
        ST.gagalDaftar = (ST.gagalDaftar or 0) + 1
        local tunggu = math.min(20 * ST.gagalDaftar, 60)
        status(("Daftar server ditolak Roblox (dibatasi sementara) — coba lagi dalam %d detik…"):format(tunggu), C.merah)
        if SET.auto and ST.run and not adaTarget then task.delay(tunggu, function() if ST.run and SET.auto and not adaTarget then hop() end end) end
        return
    end
    ST.gagalDaftar = 0
    catatDikunjungi(s.id)
    tujuan = s.id
    status(("Pindah ke server %d/%d pemain…"):format(tonumber(s.playing) or 0, tonumber(s.maxPlayers) or 8), C.biru)
    ST.pindah = true                               -- hentikan scan zona jauh
    local tunggu = os.clock()
    while streamJalan > 0 and os.clock() - tunggu < (CEPAT and 2 or 6) do task.wait(0.2) end   -- jangan teleport saat zona masih dimuat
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
        -- getgenv().ENG_HUNT_ULANG = "<url loader>" → yang diantrikan loader itu (setting/tag/mode cepat ikut terbawa)
        local ulang = (type(G.ENG_HUNT_ULANG) == "string" and G.ENG_HUNT_ULANG:match("^https://engstore%.id/[%w%-%._/]+$")) or URL
        if q and not G.ENG_HUNT_NOQUEUE then q(('loadstring(game:HttpGet("%s?v=" .. os.time()))()'):format(ulang)) end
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
local floodN = 0
local cTp = TS.TeleportInitFailed:Connect(function(plr, result)
    if plr ~= lp then return end
    sedangHop, ST.pindah = false, false
    local R = Enum.TeleportResult
    if result == R.Flooded then
        floodN = math.min(floodN + 1, 5)
        local tunda = math.min(15 * floodN, 90)    -- Error 773 (flood: teleport terlalu sering saat restart massal) — jangan salahkan server, mundur makin lama
        status(("⏳ Teleport dibatasi Roblox — coba lagi %ds…"):format(tunda), C.merah)
        if ST.run then task.delay(tunda, function() hop("Coba lagi setelah dibatasi…") end) end
    elseif result == R.GameFull then
        catatGagal(tujuan)
        status("Server penuh — cari server lain…", C.merah)
        if ST.run then task.delay(2, function() hop("Server penuh — cari lain…") end) end
    else
        floodN = 0
        catatGagal(tujuan)
        status("Server tidak bisa dimasuki — coba server lain…", C.merah)
        if ST.run then task.delay(1.5, function() hop("Mencari server lain yang bisa dimasuki…") end) end
    end
end)

----------------------------------------------------------------- auto sambung (Error 256 / 277 / 279): hanya bereaksi pada pesan putus koneksi
local connsPutus = {}
do
    local GS = game:GetService("GuiService")
    local sedangSambung = false
    table.insert(connsPutus, GS.ErrorMessageChanged:Connect(function(m)
        if not ST.run or sedangSambung or sedangHop or not m or m == "" then return end
        task.wait(1.5)
        local okK, kode = pcall(function() return GS:GetErrorCode() end)
        local k = okK and tostring(kode) or ""
        if not (k:find("Disconnect") or k:find("ConnectionLost") or k:find("Timeout")) then return end
        sedangSambung = true
        CALON = {}                                     -- daftar lama bisa berisi server yang sudah mati (mis. semua server restart karena update)
        local ditutup = k:find("Shutdown") or k:find("Kick")
        status((ditutup and "🔄 Server ditutup (update game?) — tunggu server baru siap…" or "🔌 Terputus (" .. (k:match("([%w]+)$") or "?") .. ") — sambung ke server lain…"), C.merah)
        task.wait(ditutup and 20 or 2)                 -- setelah update, server baru butuh waktu untuk siap
        hop(ditutup and "🔄 Cari server versi baru…" or "🔌 Terputus — sambung ke server lain…")
        task.delay(40, function() sedangSambung = false end)
    end))
    -- penjaga layar error: dialog error (mis. 279 "Koneksi Gagal") nyangkut > 25 dtk — juga saat sedang pindah server — paksa cari server lain
    task.spawn(function()
        local sejak
        while ST.run do                            -- berhenti saat script dihentikan/diulang (dulu jalan selamanya)
            task.wait(5)
            local okM, pesan = pcall(function() return GS:GetErrorMessage() end)
            if ST.run and okM and type(pesan) == "string" and pesan ~= "" then
                sejak = sejak or os.clock()
                if os.clock() - sejak > 25 and not sedangSambung then
                    sejak = nil
                    sedangSambung = true
                    sedangHop, ST.pindah = false, false
                    CALON = {}
                    status("🔁 Error koneksi nyangkut — cari server lain…", C.merah)
                    hop("🔁 Pulih dari error koneksi…")
                    task.delay(40, function() sedangSambung = false end)
                end
            else
                sejak = nil
            end
        end
    end)
end

----------------------------------------------------------------- tombol
local tChip = {}
local function gambarTombol()
    bAuto.Text = SET.auto and "AUTO HOP: ON" or "AUTO HOP: OFF"
    bAuto.BackgroundColor3 = SET.auto and C.hijau or C.kartu
    bMode.Text = "Server: " .. SET.mode
    bRotasi.Text = SET.rotasi and "🔁 Mode: Rotasi" or "🎯 Mode: Berburu"
    bRotasi.BackgroundColor3 = SET.rotasi and C.biru or C.bg
    bNotif.Text = SET.notif and "🔔 Notif DC: ON" or "🔕 Notif DC: OFF"
    bTahan.Text = "⏳ Tahan target: " .. SET.tahan .. "s"
    bRDetik.Text = "⏱️ Per server: " .. SET.rotasiDetik .. "s"
    barisD.Visible = SET.rotasi
    bUndang.Text = SET.undang and ("📨 Undang " .. UNDANG_NAMA .. " saat target ketemu: ON") or ("📨 Undang " .. UNDANG_NAMA .. ": OFF")
    bUndang.BackgroundColor3 = SET.undang and C.hijau or C.bg
    bNotif.BackgroundColor3 = SET.notif and C.hijau or C.bg
    lInfoHop.Text = SET.rotasi
        and "ROTASI: keliling server terus. Ada target → kirim notif Discord, tahan sebentar (waktu join pakai akun utama), lalu lanjut ke server berikutnya."
        or "BERBURU: scan dulu. Ada target → tunggu sampai diambil (+jeda ambil), baru pindah. Tidak ada target → langsung pindah."
    bUmur.Text = "Jeda ambil: " .. SET.jeda .. "s"
    bTanda.Text = SET.tanda and "🏷️ Teks & sorot di pohon: ON" or "🏷️ Teks & sorot di pohon: OFF"
    bTanda.BackgroundColor3 = SET.tanda and C.hijau or C.bg
    bJauh.Text = (SET.jauh or SET.auto) and ("🔭 Scan zona jauh: ON (pelan)" .. ((not SET.jauh and SET.auto) and " · wajib saat Auto Hop" or ""))
        or "🔭 Scan zona jauh: OFF (hanya sekitar + pengumuman)"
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
local JEDA = { 10, 30, 60, 120 }
bUmur.MouseButton1Click:Connect(function()
    SET.jeda = JEDA[(table.find(JEDA, SET.jeda) or 1) % #JEDA + 1]; simpan(); gambarTombol()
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
bRotasi.MouseButton1Click:Connect(function() SET.rotasi = not SET.rotasi; simpan(); gambarTombol() end)
bUndang.MouseButton1Click:Connect(function() SET.undang = not SET.undang; simpan(); gambarTombol() end)
local RDETIK = { 15, 20, 30, 45 }
bRDetik.MouseButton1Click:Connect(function()
    SET.rotasiDetik = RDETIK[(table.find(RDETIK, SET.rotasiDetik) or 1) % #RDETIK + 1]; simpan(); gambarTombol()
end)
local TAHAN = { 30, 60, 120, 180, 300 }
bTahan.MouseButton1Click:Connect(function()
    SET.tahan = TAHAN[(table.find(TAHAN, SET.tahan) or 1) % #TAHAN + 1]; simpan(); gambarTombol()
end)
bNotif.MouseButton1Click:Connect(function()
    SET.notif = not SET.notif; simpan(); gambarTombol()
    if SET.notif then for id, t in pairs(TEMU) do table.insert(ANTRI, { id = id, t = t }) end end   -- temuan yang sudah ada ikut dikirim
end)
bAuto.MouseButton1Click:Connect(function() SET.auto = not SET.auto; simpan(); gambarTombol(); if not SET.auto and not sedangHop then hemat(false) end end)
bKecil.MouseButton1Click:Connect(function() main.Visible = false; mini.Visible = true end)
mini.MouseButton1Click:Connect(function() main.Visible = true; mini.Visible = false end)
bTutup.MouseButton1Click:Connect(function() if ST.stop then ST.stop() end end)

----------------------------------------------------------------- jalan
local conns = { cTp }
for _, c in ipairs(connsPutus) do table.insert(conns, c) end
ST.stop = function()
    ST.run = false
    render3D(true)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() ST.cSeret:Disconnect() end)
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

local DICEK = 0
pcall(function()
    local f = "ENG_hunt_dicek.json"
    local d = (isfile and isfile(f)) and Http:JSONDecode(readfile(f)) or {}
    if type(d) ~= "table" then d = {} end
    d[NAMA_BOT] = (tonumber(d[NAMA_BOT]) or 0) + 1
    DICEK = d[NAMA_BOT]
    if writefile then writefile(f, Http:JSONEncode(d)) end
end)
task.spawn(function()   -- kabar ke monitor engstore.id (bot mati > 3 menit → alarm Discord)
    api("klaim", { bot = NAMA_BOT, job = JOB })
    task.wait(8)                                   -- tunggu panel menulis status dulu
    while ST.run do
        local st = lStatus.Text
        if st == "Label" or st == "" then st = "memuat…" end
        api("detak", { bot = NAMA_BOT, job = JOB, versi = VERSI, status = st,
            pemain = ("%d/%d"):format(#Players:GetPlayers(), Players.MaxPlayers), target = ST.jumlahTarget or 0, dicek = DICEK,
            ram = math.floor(game:GetService("Stats"):GetTotalMemoryUsageMb()), fps = math.floor(workspace:GetRealPhysicsFPS()) })
        task.wait(60)
    end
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
    if SET.auto then hemat(true) end               -- layar 3D mati selama scan awal (auto hop)
    if SET.auto then                               -- siapkan server berikutnya SAMBIL scan → hop langsung jalan
        ST.prefetch = true
        task.spawn(function()
            pcall(function()
                if #CALON == 0 then local sv = ambilServer(); if sv then table.insert(CALON, 1, sv) end end
            end)
            ST.prefetch = false
        end)
    end
    sapuSemua()
    gambarDaftar()
    if adaTarget then hemat(false) end
    if not SET.auto then
        hemat(false)
        status(adaTarget and "🎯 Target ketemu! Ketuk baris temuan untuk tanda pohon."
            or "Selesai scan semua zona. Tidak ada target — tekan HOP SEKARANG.", adaTarget and C.hijau or C.redup)
    end
end)

ST.kirimSelesai = true
task.spawn(function()
    while ST.run do
        task.wait(2)
        if #ANTRI > 0 then
            ST.kirimSelesai = false
            local daftar = ANTRI; ANTRI = {}
            local sudahN = bacaSudah()
            local baruSet = nil
            do
                local calonK = {}
                for _, x in ipairs(daftar) do
                    local k = game.JobId .. ":" .. tostring(x.id) .. ":" .. x.t.nama
                    if not sudahN[k] and TEMU[x.id] then table.insert(calonK, k) end
                end
                if #calonK > 0 then
                    local d = api("notif-baru", { keys = calonK })
                    if d and type(d.baru) == "table" then
                        baruSet = {}
                        for _, k in ipairs(d.baru) do baruSet[k] = true end
                    end
                end
            end
            local baris, utama, kunci = {}, nil, {}
            for _, x in ipairs(daftar) do
                local k = game.JobId .. ":" .. tostring(x.id) .. ":" .. x.t.nama
                if not sudahN[k] and TEMU[x.id] and (baruSet == nil or baruSet[k]) then
                    table.insert(kunci, k)
                    utama = utama or x.t.utama
                    table.insert(baris, ("%s **%s** · %s · Zona %d"):format(EMOJI[x.t.utama], x.t.nama, x.t.buah, x.t.zona))
                end
            end
            if #baris > 0 then
                local join = ("https://engstore.id/s/join?p=%d&j=%s"):format(PLACE, JOB)
                local umur = math.floor(workspace.DistributedGameTime / 60)
                local isi = table.concat(baris, "\n", 1, math.min(#baris, 10)) .. (#baris > 10 and ("\n…dan %d lainnya"):format(#baris - 10) or "")
                local ok = kirimDiscord({
                    username = "ENG Mutation Hunter",
                    content = ("%s %s · %s"):format(EMOJI[utama], baris[1]:gsub("%*%*", ""), lp.Name) .. (PING_N ~= "" and (" " .. PING_N) or ""),
                    allowed_mentions = { parse = { "users", "roles" } },
                    embeds = { {
                        color = math.floor((WARNA[utama] or C.biru).R * 255) * 65536 + math.floor((WARNA[utama] or C.biru).G * 255) * 256 + math.floor((WARNA[utama] or C.biru).B * 255),
                        description = ("# 🎯 TARGET DITEMUKAN\n%s\n### [▶ JOIN SERVER](%s)"):format(isi, join),
                        fields = { { name = "👥 Server", value = ("%d/%d pemain · umur %d menit"):format(#Players:GetPlayers(), Players.MaxPlayers, umur), inline = true },
                                   { name = "🤖 Akun bot (teman)", value = ("[%s](https://www.roblox.com/users/%d/profile) → Join dari profil / daftar teman"):format(lp.Name, lp.UserId), inline = true } },
                        footer = { text = "ENG STORE · Mutation Hunter v" .. VERSI },
                        timestamp = DateTime.now():ToIsoDate(),
                    } },
                })
                if ok then
                    for _, k in ipairs(kunci) do sudahN[k] = os.time() end
                    pcall(function() writefile(FILE_SUDAH, Http:JSONEncode(sudahN)) end)
                    for _, x in ipairs(daftar) do if TEMU[x.id] then TEMU[x.id].dikabari = TEMU[x.id].dikabari or os.time() end end
                    ST.mintaUndang()
                end
                status(ok and ("🔔 Notif Discord terkirim (%d target)"):format(#baris) or "⚠️ Notif Discord gagal dikirim", ok and C.hijau or C.merah)
            end
            ST.kirimSelesai = true
        end
    end
end)

-- pengatur AUTO HOP berbasis target: tidak pernah pindah sebelum scan selesai;
-- ada target → tunggu sampai diambil + jeda; tidak ada target → hitung mundur 5 detik lalu pindah
task.spawn(function()
    local pernahAda, hilangSejak, mundurSejak = false, nil, nil
    local targetSejak = nil
    local masuk = os.clock()
    while ST.run do
        task.wait(1)
        if not SET.auto or sedangHop then
            mundurSejak = nil
        elseif not sapuSelesai then
            mundurSejak = nil
        elseif SET.rotasi then
            -- ROTASI: tunggu notif terkirim, penuhi waktu minimal, lalu pindah (ada target atau tidak)
            if #ANTRI > 0 or not ST.kirimSelesai then
                mundurSejak = nil
                status("Mengirim notif Discord…", C.biru)
            elseif adaTarget and os.clock() - (targetSejak or os.clock()) < SET.tahan then
                targetSejak = targetSejak or os.clock()
                mundurSejak = nil
                status(("🎯 Rotasi · %d target dikabari — tahan di server %d detik lagi (silakan join pakai akun utama)…")
                    :format(ST.jumlahTarget or 1, math.ceil(SET.tahan - (os.clock() - targetSejak))), C.hijau)
            elseif os.clock() - masuk < SET.rotasiDetik then
                mundurSejak = nil
                status(("🔁 Rotasi · %s — pindah dalam %d detik…"):format(adaTarget and ((ST.jumlahTarget or 1) .. " target sudah dikabari") or "tidak ada target",
                    math.ceil(SET.rotasiDetik - (os.clock() - masuk))), adaTarget and C.hijau or C.kuning)
            else
                mundurSejak = nil
                hop("🔁 Rotasi — server berikutnya…")
            end
        elseif not adaTarget and os.clock() - masuk < (CEPAT and math.min(SET.tinggal, 8) or SET.tinggal) then
            mundurSejak = nil
            status(("Scan selesai, tidak ada target — tunggu %d detik lagi sebelum pindah (cegah crash)…"):format(math.ceil((CEPAT and math.min(SET.tinggal, 8) or SET.tinggal) - (os.clock() - masuk))), C.kuning)
        elseif adaTarget then
            pernahAda, hilangSejak, mundurSejak = true, nil, nil
            status(("🎯 %d target di server ini — Auto Hop MENUNGGU sampai diambil."):format(ST.jumlahTarget or 1), C.hijau)
        elseif pernahAda then
            hilangSejak = hilangSejak or os.clock()
            local sisa = SET.jeda - (os.clock() - hilangSejak)
            if sisa > 0 then
                status(("✅ Target sudah diambil — pindah server dalam %d detik… (bawa buahnya dulu)"):format(math.ceil(sisa)), C.kuning)
            else
                pernahAda, hilangSejak = false, nil
                hop("Target selesai — mencari server berikutnya…")
            end
        else
            mundurSejak = mundurSejak or os.clock()
            local sisa = (CEPAT and 1 or 5) - (os.clock() - mundurSejak)
            if sisa > 0 then
                status(("Tidak ada target — pindah server dalam %d detik… (matikan Auto Hop untuk batal)"):format(math.ceil(sisa)), C.kuning)
            else
                mundurSejak = nil
                hop("Mencari server berikutnya…")
            end
        end
    end
end)
