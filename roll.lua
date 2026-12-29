-- ENG STORE | Sutik Games | Real
assert(game.PlaceId==96713292621821,"Game berbeda")
local player=game.Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local cfg=require(game.ReplicatedStorage.Shared.Config.RollConfig)
local plots=workspace.Map.Plots
local old=pg:FindFirstChild("ENG_Roll")
local http=game:GetService("HttpService")
local file="ENG_Roll_"..player.UserId..".json"
local profile={}
pcall(function()
 local data=http:JSONDecode(readfile(file))
 if type(data)=="table" then profile=data end
end)
if old then
 if not old:GetAttribute("SavedProfile") then
  pcall(function()
   local p=old.Frame
   local d={selected={},counts={},goal=tonumber(p.TextBox.Text) or 100,forever=p.TextBox.Text=="∞"}
   for _,r in ipairs(p.ScrollingFrame:GetChildren()) do
    if r:FindFirstChild("Mark") and r.Mark.Text=="✓" then
     local n=r.TextLabel.Text
     d.selected[n]=true
     d.counts[n]=tonumber(r.Num.Text) or 0
    end
   end
   for _,b in ipairs(p:GetChildren()) do
    if b:IsA("TextButton") then
     if b.Text:find("Auto Buy") then d.auto=b.Text:find("ON")~=nil end
     if b.Text:find("Anti AFK") then d.afk=b.Text:find("ON")~=nil end
    end
   end
   profile=d
  end)
 end
 old:Destroy()
end
local function make(class,parent,props)
 local obj=Instance.new(class)
 for k,v in pairs(props) do obj[k]=v end
 obj.Parent=parent
 return obj
end
local gui=make("ScreenGui",pg,{Name="ENG_Roll",ResetOnSpawn=false,DisplayOrder=120})
local rgb=Color3.fromHex
local function box(class,parent,x,y,w,h,color,label)
 local obj=make(class,parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=rgb(color),BorderSizePixel=0})
 make("UICorner",obj,{CornerRadius=UDim.new(0,9)})
 if label then
  obj.Font=Enum.Font.GothamMedium
  obj.TextSize=13
  obj.TextColor3=rgb("EDF3FF")
  obj.Text=label
  obj.TextTruncate=Enum.TextTruncate.AtEnd
 end
 return obj
end
local panel=box("Frame",gui,0,0,688,446,"0C101C")
panel.AnchorPoint=Vector2.new(.5,.5)
panel.Position=UDim2.fromScale(.5,.5)
make("UIStroke",panel,{Color=rgb("35405D")})
local scale=make("UIScale",panel,{})
local cam=workspace.CurrentCamera
local function resize()
 local v=cam.ViewportSize
 scale.Scale=math.min(1,(v.X-16)/688,(v.Y-58)/446)
end
resize()
local sizeConn=cam:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
local function label(parent,x,y,w,h,s,size,color)
 local o=box("TextLabel",parent,x,y,w,h,"101525",s)
 o.BackgroundTransparency=1
 o.TextXAlignment=Enum.TextXAlignment.Left
 o.TextSize=size
 o.TextColor3=rgb(color or "EEF2FF")
 o.Font=Enum.Font.GothamBold
 return o
end
local function button(x,y,w,h,s)
 return box("TextButton",panel,x,y,w,h,"20293E",s)
end
local logo=box("ImageButton",gui,16,0,54,54,"020516")
logo.Position=UDim2.new(0,16,.5,-27)
logo.Visible=false
logo.UICorner.CornerRadius=UDim.new(1,0)
local ring=make("UIStroke",logo,{Thickness=2,Color=rgb("829CFF")})
pcall(function()
 writefile("ENG_Roll_Icon.png",base64decode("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"))
 logo.Image=getcustomasset("ENG_Roll_Icon.png")
end)
box("ImageLabel",panel,20,15,40,40,"020516").Image=logo.Image
label(panel,72,14,160,24,"ENG STORE",18)
label(panel,73,37,170,16,"ROLL  /  V6",10,"94A6CC")
local state=label(panel,520,19,110,30,"●  SIAP",12,"92A6D8")
local close=button(632,16,36,36,"×")
close.TextSize=22
close.Activated:Connect(function() panel.Visible=false logo.Visible=true end)
logo.Activated:Connect(function() panel.Visible=true logo.Visible=false end)
local card=box("Frame",panel,18,72,254,356,"161F35")
make("UIGradient",card,{Color=ColorSequence.new(rgb("D0DAFF"),rgb("8294BE")),Rotation=80})
label(panel,34,84,200,20,"JUMLAH PER ITEM",11,"A6B9ED")
local qty=box("TextBox",panel,34,110,108,44,"0C1224","100")
qty.TextSize=22
qty.Font=Enum.Font.GothamBold
local infinite=button(150,110,106,44,"∞  Nonstop")
local buy=button(34,166,222,36,"")
local idle=button(34,208,222,36,"")
local progress=label(panel,34,254,222,22,"",13)
local track=box("Frame",panel,34,282,222,5,"334263")
local fill=box("Frame",track,0,0,0,5,"78E2CE")
local status=label(panel,34,294,222,46,"Pilih item di sebelah kanan",13,"BECDF0")
status.TextWrapped=true
status.TextTruncate=Enum.TextTruncate.None
local roll=button(34,350,222,44,"Mulai roll")
roll.Font=Enum.Font.GothamBold
roll.TextSize=15
local reset=button(34,398,222,24,"Reset progres")
reset.BackgroundTransparency=1
reset.TextColor3=rgb("A5B4D4")
local search=box("TextBox",panel,290,72,258,38,"192135","")
search.PlaceholderText="Cari item atau tier…"
search.ClearTextOnFocus=false
local clear=button(556,72,112,38,"Hapus pilihan")
local list=box("ScrollingFrame",panel,290,122,380,306,"0C101C")
list.CanvasSize=UDim2.new()
list.AutomaticCanvasSize=Enum.AutomaticSize.Y
list.ScrollBarThickness=4
list.ScrollBarImageColor3=rgb("778EFF")
make("UIListLayout",list,{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
local colors={Common="BDCADF",Uncommon="69E5AB",Rare="63BAFF",Epic="C69AFF",Legendary="FFD369",Mythical="FF869F",Godly="FF996B",Secret="F387FF",Divine="FFF4BC"}
local selected,rows,tiers,counts={},{},{},{}
local running,auto,afk,forever=false,false,false,false
local goal=math.clamp(math.floor(tonumber(profile.goal) or 100),1,9999)
auto,afk,forever=profile.auto==true,profile.afk==true,profile.forever==true
gui:SetAttribute("SavedProfile",true)
local saved=label(panel,420,20,98,28,"",11,"80EBD1")
local expected=profile.slots==1 and 1 or 2
local mode=button(215,17,76,32,expected.." slot")
local previous
local function persist()
 local data=http:JSONEncode({slots=expected,goal=goal,selected=selected,counts=counts,forever=forever,auto=auto,afk=afk})
 if data==previous then return end
 if pcall(writefile,file,data) then previous=data saved.Text="✓ Tersimpan"
 else saved.Text="Gagal menyimpan" end
end
local function paint(btn,name,on)
 btn.Text=name.."      "..(on and "●  ON" or "○  OFF")
 btn.BackgroundColor3=rgb(on and "26477A" or "202B43")
end
local function refresh()
 local count,total=0,0
 for n,row in pairs(rows) do
  local got=counts[n] or 0
  if selected[n] then count+=1 total+=forever and got or math.min(goal,got) end
  row.BackgroundColor3=rgb(selected[n] and "283F79" or "151C2B")
  row.Mark.Text=selected[n] and "✓" or "○"
  row.Num.Text=selected[n] and tostring(got) or ""
  row.Visible=string.find(string.lower(n.." "..tiers[n]),string.lower(search.Text),1,true)~=nil
 end
 progress.Text=count.." item   •   "..total..(forever and "" or " / "..count*goal).." dibeli"
 fill.Size=UDim2.fromScale(forever and 0 or total/math.max(1,count*goal),1)
 state.Text=running and "●  BERJALAN" or "●  SIAP"
 state.TextColor3=rgb(running and "72E8C4" or "92A6D8")
 ring.Color=state.TextColor3
 roll.Text=running and "Hentikan" or "Mulai roll"
 roll.BackgroundColor3=rgb(running and "BC4160" or "4766E9")
 paint(buy,"Auto Buy",auto)
 paint(idle,"Anti AFK",afk)
 infinite.BackgroundColor3=rgb(forever and "425BCD" or "20293E")
 qty.TextEditable=not forever
 qty.Text=forever and "∞" or tostring(goal)
 persist()
 return count>0 and not forever and total>=count*goal
end
local function stop(msg)
 running=false
 status.Text=msg
 refresh()
end
for i,item in ipairs(cfg.list) do
 local n,t=item.name,item.rarity
 tiers[n]=t
 if type(profile.selected)=="table" and profile.selected[n]==true then selected[n]=true end
 if type(profile.counts)=="table" then counts[n]=tonumber(profile.counts[n]) or 0 end
 local row=box("TextButton",list,0,0,370,49,"151C2B","")
 rows[n]=row
 row.LayoutOrder=item.rank*1000+i
 label(row,12,0,24,49,"○",17,"ACC5FF").Name="Mark"
 local icon=box("ImageLabel",row,36,6,37,37,"0B1120")
 icon.Image=item.piece.icon or ""
 icon.ScaleType=Enum.ScaleType.Fit
 label(row,84,0,166,49,n,13)
 label(row,250,0,80,49,t,12,colors[t])
 label(row,329,0,40,49,"",11,"80F3CC").Name="Num"
 row.Activated:Connect(function()
  selected[n]=not selected[n] or nil
  stop("Pilihan diperbarui")
 end)
end
refresh()
if next(selected) then status.Text="Pilihan dimuat • tekan Mulai" end
search:GetPropertyChangedSignal("Text"):Connect(function() refresh() list.CanvasPosition=Vector2.zero end)
clear.Activated:Connect(function() table.clear(selected) search.Text="" stop("Pilihan dihapus") end)
reset.Activated:Connect(function() table.clear(counts) stop("Progres direset") end)
qty.Focused:Connect(function() if running then stop("Dijeda untuk edit") end end)
qty.FocusLost:Connect(function()
 goal=math.clamp(math.floor(tonumber(qty.Text:match("^%d+$") or "") or goal),1,9999)
 refresh()
end)
infinite.Activated:Connect(function() forever=not forever stop(forever and "Tanpa batas jumlah" or "Batas per item aktif") end)
buy.Activated:Connect(function()
 auto=not auto
 stop(auto and "Pembelian pakai uang game" or "Berhenti saat target muncul")
end)
idle.Activated:Connect(function() afk=not afk refresh() end)
local function stock(name)
 local total=0
 for _,container in ipairs({player.Backpack,player.Character}) do
  for _,tool in ipairs(container:GetChildren()) do
   if tool:IsA("Tool") and tool:GetAttribute("Placeable")==name then
    total+=tonumber(tool:GetAttribute("Count")) or 1
   end
  end
 end
 return total
end
local order,consumed
local purchased={}
local function confirm()
 local o=order
 if stock(o.name)>o.before then
  order=nil
  consumed=o.model
  purchased[o.anchor]=true
  counts[o.name]=(counts[o.name] or 0)+1
  if refresh() then stop("Target tercapai!") else status.Text="+1  "..o.name end
 elseif os.clock()-o.time>8 then
  order=nil
  stop("Beli belum terkonfirmasi. Cek saldo dan inventaris.")
 end
end
local idleConn=player.Idled:Connect(function()
 if afk and gui.Parent then
  local ok=pcall(function()
   local vu=game:GetService("VirtualUser")
   vu:CaptureController()
   vu:ClickButton2(Vector2.zero)
  end)
  if not ok then afk=false paint(idle,"Anti AFK",false) status.Text="Anti AFK tidak tersedia" end
 end
end)
gui.Destroying:Connect(function()
 running=false
 idleConn:Disconnect()
 sizeConn:Disconnect()
end)
local pps=game:GetService("ProximityPromptService")
local input=game:GetService("UserInputService")
local autoE=false
local toggleE=button(300,17,113,32,"Semua E OFF")
local visible,done={},{}
local held,deadline
local function allowed(v)
 if not v.Enabled or v.KeyboardKeyCode~=Enum.KeyCode.E then return false end
 if v.Name=="RollPrompt" and (running or order) then return false end
 return true
end
local function release()
 local v=held
 held=nil
 if v then pcall(function() v:InputHoldEnd() end) end
end
local showE=pps.PromptShown:Connect(function(v) visible[v]=true end)
local hideE=pps.PromptHidden:Connect(function(v)
 visible[v]=nil
 if held==v then release() end
end)
local function syncShown()
 local folder=pg:FindFirstChild("ProximityPrompts")
 if not folder then return end
 for _,bill in ipairs(folder:GetChildren()) do
  if bill:IsA("BillboardGui") and bill.Enabled and bill.Adornee then
   local v=bill.Adornee:FindFirstChild(bill.Name)
   if v and v:IsA("ProximityPrompt") and v.Enabled then visible[v]=true end
  end
 end
end
toggleE.Activated:Connect(function()
 autoE=not autoE
 if autoE then table.clear(done) syncShown() else release() end
 toggleE.Text=autoE and "Semua E ON" or "Semua E OFF"
 toggleE.BackgroundColor3=rgb(autoE and "26477A" or "20293E")
 status.Text=autoE and "Semua E aktif • bisa beli/jual" or "Auto E mati"
end)
gui.Destroying:Connect(function()
 autoE=false
 showE:Disconnect()
 hideE:Disconnect()
 release()
end)
local function distance(v,root)
 if not root or not v:IsDescendantOf(workspace) then return end
 local p=v.Parent
 local pos
 if p:IsA("Attachment") then pos=p.WorldPosition
 elseif p:IsA("BasePart") then pos=p.Position
 elseif p:IsA("Model") then pos=p:GetPivot().Position end
 if not pos then return end
 local d=(pos-root.Position).Magnitude
 if d<=v.MaxActivationDistance then return d end
end
local cooldown=0
local function stepE()
 if not autoE or input:GetFocusedTextBox() or not pps.Enabled then release() return end
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 if held then
  if os.clock()>=deadline or not visible[held] or not allowed(held) or not distance(held,root) then release() end
  return
 end
 for v in pairs(done) do if not distance(v,root) then done[v]=nil end end
 if os.clock()<cooldown then return end
 local choice,best=nil,math.huge
 for v in pairs(visible) do
  if not v:IsDescendantOf(workspace) then visible[v]=nil continue end
  local d=distance(v,root)
  if d and not done[v] and allowed(v) and d<best then choice,best=v,d end
 end
 if choice and not done[choice] then
  held=choice
  done[choice]=true
  deadline=os.clock()+choice.HoldDuration+.12
  cooldown=deadline+.65
  status.Text="E • "..choice.ActionText
  choice:InputHoldBegin()
 end
end
task.spawn(function()
 while gui.Parent do
  task.wait(.06)
  local ok,err=pcall(stepE)
  if not ok then release() warn(err) status.Text="Auto E gagal • cek konsol" end
 end
end)
local function near(prompt,limit)
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 return root and prompt and prompt.Enabled and prompt.Parent:IsA("BasePart")
 and (root.Position-prompt.Parent.Position).Magnitude<=math.min(limit,prompt.MaxActivationDistance)
end
local function result(plot)
 return workspace:FindFirstChild("ROLL_REVEAL_"..plot.Name)
end
local stable,stableAt,owed=nil,0,{}
local function wanted(n)
 return selected[n] and (not auto or forever or (counts[n] or 0)<goal)
end
local function scan(model)
 local buttons,slots,seen,parts={},{},{},{}
 local total=0
 for anchor in pairs(purchased) do seen[anchor]=true total+=1 end
 for _,v in ipairs(model:GetDescendants()) do
  if v.Name=="BuyPiecePrompt" and v:IsA("ProximityPrompt") and v.Enabled then
   if not v.Parent:IsA("BasePart") then return end
   buttons[v]=true
  end
 end
 for _,tag in ipairs(model:GetChildren()) do
  if tag.Name~="RollTag" then continue end
  local a=tag.Adornee
  if not a or not a:IsA("BasePart") then return end
  if purchased[a] then continue end
  local name=tag:FindFirstChild("Name")
  local tier=tag:FindFirstChild("Rarity",true)
  if seen[a] or not name or not tier or not tiers[name.Text] or tiers[name.Text]~=tier.Text then return end
  local n=name.Text
  if owed[a] and owed[a]~=n then return end
  if wanted(n) then owed[a]=n end
  local b
  for button in pairs(buttons) do
   local d=button.Parent.Position-a.Position
   if d.X*d.X+d.Z*d.Z<4 then
    if b then return end
    b=button
   end
  end
  if not b then return end
  buttons[b]=nil
  seen[a]=true
  total+=1
  table.insert(parts,n.."@"..tostring(a.Position)..b.ObjectText)
  table.insert(slots,{n,tier.Text,b,a})
 end
 if next(buttons) or total<expected then return end
 for a,n in pairs(owed) do
  if wanted(n) and not seen[a] then return end
 end
 table.sort(parts)
 return slots,table.concat(parts,"|")
end
local function read(model,now)
 local slots,key=scan(model)
 if not slots then stable=nil return end
 if key~=stable then stable=key stableAt=now return end
 if now-stableAt<.65 then return end
 local names={}
 for _,slot in ipairs(slots) do
  table.insert(names,slot[1])
  if wanted(slot[1]) then return table.unpack(slot) end
 end
 status.Text=table.concat(names," + ")
 return false
end
local pending,started,last,observed,since=false,0,-100,nil,0
mode.Activated:Connect(function()
 if running or order then status.Text="Hentikan roll dulu" return end
 expected=3-expected
 mode.Text=expected.." slot"
 stable=nil
 persist()
end)
roll.Activated:Connect(function()
 if running then stop("Roll dihentikan") return end
 if not next(selected) then stop("Pilih minimal satu target") return end
 if order then status.Text="Menunggu konfirmasi" return end
 if auto and refresh() then stop("Target sudah tercapai") return end
 table.clear(owed)
 stable=nil
 since=os.clock()
 running=true
 refresh()
 status.Text="Memeriksa plot…"
end)
local function tickRoll()
 local plot
 for _,p in ipairs(plots:GetChildren()) do
  if p:GetAttribute("OwnerUserId")==player.UserId then plot=p break end
 end
 if not plot then stop("Plot belum tersedia") return end
 local prompt=plot.RollStation.Button.Press:FindFirstChild("RollPrompt")
 local model=result(plot)
 local now=os.clock()
 if pending then
  if now-started>12 then pending=false stop("Hasil belum terkonfirmasi • cek plot") return end
  if not model or model==pending then return end
 end
 if model~=observed then
  for a,n in pairs(owed) do
   if not purchased[a] and wanted(n) then stop("Target hilang • "..n) return end
  end
  observed=model table.clear(purchased) table.clear(owed) stable=nil since=now return
 end
 if now-since<.45 then return end
 if model then
  local n,t,b,anchor=read(model,now)
  if n==nil then
   status.Text="Memeriksa "..expected.." slot…"
   if now-since>14 then stop("Hasil belum lengkap. Cek jumlah slot.") end
   return
  end
  pending=false
  if n then
   if not auto then stop("Target • "..n.." / "..t) end
   if auto then
    if not near(b,cfg.BUY_DISTANCE) then stop("Dekati target • "..n) return end
    if result(plot)==model and b.ActionText=="Buy" and b.ObjectText:sub(1,1)=="$" then
     since=now
     stable=nil
     order={name=n,before=stock(n),time=now,model=model,anchor=anchor}
     fireproximityprompt(b)
     status.Text="Menunggu • "..n
    else stop("Cek harga • "..n) end
   end
   return
  end
 end
 if now-last<cfg.MIN_ROLL_GAP+.5 then return end
 if prompt and not prompt.Enabled and now-last<12 then return end
 if not near(prompt,cfg.ROLL_DISTANCE) then stop("Dekati tombol Roll di plot sendiri") return end
 if result(plot)~=model then return end
 pending=model or true
 started=now
 last=now
 status.Text="Menunggu hasil roll…"
 fireproximityprompt(prompt)
end
task.spawn(function()
while gui.Parent do
 if running or order then
  local ok,err=pcall(order and confirm or tickRoll)
  if not ok then order=nil stop("Roll berhenti • cek konsol") warn(err) end
 end
 task.wait(.2)
end
end)






