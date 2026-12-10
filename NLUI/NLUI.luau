-- NLUI 3.38 Diagnostic logger extension | identical Museo UI.
-- Local ModuleScript; Roblox asset URIs only; no HTTP, remote events, or downloaded code.
local NLUI={Version="3.38",Release="reference-universal-alpha",Build="3.38",IndependentHUD=true}
-- Shared shell typography; applied only when controls are created.
-- Use the user's local Museo Sans Cyrl 900 file, if installed.
-- A TTF is a face, not a FontFamily; create a local family manifest once.
local museoFamily
function NLUI.ResolveFontFamily(explicit)
    if type(explicit)=="string" and explicit~="" then return explicit end
    if museoFamily then return museoFamily end
    local family="rbxasset://fonts/families/SourceSansPro.json"
    pcall(function()
        if type(isfile)~="function" or type(getcustomasset)~="function" then return end
        local dir="NLUI/fonts/"
        local facePath
        for _,name in ipairs({"museosanscyrl-900.ttf","museosanscyrl-900(1).ttf"}) do
            if isfile(dir..name) then facePath=dir..name;break end
        end
        if facePath and type(writefile)=="function" then
            local ok,face=pcall(getcustomasset,facePath)
            if ok and type(face)=="string" and face~="" then
                -- Both style slots intentionally point at the supplied 900 face.
                local manifest={name="Museo Sans Cyrl 900",faces={
                    {name="Regular",weight=400,style="normal",assetId=face},
                    {name="Medium",weight=500,style="normal",assetId=face}
                }}
                local path=dir.."museosanscyrl-900-family.json"
                local saved=pcall(function()
                    writefile(path,game:GetService("HttpService"):JSONEncode(manifest))
                end)
                if saved then
                    local loaded,candidate=pcall(getcustomasset,path)
                    if loaded and type(candidate)=="string" and candidate~="" then
                        local valid=pcall(function() Font.new(candidate,Enum.FontWeight.Regular) end)
                        if valid then museoFamily=candidate;family=candidate;return end
                    end
                end
            end
        end
        for _,path in ipairs({"NLUI/fonts/museosanscyrl-light.json","neverlose_ui/fonts/mulish.json"}) do
            if isfile(path) then
                local ok,candidate=pcall(getcustomasset,path)
                if ok and type(candidate)=="string" and candidate~="" then family=candidate;break end
            end
        end
    end)
    return family
end
function NLUI.ApplyTextStyle(obj,palette,role)
    local heading=role=="heading" or role=="tab"
    local weight=heading and Enum.FontWeight.Medium or Enum.FontWeight.Regular
    obj.TextScaled=false
    obj.TextYAlignment=Enum.TextYAlignment.Center
    if not pcall(function() obj.FontFace=Font.new(palette.fontFamily or NLUI.ResolveFontFamily(),weight) end) then
        obj.Font=heading and Enum.Font.GothamMedium or Enum.Font.Gotham
    end
    return obj
end
-- Embedded popup artwork: one shared, self-contained decoder and local cache.
-- Optional published asset IDs for a standard Studio ModuleScript.
local iconMap,iconCache={},{}
function NLUI.SetIconAssets(map)
    iconMap=type(map)=="table" and table.clone(map) or {};table.clear(iconCache)
end
function NLUI.GetIconAsset(kind)
    if type(kind)~="string" or not kind:match("^[%w_]+$") then return nil end
    local value=iconMap[kind]
    if type(value)=="number" and value>0 then return "rbxassetid://"..tostring(value) end
    if type(value)=="string" and (value:match("^rbxassetid://%d+$") or value:match("^rbxasset://")) then return value end
    if iconCache[kind] then return iconCache[kind] end
    if type(getcustomasset)=="function" then
        for _,base in ipairs({"NLUI/icons/","./NLUI/icons/","icons/","./icons/"}) do
            local ok,uri=pcall(getcustomasset,base..kind..".png")
            if ok and type(uri)=="string" and uri~="" then iconCache[kind]=uri;return uri end
        end
    end
    return nil
end
NLUI._popupIconAsset=NLUI.GetIconAsset
-- PNG-only icons. Missing artwork stays blank; no generated backup geometry.
function NLUI.SetIconImage(image,kind,create)
    image.Image=NLUI.GetIconAsset(kind) or ""
end
function NLUI.IconImage(create,parent,kind,color,x,y,size,rotation)
    local image=create("ImageLabel",{Name="NLUIIcon",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(x,0,y,0),Size=UDim2.fromOffset(size,size),BackgroundTransparency=1,BorderSizePixel=0,Image="",ImageColor3=color,ScaleType=Enum.ScaleType.Fit,Rotation=rotation or 0,Active=false,ZIndex=parent.ZIndex+1},parent)
    NLUI.SetIconImage(image,kind,create)
    return image
end
function NLUI.BindIconCaption(obj,create)
    if obj:GetAttribute("NLUIIconCaptionBound") then return end
    obj:SetAttribute("NLUIIconCaptionBound",true)
    local icon,writing,displayed
    local function update()
        if writing or obj.Text==displayed then return end
        local caption=obj.Text;local source=caption;local kind,rotation,where
        if caption=="×" or caption=="✕" then kind="close";where=.5
        elseif caption=="↺" then kind="reset";where=.5
        elseif caption=="..." or caption=="…" then kind="more";where=.5
        elseif caption=="›" or caption=="▾" then kind="chevron";rotation=caption=="▾" and 90 or 0;where=.5
        elseif caption:match("%s*›$") then kind="chevron";where=1;caption=caption:gsub("%s*›$","")
        elseif caption:match("%s*▾$") then kind="chevron";rotation=90;where=1;caption=caption:gsub("%s*▾$","")
        elseif caption:match("%s*✓$") then kind="check";where=1;caption=caption:gsub("%s*✓$","")
        elseif caption:match("^✓%s*") then kind="check";where=0;caption=caption:gsub("^✓%s*","")
        elseif caption:match("^%+%s+") then kind="plus";where=0;caption=caption:gsub("^%+%s+","") end
        if not kind then displayed=nil;obj:SetAttribute("NLUI_IconRenderedText",nil);obj:SetAttribute("NLUI_IconSourceText",nil);if icon then icon.Visible=false end;return end
        if not icon then icon=NLUI.IconImage(create,obj,kind,obj.TextColor3,.5,.5,14,rotation) end
        NLUI.SetIconImage(icon,kind,create);icon.Rotation=rotation or 0;icon.Visible=true
        local size=kind=="more" and 18 or 14
        icon.Size=UDim2.fromOffset(size,size)
        icon.Position=UDim2.new(where,where==1 and -11 or where==0 and 10 or 0,.5,0)
        icon.ZIndex=obj.ZIndex+1;icon.ImageColor3=obj.TextColor3
        displayed=where==.5 and "" or (where==0 and "     "..caption or caption.."     ");obj:SetAttribute("NLUI_IconRenderedText",displayed);obj:SetAttribute("NLUI_IconSourceText",source);writing=true;obj.Text=displayed;writing=false
    end
    obj:GetPropertyChangedSignal("Text"):Connect(update)
    obj:GetPropertyChangedSignal("TextColor3"):Connect(function() if icon then icon.ImageColor3=obj.TextColor3 end end)
    obj:GetPropertyChangedSignal("ZIndex"):Connect(function() if icon then icon.ZIndex=obj.ZIndex+1 end end)
    update()
end

-- State-aware artwork: do not infer its palette role from matching RGB values.
local function paintAutoSaveIcon(button,palette)
    local enabled=button:GetAttribute("AutoSaveEnabled")==true
    local glyph=button:FindFirstChild("AutoSaveIcon")
    local halo=button:FindFirstChild("AutoSaveHalo")
    local color=enabled and palette.blue or palette.muted
    button.BackgroundTransparency=1
    button.TextColor3=color
    button.TextTransparency=enabled and 0 or .50
    if glyph then
        glyph.ImageColor3=color
        glyph.ImageTransparency=enabled and 0 or .57
    end
    if halo then
        halo.ImageColor3=palette.blue
        halo.Visible=enabled and halo.Image~=""
    end
end

local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
    local Theme = {
	Content = rgb(14, 16, 22),
	Group = rgb(17, 18, 25),
	Line = rgb(32, 34, 43),
	Field = rgb(24, 24, 36),
	FieldStroke = rgb(40, 42, 53),
	Label = rgb(198, 201, 210),
	Title = rgb(233, 235, 242),
	Dim = rgb(121, 125, 136),
	NavHeader = rgb(108, 113, 124),
	NavText = rgb(171, 175, 186),
	NavTextActive = rgb(235, 237, 247),
	NavIcon = rgb(145, 151, 164),
	NavIconActive = rgb(148, 167, 255),
	NavActive = rgb(43, 47, 53),
	SidebarEdge = rgb(31, 33, 41),
	SidebarTint = rgb(25, 27, 34),
	SidebarSeeThrough = 0.06,
	Logo = rgb(245, 247, 252),
	HeaderIcon = rgb(192, 196, 206),
	Button = rgb(148, 167, 255),
	ButtonHover = rgb(167, 181, 255),
	TabActive = rgb(43, 47, 53),
	KnobOff = rgb(129, 141, 153),
	TrackOff = rgb(5, 8, 15),
	KnobOn = rgb(250, 251, 255),
	TrackOn = rgb(148, 167, 255),
	TrackOnStroke = rgb(157, 175, 255),
	SliderTrack = rgb(34, 36, 45),
	SliderFill = rgb(148, 167, 255),
	SliderKnob = rgb(247, 249, 255),
	Value = rgb(171, 176, 188),
	Name = rgb(231, 234, 242),
	Link = rgb(148, 167, 255),
	Popup = rgb(21, 22, 30),
	PopupHover = rgb(37, 40, 51),
	LegacyBody = rgb(183,183,183),
	LegacyDetail = rgb(189,189,189),
	LegacyMotion = rgb(180,180,180),
	LegacyHelp = rgb(190,190,190),
	LegacyMuted = rgb(171,171,171),
	LegacyMinor = rgb(186,186,186),
	LegacyInfo = rgb(211,211,211),
	LegacyMapText = rgb(219,219,219),
	LegacyBright = rgb(238,238,238),
	LegacyInputText = rgb(230,230,230),
	LegacyButtonText = rgb(234,234,234),
	LegacyEditText = rgb(241,241,241),
	LegacyPathText = rgb(233,233,233),
	LegacyButton = rgb(36,36,36),
	LegacyButtonActive = rgb(72,72,72),
	LegacyEdit = rgb(27,27,27),
	LegacyPathAscend = rgb(44,44,44),
	LegacyPathDescend = rgb(38,38,38),
	LegacyPath = rgb(24,24,24),
	LegacyTile = rgb(17,17,17),
	LegacyDivider = rgb(55,55,55),
	LegacyFocus = rgb(20,20,20),
	BrandSurface = rgb(24,34,51),
	BrandText = rgb(221,235,255),
	BrandGradientEdge = rgb(200,208,225),
	BorderHighlight = rgb(67,72,86),
}
    local originalTheme=table.clone(Theme)
-- Pure helpers shared by production and tests.
local function cloneData(v,seen)
 if type(v)~="table" then return v end
 seen=seen or {};if seen[v] then error("Cyclic profile") end;seen[v]=true
 local out={};for k,item in pairs(v) do out[k]=cloneData(item,seen) end
 seen[v]=nil;return out
end
local function safeCall(fn,...)
 if type(fn)~="function" then return false,"Unsupported operation" end
 local ok,result,why=pcall(fn,...)
 if not ok then return false,tostring(result) end
 if result==false then return false,why or "Operation rejected" end
 return true,result,why
end
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
-- Shared slider appearance. Use actual screen dimensions, not scaled offset heights.
-- The hit target keeps its original size; painting never changes input or saved values.
local function sliderVisuals(create,host,palette,left,right)
 local rail=create("Frame",{Name="SliderRail",BackgroundColor3=palette.sliderTrack,BorderSizePixel=0,Active=false},host)
 local fill=create("Frame",{Name="SliderFill",BackgroundColor3=palette.sliderFill,BorderSizePixel=0,Active=false,Size=UDim2.fromScale(0,1)},rail)
 local knob=create("Frame",{Name="SliderKnob",BackgroundColor3=palette.sliderKnob,BorderSizePixel=0,Active=false,AnchorPoint=Vector2.new(.5,0)},host)
 rail:SetAttribute("NLUI_BackgroundRole","sliderTrack");fill:SetAttribute("NLUI_BackgroundRole","sliderFill");knob:SetAttribute("NLUI_BackgroundRole","sliderKnob")
 for _,part in ipairs({rail,fill,knob}) do create("UICorner",{CornerRadius=UDim.new(1,0)},part) end
 local ratio=0
 local function fitPixels()
  local size,pos=host.AbsoluteSize,host.AbsolutePosition
  if size.X<=0 or size.Y<=0 then return end
  local middle=pos.Y+size.Y*.5
  local railTop=math.floor(middle-2+.5)
  local knobTop=math.floor(middle-5+.5)
  rail.Position=UDim2.fromScale(left,(railTop-pos.Y)/size.Y)
  rail.Size=UDim2.fromScale(right-left,4/size.Y)
  knob.Size=UDim2.fromScale(10/size.X,10/size.Y)
  knob.Position=UDim2.fromScale(left+(right-left)*ratio,(knobTop-pos.Y)/size.Y)
 end
 local function paint(value)
  ratio=math.clamp(value,0,1)
  fill.Size=UDim2.fromScale(ratio,1)
  fill.Visible=ratio>0
  fitPixels()
 end
 host:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPixels)
 host:GetPropertyChangedSignal("AbsolutePosition"):Connect(fitPixels)
 host.AncestryChanged:Connect(fitPixels)
 paint(0)
 return paint,rail,fill,knob
end
-- Slider wheel support. No RenderStepped/Heartbeat or polling.
do
 local locks=setmetatable({},{__mode="k"})
 local UIS=game:GetService("UserInputService")
 local wheelTargets={};local wheelConnection
 local function routeWheel(input)
  if input.UserInputType~=Enum.UserInputType.MouseWheel or input.Position.Z==0 then return end
  local best,bestScore
  for _,entry in pairs(wheelTargets) do
   local score=entry.hit(input.Position)
   if score and (not bestScore or score>bestScore) then best,bestScore=entry,score end
  end
  if best then best.run(input.Position.Z) end
 end
 local function lock(frame)
  local entry=locks[frame]
  if entry then entry.count=entry.count+1;return end
  entry={count=1,previous=frame.ScrollingEnabled}
  locks[frame]=entry
  frame.ScrollingEnabled=false
  entry.connection=frame:GetPropertyChangedSignal("ScrollingEnabled"):Connect(function()
   if locks[frame]==entry and frame.ScrollingEnabled then
    frame.ScrollingEnabled=false
   end
  end)
 end
 local function unlock(frame)
  local entry=locks[frame];if not entry then return end
  entry.count=entry.count-1
  if entry.count==0 then
   locks[frame]=nil
   if entry.connection then entry.connection:Disconnect() end
   pcall(function() frame.ScrollingEnabled=entry.previous end)
  end
 end
 -- Share the same reference count between a hovered slider and a modal.
 function NLUI.LockScrollFrame(frame)
  assert(frame:IsA("ScrollingFrame"),"Expected ScrollingFrame")
  lock(frame)
  local active=true;local handle={}
  function handle:Disconnect()
   if not active then return end;active=false;unlock(frame)
  end
  return handle
 end
 -- Modal layers are siblings of scrollable content, not descendants of it.
 -- Collect once when a popup opens; restoration is idempotent and reference-counted.
 function NLUI.LockScrollFrames(...)
  local frames,seen={},{}
  local function add(frame)
   if frame:IsA("ScrollingFrame") and not seen[frame] then
    seen[frame]=true;frames[#frames+1]=frame;lock(frame)
   end
  end
  for i=1,select("#",...) do
   local root=select(i,...)
   if root then add(root);for _,obj in ipairs(root:GetDescendants()) do add(obj) end end
  end
  local active=true;local handle={}
  function handle:Disconnect()
   if not active then return end;active=false
   for _,frame in ipairs(frames) do unlock(frame) end;table.clear(frames);table.clear(seen)
  end
  return handle
 end
 local function nextValue(v,lo,hi,step,direction)
  local i=(v-lo)/step
  local index=direction>0 and math.floor(i+1e-8)+1 or math.ceil(i-1e-8)-1
  return math.clamp(lo+index*step,lo,hi)
 end
 -- Optional reusable adapter for developers who build their own GuiObject sliders.
 -- Get/Set are the existing value accessors; Gate can be a button whose Active state controls input.
 function NLUI.BindSliderWheel(target,o)
  if o.MouseWheel==false then return {Disconnect=function() end} end
  local lo,hi,step=o.Min,o.Max,o.Step or o.Increment or 1
  assert(finite(lo) and finite(hi) and finite(step) and hi>lo and step>0,"Invalid slider wheel range")
  assert(type(o.Get)=="function" and type(o.Set)=="function","Slider wheel requires Get and Set")
  local gate=o.Gate;local connections,watchers,frames={},{},{}
  local alive,hovered,locked=true,false,false
  local function clearLocks()
   locked=false
   for _,c in ipairs(watchers) do c:Disconnect() end;table.clear(watchers)
   for _,frame in ipairs(frames) do unlock(frame) end;table.clear(frames)
  end
  local function usable()
   if not alive or not target.Parent or gate and not gate.Active or o.IsEnabled and not o.IsEnabled() then return false end
   local node=target
   while node do
    if node:IsA("GuiObject") and not node.Visible or node:IsA("LayerCollector") and not node.Enabled then return false end
    node=node.Parent
   end
   return true
  end
  local function acquire()
   if locked or not hovered or not usable() then return end
   locked=true
   local function watch(signal,fn) watchers[#watchers+1]=signal:Connect(fn) end
   local function invalidate() if not usable() then hovered=false;clearLocks() end end
   local node=target
   while node do
    if node:IsA("GuiObject") then watch(node:GetPropertyChangedSignal("Visible"),invalidate)
    elseif node:IsA("LayerCollector") then watch(node:GetPropertyChangedSignal("Enabled"),invalidate) end
    if node:IsA("ScrollingFrame") then frames[#frames+1]=node;lock(node) end
    node=node.Parent
   end
   if gate then watch(gate:GetPropertyChangedSignal("Active"),invalidate) end
   watch(UIS.WindowFocusReleased,function() hovered=false;clearLocks() end)
  end
  local function add(signal,fn) connections[#connections+1]=signal:Connect(fn) end
  local handle={}
  function handle:Disconnect()
   if not alive then return end;alive=false;hovered=false;clearLocks()
   for _,c in ipairs(connections) do c:Disconnect() end;table.clear(connections)
   wheelTargets[handle]=nil
   if not next(wheelTargets) and wheelConnection then wheelConnection:Disconnect();wheelConnection=nil end
  end
  add(target.MouseEnter,function() hovered=true;acquire() end)
  add(target.MouseLeave,function() hovered=false;clearLocks() end)
  add(target.AncestryChanged,function() hovered=false;clearLocks() end)
  add(target.Destroying,function() handle:Disconnect() end)
  local function hit(pos)
   if not usable() then return nil end
   local depth=0;local node=target
   while node do
    if node:IsA("GuiObject") then
     depth+=1
     if node==target or node.ClipsDescendants then
      local a,b=node.AbsolutePosition,node.AbsoluteSize
      if b.X<=0 or b.Y<=0 or pos.X<a.X or pos.X>=a.X+b.X or pos.Y<a.Y or pos.Y>=a.Y+b.Y then return nil end
     end
    end
    node=node.Parent
   end
   return (hovered and 100000 or 0)+(o.Priority and o.Priority() or 0)*1000+target.ZIndex*10+depth
  end
  wheelTargets[handle]={hit=hit,run=function(direction)
   if hovered then acquire() end
   if o.IsDragging and o.IsDragging() then return end
   local v=o.Get();if not finite(v) then return end
   local n=nextValue(v,lo,hi,step,direction)
   if math.abs(n-v)>1e-10*math.min(1,step) then o.Set(n) end
  end}
  if not wheelConnection then wheelConnection=UIS.InputChanged:Connect(routeWheel) end
  return handle
 end
end
local function cleanName(name) return type(name)=="string" and #name>0 and #name<=64 and not name:find("[%c/\\]") and name~="." and name~=".." and name:match("%S")~=nil end
local function transaction(snapshot,validate,apply,target)
 local good,valid,why=pcall(validate,target)
 if not good or not valid then return false,tostring(good and why or valid) end
 local ok,before=pcall(snapshot);if not ok then return false,tostring(before) end
 local safe,result,reason=pcall(apply,target)
 if safe and result==true then return true end
 local restored,success,rollback=pcall(apply,before)
 local msg=tostring(safe and reason or result)
 if not restored or success~=true then msg=msg.."; rollback failed: "..tostring(restored and rollback or success) end
 return false,msg
end
local locales={}
function NLUI.RegisterLocale(name,strings)
 if type(name)~="string" or type(strings)~="table" then return false end
 local map={};for k,v in pairs(strings) do if type(k)~="string" or type(v)~="string" then return false end;map[k]=v end
 locales[name]=map;return true
end
function NLUI.Translate(locale,key)
 local map=locales[locale];if not map or type(key)~="string" then return key end
 if map[key] then return map[key] end
 for _,mark in ipairs({"›","▾","✓","•"}) do
  if key:sub(-#mark)==mark then
   local core,space=key:sub(1,-#mark-1):match("^(.-)(%s*)$")
   if core and map[core] then return map[core]..space..mark end
  end
 end
 local prefix=key:match("^%+%s+(.+)$");if prefix and map[prefix] then return "+ "..map[prefix] end
 local base=key:match("^(.-) settings$");if base and map[base] and locale=="RUS" then return "Настройки: "..map[base] end
 if key:upper()==key then
  local lower=key:lower();local title=lower:gsub("%a",string.upper,1)
  if map[title] or map[lower] then return map[title] or map[lower] end
 end
 return key
end
NLUI.RegisterLocale("RUS",{
 ["Interface ready"]="Интерфейс готов",
 ["   Back"]="   Назад",
 [" st."]=" ст.",
 ["%.1f s"]="%.1f с",
 ["3 sec"]="3 сек",
 ["5 sec"]="5 сек",
 ["8 sec"]="8 сек",
 ["ALL RIGHTS RESERVED BY THE OWNER vio.dev"]="ВСЕ ПРАВА ЗАЩИЩЕНЫ ВЛАДЕЛЬЦЕМ vio.dev",
 ["About"]="О скрипте",
 ["About this script"]="О скрипте",
 ["Accent color"]="Цвет акцента",
 ["Action failed"]="Сбой действия",
 ["Aimed target"]="Цель в прицеле",
 ["All"]="Все",
 ["All visual modules disabled."]="Все визуальные модули выключены.",
 ["Alpha"]="Альфа",
 ["Also targets Humanoid bots"]="Таргет и на ботах с Humanoid",
 ["Always third person"]="Всегда от 3 лица",
 ["Apply"]="Применить",
 ["Arcs"]="Дуги",
 ["Arcs + rings"]="Дуги + кольца",
 ["Aura look"]="Вид ауры",
 ["Aura on the targeted player"]="Аура на цели в прицеле",
 ["Aura power"]="Сила ауры",
 ["Aura style"]="Стиль таргета",
 ["B/W"]="Ч/Б",
 ["Big snowfall over the whole map"]="Крупный снег по всей карте",
 ["Black"]="Чёрный",
 ["Bloom and speed blur"]="Bloom и блюр на скорости",
 ["Bloom power"]="Сила bloom",
 ["Blue"]="Синий",
 ["Blueberry"]="Черника",
 ["Blur"]="Блюр",
 ["Bog bilberry"]="Голубика",
 ["Bot / Rig: "]="Бот / Rig: ",
 ["Bots and Rigs"]="Боты и Rig",
 ["Bottom"]="Внизу",
 ["Bottom left"]="Слева снизу",
 ["Bottom right"]="Справа снизу",
 ["Box"]="Рамка",
 ["Box on the part you aim at"]="Рамка на детали под прицелом",
 ["Box transparency"]="Прозрачность рамки",
 ["CAMERA"]="КАМЕРА",
 ["Camera"]="Камера",
 ["Camera bounce"]="Отставание камеры",
 ["Camera offset"]="Смещение камеры",
 ["Camera shake"]="Тряска камеры",
 ["Cancel"]="Отмена",
 ["Cannot change the scale on a mobile device: only 80% is available."]="Невозможно сменить масштаб на мобильном устройстве: доступно только 80%.",
 ["Cape"]="Плащ",
 ["Cape color"]="Цвет плаща",
 ["Center"]="Центр",
 ["Chams"]="Материалы",
 ["Character"]="Персонаж",
 ["Inventory"]="Инвентарь",
 ["Checking client environment"]="Проверка среды клиента",
 ["Cherry"]="Вишня",
 ["Choose the FOV that the player's limbs must fall into"]="Выберите нужный вам FOV, в который должны попадать конечности игрока",
 ["Cinema"]="Кино",
 ["Cinematic glow"]="Кино-свечение",
 ["Close"]="Закрыть",
 ["Cold"]="Холодная",
 ["Color"]="Цвет",
 ["Color grade"]="Цветокоррекция",
 ["Combat"]="Бой",
 ["Compact"]="Компактно",
 ["Cone of rays above the head"]="Конус из лучей над головой",
 ["Config «"]="Конфиг «",
 ["Configs"]="Конфиги",
 ["Continue"]="Продолжить",
 ["Couldn't create the NN-Project/music folder."]="Не удалось создать папку NN-Project/music.",
 ["Couldn't open file «"]="Не удалось открыть файл «",
 ["Crosshair"]="Прицел",
 ["Crosshair box"]="Рамка прицела",
 ["Crosshair square"]="Квадрат прицела",
 ["Crumbles into particles, no lightning"]="Рассыпается на частицы, без молнии",
 ["Custom FOV"]="Свой FOV",
 ["Custom."]="Кастом.",
 ["Dangerous impulse neutralized."]="Опасный импульс погашен.",
 ["Dawn"]="Рассвет",
 ["Day"]="День",
 ["Death for"]="Цели смерти",
 ["Death sound"]="Звук смерти",
 ["Death sound volume"]="Звук смерти (громкость)",
 ["Death: decay"]="Смерть: распад",
 ["Death: lightning"]="Смерть: молния",
 ["Default"]="По умолчанию",
 ["Delete"]="Удалить",
 ["Delete config «"]="Удалить конфиг «",
 ["Density"]="Плотность",
 ["Developers"]="Разработчики",
 ["Disable all"]="Отключить всё",
 ["Disconnecting..."]="Отключение...",
 ["Distance"]="Дистанция",
 ["Don't show again"]="Больше не показывать",
 ["Done"]="Готово",
 ["Duration (seconds)"]="Длительность (сек)",
 ["EFFECTS"]="ЭФФЕКТЫ",
 ["Effects"]="Эффекты",
 ["Enable FOV control"]="Включить управление FOV",
 ["Error"]="Ошибка",
 ["Error code: "]="Код ошибки: ",
 ["Errors are always shown"]="Ошибки видны всегда",
 ["FOV of this function"]="FOV этой функции",
 ["FOV value"]="Значение FOV",
 ["FX color"]="Цвет эффектов",
 ["Failed to apply «"]="Не удалось применить «",
 ["Failed to perform action «"]="Не удалось выполнить действие «",
 ["Feet ribbon, faces camera"]="Лента от ног, видна со всех сторон",
 ["File functions are unavailable in your executor, music won't work."]="Файловые функции недоступны в вашем executor, музыка работать не будет.",
 ["File system unavailable: configs are kept only until you rejoin the game."]="Файловая система недоступна: конфиги хранятся только до перезахода в игру.",
 ["Fireflies"]="Светлячки",
 ["Firefly color"]="Цвет светлячков",
 ["Flat ribbon from torso"]="Плоская лента от торса",
 ["Fog"]="Туман",
 ["Fog color"]="Цвет тумана",
 ["Fog power"]="Сила тумана",
 ["Footprints"]="Следы шагов",
 ["For «Custom.» mode"]="Для режима «Кастом.»",
 ["Fullbright"]="Полная яркость",
 ["Gear"]="Экипировка",
 ["Gemini (with dementia)"]="Gemini (с деменцией)",
 ["Glass tint"]="Прозрачность",
 ["Gloomy"]="Мрачная",
 ["Glow"]="Свечение",
 ["Glowing hat"]="Светящаяся шляпа",
 ["Glowing prints on the floor"]="Светящиеся отпечатки на полу",
 ["Gold"]="Золото",
 ["Gray"]="Серый",
 ["Green"]="Зелёный",
 ["HP + logs"]="HP + логи",
 ["HP, nick and Display Name on top"]="HP, ник и Display Name сверху",
 ["Hat"]="Шляпа",
 ["Hat height"]="Высота шляпы",
 ["Hat size"]="Размер шляпы",
 ["Heavy"]="Сильный",
 ["High"]="Высокая",
 ["Hit radius"]="Радиус попадания",
 ["Hit sound"]="Звук попадания",
 ["Hotkeys"]="Горячие клавиши",
 ["Hotkeys window"]="Окно горячих клавиш",
 ["I agree"]="Подтверждаю",
 ["Info popup"]="Информационное окно",
 ["Interface"]="Интерфейс",
 ["Interface color"]="Цвет интерфейса",
 ["Interface sounds"]="Звуки интерфейса",
 ["Interval"]="Интервал волн",
 ["Invalid value"]="Некорректное значение",
 ["Language"]="Язык",
 ["Left"]="Лево",
 ["Length"]="Длина",
 ["Lifetime"]="Время",
 ["Light"]="Лёгкий",
 ["Light blue"]="Голубой",
 ["Lightning near you"]="Молния рядом с вами",
 ["Lime"]="Лайм",
 ["Load"]="Загрузить",
 ["Loading"]="Загрузка",
 ["Loading assets and sounds: "]="Загрузка ассетов и звуков: ",
 ["Loading the script, this will take from 10 to 20 seconds. Please be patient."]="Загружаем скрипт, это займет от 10 до 20 секунд. Проявите терпение пожалуйста.",
 ["Locks the time"]="Фиксирует время",
 ["Logs only"]="Только логи",
 ["Look & position"]="Вид и позиция",
 ["Look of the second aura"]="Вид второй ауры",
 ["Low"]="Низкая",
 ["Material"]="Материал",
 ["Max distance to target"]="Макс. дистанция до цели",
 ["Max length, studs"]="Макс. длина, студы",
 ["Max range"]="Макс. дальность",
 ["Medium"]="Средний",
 ["Menu animations"]="Анимации меню",
 ["Menu scale"]="Масштаб меню",
 ["Menu style"]="Стиль меню",
 ["Merge two styles"]="Объединение двух стилей",
 ["Message description"]="Описание сообщения",
 ["Minecraft-style cross"]="Крестик в стиле Minecraft",
 ["Mint"]="Мята",
 ["Misc"]="Разное",
 ["Module failure"]="Сбой модуля",
 ["Module «%s» successfully %s."]="Модуль «%s» успешно %s.",
 ["Motion trails"]="Следы движения",
 ["Music"]="Музыка",
 ["Music player"]="Музыкальный плеер",
 ["Neon everywhere"]="Неон везде",
 ["Neon purple"]="Неон-фиолет",
 ["Neon ribbons behind hands and feet"]="Неоновые ленты за руками и ногами",
 ["New config name"]="Имя нового конфига",
 ["Next"]="Далее",
 ["Nick"]="Ник",
 ["Night"]="Ночь",
 ["Nightmode"]="Ночной режим",
 ["No configs yet. Enter a name on the right and press «Save»."]="Конфигов пока нет. Введите имя справа и нажмите «Сохранить».",
 ["No tracks"]="Нет треков",
 ["None"]="Нет",
 ["Nothing is playing"]="Ничего не играет",
 ["Notif. size"]="Размер увед.",
 ["Notif.: X"]="Увед.: X",
 ["Notif.: Y"]="Увед.: Y",
 ["Notification position"]="Положение уведомлений",
 ["Notification settings"]="Настройки уведомлений",
 ["Notifications"]="Уведомления",
 ["Off"]="Выкл",
 ["On"]="Вкл",
 ["One block on a hinge"]="Один блок, висит на шарнире",
 ["Only me"]="Только я",
 ["Only others"]="Только другие",
 ["Orange"]="Апельсин",
 ["Orb count"]="Количество шаров",
 ["Orbital aura"]="Орбитальная аура",
 ["Orbs"]="Орбиты",
 ["Orbs with ribbons that bounce as you walk"]="Шары с лентами, покачиваются при ходьбе",
 ["Other color"]="Цвет прочего",
 ["Overwrite"]="Переписать",
 ["Overwrite config «"]="Переписать конфиг «",
 ["Particle aura"]="Аура частиц",
 ["Particle burst and lightning"]="Разрыв на частицы и молния",
 ["Particles and glow"]="Частицы и свечение",
 ["Particles and glow around the body"]="Частицы и свечение вокруг тела",
 ["Pickaxe color"]="Цвет кирки",
 ["Picture"]="Картинка",
 ["Ping"]="Пинг",
 ["Pink"]="Розовый",
 ["Plan"]="Тариф",
 ["Play / pause"]="Играть / пауза",
 ["Playlist"]="Плейлист",
 ["Plays a sound when a player dies"]="Звук при смерти игрока",
 ["Plays when a target loses HP or by logs"]="Звук, когда у цели отнимается HP или по логам",
 ["Plays when you deal damage"]="Звук, когда вы наносите урон",
 ["Please wait"]="Подождите",
 ["Please wait, the script is still loading."]="Подождите, скрипт ещё загружается.",
 ["Position"]="Позиция",
 ["Position X"]="Позиция X",
 ["Position Y"]="Позиция Y",
 ["Potato mode"]="Режим картошки",
 ["Power"]="Сила",
 ["Power at speed"]="Сила на скорости",
 ["Presets"]="Пресеты",
 ["Presets and custom"]="Пресеты и кастом",
 ["Preview sound"]="Проверить звук",
 ["Previous"]="Назад",
 ["Protection from being flung off the map"]="Защита от выброса за карту",
 ["Purple"]="Фиолетовый",
 ["Quiet fast rain with sound"]="Тихий быстрый дождь со звуком",
 ["READ THIS"]="ПРОЧИТАЙТЕ",
 ["Radius, studs"]="Радиус, студы",
 ["Rain"]="Дождь",
 ["Rainbow"]="Радуга",
 ["Range"]="Дальность волн",
 ["Reacts to damage taken"]="Реакция на получаемый урон",
 ["Ready"]="Готово",
 ["Red"]="Красный",
 ["Remove NN-Project completely"]="Убрать NN-Project полностью",
 ["Repeat"]="Повтор",
 ["Reset camera"]="Сбросить камеру",
 ["Reset window"]="Сброс окна",
 ["Right"]="Право",
 ["Rings"]="Кольца",
 ["Ripples from steps, jumps and landings"]="Круги от шагов, прыжка и падения",
 ["Run"]="Запуск",
 ["SCREEN"]="ЭКРАН",
 ["SETTINGS"]="НАСТРОЙКИ",
 ["Save"]="Сохранить",
 ["Screen"]="Экран",
 ["Script loaded. Open the menu by clicking the NN-Hub watermark or pressing RightShift."]="Скрипт загружен. Меню открывается кликом по ватермарке NN-Hub или клавишей RightShift.",
 ["Script loaded. Open the menu by clicking the watermark or pressing RightShift."]="Скрипт загружен. Меню открывается кликом по ватермарке или клавишей RightShift.",
 ["Second style"]="Второй стиль",
 ["Seconds alive"]="Секунды жизни",
 ["Seconds between"]="Секунды между",
 ["See you next launch!"]="До следующего запуска!",
 ["See your body in first person"]="Видно своё тело от 1 лица",
 ["Seek (seconds)"]="Позиция (сек)",
 ["Select a config in the list first."]="Сначала выберите конфиг в списке.",
 ["Set crosshair FOV"]="Настроить FOV прицела",
 ["Setting failed"]="Сбой настройки",
 ["Settings"]="Настройки",
 ["Shifts the camera along X, Y and Z (won't pass through walls)"]="Сдвиг камеры по X, Y и Z (не проходит сквозь стены)",
 ["Show FPS"]="Показывать FPS",
 ["Show ping"]="Показывать пинг",
 ["Show plan"]="Показывать тариф",
 ["Show preview"]="Показать превью",
 ["Show time"]="Время показа",
 ["Show two aura styles at once"]="Показывать сразу два стиля ауры",
 ["Show your nickname"]="Показывать ваш ник",
 ["Size"]="Размер",
 ["Smooth, not in 1st person"]="Плавно, не от 1 лица",
 ["Snow"]="Снег",
 ["Snow level"]="Сила снега",
 ["Soft glowing lights around you"]="Мягкие огоньки вокруг игрока",
 ["Soft red"]="Нежный красный",
 ["Sound"]="Звук",
 ["Sound settings"]="Настройки звука",
 ["Sounds"]="Звуки",
 ["Speed"]="Скорость",
 ["Square"]="Квадрат",
 ["Square floating above surface"]="Квадрат парит над поверхностью",
 ["Square transparency"]="Прозрачность квадрата",
 ["Squeezes the image vertically"]="Сжимает картинку по вертикали",
 ["Startup notification"]="Уведомление при запуске",
 ["Stop"]="Стоп",
 ["Stretch res"]="Растяг экрана",
 ["Stretch: 0.50 - 1.00"]="Растяг: 0.50 - 1.00",
 ["Strips textures, only for you"]="Убирает текстуры, только у вас",
 ["Studs"]="Студы",
 ["Style"]="Стиль",
 ["Success, loading the script"]="Успешно, загружаю скрипт",
 ["Sunset"]="Закат",
 ["Surface"]="Поверхность",
 ["Swarm"]="Рой",
 ["System"]="Система",
 ["Target"]="Цель",
 ["Target card"]="Карточка цели",
 ["Target effect"]="Таргет-эффект",
 ["Target info"]="Инфо о цели",
 ["Target zone"]="Зона таргета",
 ["Template with code"]="Шаблон с кодом",
 ["Test"]="Проверка",
 ["Test decay"]="Тест распада",
 ["Test error"]="Тест ошибки",
 ["Test lightning"]="Тест молнии",
 ["Test notification"]="Тест уведомления",
 ["Test notification. Visual effects are working correctly."]="Тестовое уведомление. Визуальные эффекты работают корректно.",
 ["Test shake"]="Тест тряски",
 ["Tests"]="Тесты",
 ["The folder is empty. Put .mp3 or .ogg files here."]="Папка пуста. Положите сюда .mp3 или .ogg файлы.",
 ["Thick"]="Густой",
 ["Third-person camera"]="Камера от 3 лица",
 ["This is a test error: this is how module failure messages look."]="Это тестовая ошибка: так выглядят сообщения о сбоях модулей.",
 ["This is how notifications look."]="Так выглядят уведомления.",
 ["Time of day"]="Время суток",
 ["Tint color"]="Цвет тона",
 ["Top"]="Вверху",
 ["Top left"]="Слева сверху",
 ["Top right"]="Справа сверху",
 ["Track"]="Трек",
 ["Trail: feet"]="Трейл: от ног",
 ["Trail: torso"]="Трейл: от торса",
 ["Turn off visual modules"]="Выключить визуальные модули",
 ["Unavailable"]="Недоступно",
 ["Unknown artist"]="Автор не указан",
 ["Unload script"]="Выгрузить скрипт",
 ["VISUALS"]="ВИЗУАЛЫ",
 ["Value"]="Значение",
 ["Verifying data integrity"]="Проверяю цельность данных",
 ["Version "]="Версия ",
 ["Visuals"]="Визуалы",
 ["Vivid"]="Яркая",
 ["Volume"]="Громкость",
 ["WORLD"]="МИР",
 ["Walk waves"]="Волны при ходьбе",
 ["Warm"]="Тёплая",
 ["Watermark"]="Ватермарка",
 ["Weapon color"]="Цвет оружия",
 ["Weather & light"]="Погода и свет",
 ["Welcome back, "]="С возвращением, ",
 ["Welcome to..."]="Добро пожаловать в...",
 ["What counts as a hit"]="Что считать ударом",
 ["Which sound plays"]="Какой звук играет",
 ["White"]="Белый",
 ["Who it plays for"]="Для кого играет",
 ["Wide"]="Широко",
 ["Width"]="Ширина",
 ["Window position"]="Положение окна",
 ["Window size"]="Размер окна",
 ["Works in any game"]="Работает в любой игре",
 ["World"]="Мир",
 ["X · right"]="X · вправо",
 ["Y · up"]="Y · вверх",
 ["Yes"]="Да",
 ["Your body crumbles and returns"]="Ваше тело рассыпется и вернётся",
 ["Your executor has no getcustomasset, so files can't be played."]="В вашем executor нет getcustomasset, поэтому проиграть файлы не получится.",
 ["Z · forward"]="Z · вперёд",
 ["[NN-Project] Module error: "]="[NN-Project] Ошибка в модуле: ",
 ["config file is corrupted"]="файл конфига повреждён",
 ["disable"]="выключить",
 ["disabled"]="выключен",
 ["enable"]="включить",
 ["enabled"]="включён",
 ["off"]="нет",
 ["playlist"]="список",
 ["the great Chinese DeepSeek"]="великий китаец DeepSeek",
 ["this track"]="этот трек",
 ["your executor has no getcustomasset"]="в вашем executor нет getcustomasset",
 ["» already exists. Select it and press «Overwrite»."]="» уже есть. Выберите его и нажмите «Переписать».",
 ["» deleted."]="» удалён.",
 ["» loaded."]="» загружен.",
 ["» overwritten."]="» переписан.",
 ["» saved."]="» сохранён.",
 ["» with the current settings?"]="» текущими настройками?",
 ["»? This cannot be undone."]="»? Это нельзя отменить.",
 ["⛔ WARNING"]="⛔ ВНИМАНИЕ",
})
for k,v in pairs({
["TRAILS"]="СЛЕДЫ",
["AURAS"]="АУРЫ",
["ACCESSORIES"]="АКСЕССУАРЫ",
["CHAMS"]="МАТЕРИАЛЫ",
["WEATHER"]="ПОГОДА",
["LIGHTING"]="ОСВЕЩЕНИЕ",
["GROUND EFFECTS"]="ЭФФЕКТЫ ПОЛА",
["PERFORMANCE"]="ПРОИЗВОДИТЕЛЬНОСТЬ",
["AURA"]="АУРА",
["TARGET CARD"]="КАРТОЧКА ЦЕЛИ",
["DEATH EFFECTS"]="ЭФФЕКТЫ СМЕРТИ",
["HIT FEEDBACK"]="ОТКЛИК ПОПАДАНИЯ",
["POST-PROCESSING"]="ПОСТОБРАБОТКА",
["EFFECTS"]="ЭФФЕКТЫ",
["WATERMARK"]="ВАТЕРМАРКА",
["WINDOWS"]="ОКНА",
["PRIVACY"]="ПРИВАТНОСТЬ",
["CAMERA MOTION"]="ДВИЖЕНИЕ КАМЕРЫ",
["Torso trail"]="След от торса",
["Feet trail"]="След от ног",
["Trail length (studs)"]="Длина следа",
["Trail life (0.1 s)"]="Время жизни следа",
["Trail width (0.1 stud)"]="Ширина следа",
["Effect color"]="Цвет эффекта",
["Aura intensity"]="Интенсивность ауры",
["Orbit count"]="Количество орбит",
["Equipment color"]="Цвет экипировки",
["Material mode"]="Режим материалов",
["Shared material"]="Общий материал",
["Weapon material"]="Материал оружия",
["Weapon textures"]="Текстуры оружия",
["Weapon glow (%)"]="Свечение оружия (%)",
["Weapon reflection (%)"]="Отражение оружия (%)",
["Pickaxe material"]="Материал кирки",
["Pickaxe textures"]="Текстуры кирки",
["Pickaxe glow (%)"]="Свечение кирки (%)",
["Pickaxe reflection (%)"]="Отражение кирки (%)",
["Other material"]="Прочий материал",
["Other textures"]="Прочие текстуры",
["Other glow (%)"]="Прочее свечение (%)",
["Other reflection (%)"]="Прочее отражение (%)",
["Snow density"]="Плотность снега",
["Rain density"]="Плотность дождя",
["Weather mode"]="Режим погоды",
["Firefly size (%)"]="Размер светлячков (%)",
["Firefly height"]="Высота светлячков",
["Low graphics (shadows)"]="Упрощённые тени",
["Nightmode tint"]="Оттенок ночного режима",
["Nightmode brightness"]="Яркость ночного режима",
["Nightmode saturation"]="Насыщенность ночного режима",
["Fullbright tint"]="Оттенок полной яркости",
["Fullbright brightness"]="Интенсивность яркости",
["Fullbright contrast"]="Контраст полной яркости",
["Volume (%)"]="Громкость (%)",
["Preview"]="Предпросмотр",
["Tracks  ›"]="Треки  ›",
["Tracks"]="Треки",
["Color"]="Цвет",
["Tint"]="Оттенок",
["Original"]="Исходный",
["Shared color"]="Общий цвет",
["Per item"]="Для каждого",
["Shared (all items)"]="Общий для всех",
}) do locales.RUS[k]=v end
for k,v in pairs({
 ["CUSTOMIZATION"]="ОФОРМЛЕНИЕ",
 ["GAMEPLAY"]="ИГРОВОЙ ПРОЦЕСС",
 ["Miscellaneous"]="Разное",
 ["Interface settings"]="Настройки интерфейса",
 ["Hidden identity"]="Личность скрыта",
 ["Presets"]="Пресеты",
 ["Search presets"]="Поиск пресетов",
 ["Sort"]="Сортировка",
 ["Sort By"]="Сортировка",
 ["New"]="Создать",
 ["New preset"]="Новый пресет",
 ["Profile name"]="Название пресета",
 ["Confirm"]="Подтвердить",
 ["Unload"]="Выгрузить",
 ["INVENTORY CHANGER"]="ИНВЕНТАРЬ",["Skin"]="Облик",["Clothing"]="Одежда",["SKIN"]="ОБЛИК",["ACCESSORIES"]="АКСЕССУАРЫ",["CLOTHING"]="ОДЕЖДА",["Rotation diagnostic"]="Диагностика поворота",
 ["Inventory Changer · Skin"]="Инвентарь · Облик",["Inventory Changer · Accessories"]="Инвентарь · Аксессуары",["Inventory Changer · Clothing"]="Инвентарь · Одежда",
 ["INVENTORY CHANGER · SKIN"]="ИНВЕНТАРЬ · ОБЛИК",["INVENTORY CHANGER · ACCESSORIES"]="ИНВЕНТАРЬ · АКСЕССУАРЫ",["INVENTORY CHANGER · CLOTHING"]="ИНВЕНТАРЬ · ОДЕЖДА",
 ["Inventory Changer · Skin settings"]="Настройки облика",["Inventory Changer · Accessories settings"]="Настройки аксессуаров",["Inventory Changer · Clothing settings"]="Настройки одежды",
 ["Clothing Changer"]="Одежда",["Clothing changer"]="Одежда",["Clothing Changer settings"]="Настройки одежды",
 ["Catalog IDs or links"]="ID или ссылки",["IDs separated by comma"]="ID через запятую",["Detect asset types"]="Определить типы",["Detect & fill"]="Заполнить",["Apply clothing"]="Применить одежду",["Reset clothing"]="Сбросить одежду",
 ["Classic shirt ID"]="ID классической рубашки",["Classic pants ID"]="ID классических брюк",["Classic T-shirt ID"]="ID классической футболки",["3D T-shirt ID"]="ID 3D-футболки",["3D shirt ID"]="ID 3D-рубашки",["3D pants ID"]="ID 3D-брюк",["Jacket ID"]="ID куртки",["Sweater ID"]="ID свитера",["Shorts ID"]="ID шорт",["Left shoe ID"]="ID левой обуви",["Right shoe ID"]="ID правой обуви",["Dress or skirt ID"]="ID платья или юбки",
 ["Skin Changer"]="Облик персонажа",
 ["Skin changer"]="Облик персонажа",
 ["Skin Changer settings"]="Настройки облика",
 ["Accessory Changer"]="Аксессуары",
 ["Accessory effects"]="Эффекты аксессуаров",
 ["Accessory particles"]="Частицы аксессуаров",
 ["Accessory lighting"]="Свет аксессуаров",
 ["Accessory beams and trails"]="Лучи и шлейфы",
 ["Effects in Potato mode"]="Эффекты в режиме картошки",
 ["Accessory changer"]="Аксессуары",
 ["Accessory Changer settings"]="Настройки аксессуаров",
 ["Accessory user ID"]="ID игрока (аксессуары)",
 ["Apply accessories"]="Применить аксессуары",
 ["Apply skin"]="Применить облик",
 ["Bundle ID"]="ID комплекта",
 ["Bundle contents"]="Содержимое комплекта",
 ["Bundle overrides"]="Части комплекта",
 ["Bundle ID or link"]="ID или ссылка на комплект",
 ["Bundle ID or Marketplace link"]="ID или ссылка Marketplace",
 ["Search contents"]="Найти части",
 ["Search"]="Поиск",
 ["Copy"]="Копировать",
 ["Copy all IDs"]="Копировать всё",
 ["Use bundle in Inventory Changer"]="Использовать комплект",
 ["Use full bundle"]="Весь комплект",
 ["Skin user ID"]="ID игрока (облик)",
 ["Outfit ID"]="ID образа",
 ["Head asset ID"]="ID головы",
 ["Face asset ID"]="ID лица",
 ["Torso asset ID"]="ID торса",
 ["Left arm asset ID"]="ID левой руки",
 ["Right arm asset ID"]="ID правой руки",
 ["Left leg asset ID"]="ID левой ноги",
 ["Right leg asset ID"]="ID правой ноги",
 ["Asset IDs, comma separated"]="ID через запятую",
 ["Asset ID (0 = original)"]="ID (0 = исходный)",
 ["0 = from bundle"]="0 = из комплекта",
 ["Auto: "]="Авто: ",
 ["Original accessories"]="Исходные аксессуары",
 ["Keep"]="Сохранить",
 ["Hide"]="Скрыть",
 ["Apply"]="Применить",
 ["Restore default"]="Восстановить",
 ["Reset accessories"]="Сброс аксессуаров",
 ["Reset skin"]="Сброс облика",
 ["Status"]="Статус",
 ["Accessories"]="Аксессуары",
 ["Auras"]="Ауры",
 ["Aura"]="Аура",
 ["Bloom"]="Свечение",
 ["Bloom intensity"]="Интенсивность свечения",
 ["Bounce power"]="Сила покачивания",
 ["Camera motion"]="Движение камеры",
 ["Cape material"]="Материал плаща",
 ["Card X (0–200)"]="Карточка X (0–200)",
 ["Card Y (0–200)"]="Карточка Y (0–200)",
 ["Card scale (%)"]="Масштаб карточки (%)",
 ["Contrast amount"]="Уровень контраста",
 ["Death effects"]="Эффекты смерти",
 ["Death lightning"]="Молния при смерти",
 ["Death particles"]="Частицы при смерти",
 ["Death sound type"]="Тип звука смерти",
 ["Death targets"]="Цели эффекта смерти",
 ["Death volume (%)"]="Громкость смерти (%)",
 ["Decay test"]="Тест распада",
 ["Depth blur"]="Размытие глубины",
 ["Depth of field"]="Глубина резкости",
 ["Exposure"]="Экспозиция",
 ["Exposure amount"]="Уровень экспозиции",
 ["Fill transparency (%)"]="Прозрачность заливки (%)",
 ["First person body"]="Тело от первого лица",
 ["Ground effects"]="Эффекты на земле",
 ["Hat height (0.1 stud)"]="Высота шляпы (0,1)",
 ["Hat size (%)"]="Размер шляпы (%)",
 ["Hit feedback"]="Эффекты попадания",
 ["Hit feedback (preview only)"]="Попадания (предпросмотр)",
 ["Hit marker"]="Маркер попадания",
 ["Hit sound type"]="Тип звука попадания",
 ["Hit volume (%)"]="Громкость попадания (%)",
 ["Items"]="Элементы",
 ["Lighting"]="Освещение",
 ["Lightning test"]="Тест молнии",
 ["Local contrast"]="Локальный контраст",
 ["Merge styles"]="Объединить стили",
 ["NPC / rig visuals"]="Визуалы NPC",
 ["Effect primary"]="Основной цвет",
 ["Effect secondary"]="Второй цвет",
 ["Cape custom color"]="Цвет плаща (свой)",
 ["Weapon custom color"]="Цвет оружия (свой)",
 ["Pickaxe custom color"]="Цвет кирки (свой)",
 ["Other custom color"]="Другой цвет (свой)",
 ["Item color"]="Цвет предметов",["Item custom color"]="Цвет предметов (свой)",
 ["Item material"]="Материал предметов",["Item textures"]="Текстуры предметов",
 ["Item glow (%)"]="Свечение предметов (%)",["Item reflection (%)"]="Отражения предметов (%)",
 ["Grade tint mode"]="Режим оттенка",
 ["Outline transparency (%)"]="Прозрачность контура (%)",
 ["Performance"]="Производительность",
 ["Post-processing"]="Постобработка",
 ["Privacy"]="Приватность",
 ["Speed blur"]="Размытие скорости",
 ["Streamer mode"]="Режим стримера",
 ["Stretch factor"]="Коэффициент растяжения",
 ["Stretch resolution"]="Растяжение экрана",
 ["Target aura"]="Аура цели",
 ["Target range"]="Дальность цели",
 ["Target zone (%)"]="Зона цели (%)",
 ["Trails"]="Следы",
 ["View"]="Вид",
 ["Vignette"]="Виньетка",
 ["Vignette intensity"]="Сила виньетки",
 ["Watermark X"]="Ватермарка X",
 ["Watermark Y"]="Ватермарка Y",
 ["Watermark scale"]="Масштаб ватермарки",
 ["Wave interval (0.1 s)"]="Интервал волн (0,1 с)",
 ["Wave range (studs)"]="Радиус волн",
 ["Weather"]="Погода",
 ["Windows"]="Окна",
 ["X (0.1 stud)"]="X (0,1)",
 ["Y (0.1 stud)"]="Y (0,1)",
 ["Z (0.1 stud)"]="Z (0,1)",
 ["Menu key"]="Клавиша меню",
 ["Free cursor"]="Свободный курсор",
 ["Watermark transparency"]="Прозрачность ватермарки",
 ["Hotkeys transparency"]="Прозрачность хоткеев",
 ["Press a key"]="Нажми клавишу",
 ["Key unavailable"]="Клавиша недоступна",
 ["Anti-AFK"]="Анти-АФК",
 ["Reset menu key"]="Сброс клавиши",
 ["On"]="Вкл",
 ["Off"]="Выкл",
 ["A to Z"]="А — Я",
 ["Z to A"]="Я — А",
 ["Recently saved"]="Недавние",
 ["Oldest saved"]="Старые",
 ["No matching presets"]="Пресеты не найдены",
 ["Enter a bundle and press Search."]="Введи комплект и нажми «Поиск».",
 ["Loading bundle contents..."]="Загрузка частей комплекта…",
 ["Loading..."]="Загрузка…",
 ["Search the current Bundle ID first"]="Сначала найди текущий комплект",
 ["No supported body parts to use"]="Нет поддерживаемых частей тела",
 ["Full bundle selected; manual body IDs cleared. Apply skin when ready."]="Комплект выбран, ручные ID сброшены. Примени облик.",
 ["Copied bundle list"]="Список скопирован",
 ["Select / Ctrl+C to copy the ID"]="Выдели ID и нажми Ctrl+C",
 ["Clipboard unavailable; copy individual IDs from the list"]="Буфер недоступен. Копируй ID отдельно.",
 ["Logo"]="Логотип",
 ["Username"]="Имя игрока",
 ["Avatar"]="Аватар",
 ["IDs or 0 = hide"]="ID или 0 = скрыть",
 ["Empty = bundle; 0 = hide"]="Пусто = комплект; 0 = скрыть",
 ["Empty = original; 0 = hide"]="Пусто = оригинал; 0 = скрыть",
 ["Asset ID (empty = original)"]="ID (пусто = оригинал)",
 ["Framerate"]="Частота кадров",
 ["Delay"]="Задержка",
 ["Packet Loss"]="Потеря пакетов",
 ["Time"]="Время",
 ["About"]="О программе",
 ["Local interface / Showcase"]="Локальный интерфейс",
 ["Other color"]="Цвет предметов",
 ["Other material"]="Материал предметов",
 ["Other textures"]="Текстуры предметов",
 ["Other glow (%)"]="Свечение предметов (%)",
 ["Other reflection (%)"]="Отражения предметов (%)",
 ["Weapon color"]="Цвет оружия",
 ["Weapon material"]="Материал оружия",
 ["Weapon textures"]="Текстуры оружия",
 ["Weapon glow (%)"]="Свечение оружия (%)",
 ["Weapon reflection (%)"]="Отражения оружия (%)",
 ["Pickaxe color"]="Цвет кирки",
 ["Pickaxe material"]="Материал кирки",
 ["Pickaxe textures"]="Текстуры кирки",
 ["Pickaxe glow (%)"]="Свечение кирки (%)",
 ["Pickaxe reflection (%)"]="Отражения кирки (%)",
 ["Flat textures"]="Плоские текстуры",
 ["Time of day"]="Время суток",
 ["Game Time"]="Время игры",
 ["Settings"]="Настройки",
 ["Notification position"]="Положение уведомлений",
 ["Duration (seconds)"]="Длительность (сек.)",
 ["Notifications"]="Уведомления",
 ["Automatic Save"]="Автосохранение",
 ["Ready"]="Готово",
 ["Done"]="Готово",
 ["New Hotkey"]="Новая клавиша",
 ["Rebind Hotkey"]="Переназначить",
 ["All hotkeys"]="Все клавиши",
 ["Reset"]="Сбросить",
 ["Selected"]="Выбрано",
 ["selected"]="выбрано",
 ["Hat accessory IDs"]="ID аксессуаров головы",
 ["Hair accessory IDs"]="ID аксессуаров волос",
 ["Face accessory IDs"]="ID аксессуаров лица",
 ["Neck accessory IDs"]="ID аксессуаров шеи",
 ["Shoulders accessory IDs"]="ID аксессуаров плеч",
 ["Front accessory IDs"]="ID аксессуаров спереди",
 ["Back accessory IDs"]="ID аксессуаров спины",
 ["Waist accessory IDs"]="ID аксессуаров пояса",
 ["Rename"]="Переименовать",["Duplicate"]="Дублировать",["Delete"]="Удалить",["Rename preset"]="Переименование пресета",["Duplicate preset"]="Копия пресета",["Delete preset?"]="Удалить пресет?",["Confirm delete"]="Подтвердить удаление",["Save current"]="Сохранить текущий",["Cancel queued load"]="Отменить загрузку",["Load now"]="Загрузить сейчас",["Queue load"]="Отложить загрузку",["Sort  ›"]="Сортировка  ›",["Menu key settings"]="Клавиша меню",
}) do locales.RUS[k]=v end
NLUI.RegisterLocale("ENG",{})
-- Shared menu key validation and event-driven idle control.
function NLUI.MenuKeyAllowed(key)
 if not key or key==Enum.KeyCode.Unknown or key==Enum.KeyCode.Escape or key==Enum.KeyCode.Tab then return false end
 local name=key.Name
 return name=="Insert" or name=="Home" or name=="End" or name=="Delete" or name=="PageUp" or name=="PageDown" or name=="RightShift" or name=="LeftShift" or name:match("^F%d+$")~=nil or name:match("^[A-Z]$")~=nil or name:match("^Keypad%d$")~=nil
end
-- Own only the menu shortcuts; let Roblox own its camera and Shift Lock state.
function NLUI.CreateMenuInputController(services)
 local UIS,CAS,gui=services.input,services.actions,services.gui
 local action=services.actionName
 local bound,closed=false,false
 local lastCapture
 local api={}
 local function blocked() return UIS:GetFocusedTextBox()~=nil or gui.MenuIsOpen end
 local function reserved(key) return services.isReserved(key) end
 local function handle(input)
  if lastCapture==input then return end
  if services.isCapturing() then lastCapture=input;services.capture(input.KeyCode)
  else services.toggle() end
 end
 local function route(_,state,input)
  if closed or blocked() or not reserved(input.KeyCode) then return Enum.ContextActionResult.Pass end
  if state==Enum.UserInputState.Begin then handle(input) end
  return Enum.ContextActionResult.Sink
 end
 function api.Rebind()
  if closed then return false end
  if bound then CAS:UnbindAction(action);bound=false end
  local key=services.key()
  local ok=pcall(function()
   if key==Enum.KeyCode.Insert then
    CAS:BindActionAtPriority(action,route,false,Enum.ContextActionPriority.High.Value+1,key)
   else
    CAS:BindActionAtPriority(action,route,false,Enum.ContextActionPriority.High.Value+1,key,Enum.KeyCode.Insert)
   end
  end)
  bound=ok
  return ok
 end
 function api.InputBegan(input,processed)
  if closed or blocked() or input.UserInputType~=Enum.UserInputType.Keyboard then return end
  if bound and reserved(input.KeyCode) then return end
  if services.isCapturing() or (not processed and reserved(input.KeyCode)) then handle(input) end
 end
 function api.InputEnded(input) if lastCapture==input then lastCapture=nil end end
 function api.Destroy()
  if closed then return end;closed=true;lastCapture=nil
  if bound then CAS:UnbindAction(action);bound=false end
 end
 return api
end
-- Menu owns mouse behavior only while visible. Standalone Free cursor uses the
-- native modal override, leaving the game's camera/rotation mode untouched.
function NLUI.CreateMenuCursorController(services)
 local UIS=services.input
 local default=Enum.MouseBehavior.Default
 local visible,free,closed,focused=false,false,false,true
 local modal,applying,queued=false,false,false
 local savedBehavior,savedIcon
 local menuOwned,iconOwned=false,false
 local connections={}
 local api={}
 local function setModal(flag)
  if modal==flag then return end
  modal=flag;services.setModal(flag)
 end
 local function restoreMenu()
  if not menuOwned then return end
  menuOwned=false
  if UIS.MouseBehavior==default and savedBehavior~=nil then UIS.MouseBehavior=savedBehavior end
  savedBehavior=nil
 end
 local function restoreIcon()
  if not iconOwned then return end
  iconOwned=false
  if UIS.MouseIconEnabled and savedIcon~=nil then UIS.MouseIconEnabled=savedIcon end
  savedIcon=nil
 end
 local function step()
  if applying then return end
  applying=true
  local active=not closed and focused and not services.systemOpen()
  local menu=active and visible
  local standalone=active and not visible and free and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
  if not menu then
   -- Release the modal first so restoring the prior mode cannot be masked.
   if menuOwned then setModal(false);restoreMenu() end
  end
  if menu and not menuOwned then savedBehavior=UIS.MouseBehavior;menuOwned=true end
  setModal(menu or standalone)
  if menu then
   if UIS.MouseBehavior~=default then UIS.MouseBehavior=default end
  end
  if menu or standalone then
   if not iconOwned then savedIcon=UIS.MouseIconEnabled;iconOwned=true end
   if not UIS.MouseIconEnabled then UIS.MouseIconEnabled=true end
  else restoreIcon() end
  applying=false
 end
 local function changed()
  if closed or applying or queued or not focused or services.systemOpen() or not (visible or free) then return end
  if (not visible or UIS.MouseBehavior==default) and UIS.MouseIconEnabled then return end
  if not visible and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
  queued=true
  task.defer(function() queued=false;if not closed then step() end end)
 end
 connections[1]=UIS:GetPropertyChangedSignal("MouseBehavior"):Connect(changed)
 connections[2]=UIS:GetPropertyChangedSignal("MouseIconEnabled"):Connect(changed)
 connections[3]=UIS.InputEnded:Connect(function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton2 and (visible or free) then step() end
 end)
 connections[4]=UIS.InputBegan:Connect(function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton2 and free and not visible then step() end
 end)
 function api.Sync(flag,freeFlag)
  if closed then return end
  visible=flag==true
  if freeFlag~=nil then free=freeFlag==true end
  step()
 end
 function api.SetFree(flag) if closed then return end;free=flag==true;step() end
 function api.SetFocused(flag) if closed then return end;focused=flag==true;step() end
 function api.Destroy()
  if closed then return end
  closed=true;visible=false;free=false;step()
  for _,connection in ipairs(connections) do connection:Disconnect() end
  table.clear(connections)
 end
 return api
end
function NLUI.CreateIdleController(player,services,onError)
 local enabled,closed,busy=false,false,false
 local connection
 local function idle()
  if closed or not enabled or busy then return end
  local camera=services.workspace.CurrentCamera;if not camera then return end
  busy=true
  local virtualUser,frame,pressed
  local ok,err=pcall(function()
   virtualUser=services.virtualUser();frame=camera.CFrame
   virtualUser:Button2Down(Vector2.zero,frame);pressed=true;services.wait(1)
  end)
  local released,why=true,nil
  if pressed then released,why=pcall(function() virtualUser:Button2Up(Vector2.zero,frame) end) end
  busy=false
  if not closed and (not ok or not released) and onError then onError(tostring(err or why)) end
 end
 local api={}
 function api.Set(flag)
  if closed then return false end;enabled=flag==true
  if enabled and not connection then connection=player.Idled:Connect(idle)
  elseif not enabled and connection then connection:Disconnect();connection=nil end
  return true
 end
 function api.Destroy() api.Set(false);closed=true end
 return api
end
function NLUI.PointInWindow(window,x,y)
 if not window or not window.Parent or not window.Visible then return false end
 local p,s=window.AbsolutePosition,window.AbsoluteSize
 return x>=p.X and x<p.X+s.X and y>=p.Y and y<p.Y+s.Y
end

-- Shared NLE-style color editor. Input listeners live only as long as the popup.
function NLUI.ColorEditorHeight(allowAlpha,live)
 return 356+(allowAlpha and 20 or 0)+(live==false and 32 or 0)
end
function NLUI.BuildColorEditor(parent,create,palette,initial,config)
 config=config or {};local UIS=game:GetService("UserInputService")
 local h,s,v=initial:ToHSV();local allowAlpha=config.AllowAlpha==true;local a=allowAlpha and math.clamp(config.Alpha or 1,0,1) or 1
 local live=config.Live~=false;local top=config.Top or 44;local width=254;local rowY=top+280+(allowAlpha and 20 or 0)
 local function node(class,x,y,w,hh,props,p)
  props=props or {};props.Position=UDim2.fromOffset(x,y);props.Size=UDim2.fromOffset(w,hh);props.BorderSizePixel=0;props.ZIndex=24
  return create(class,props,p or parent)
 end
 local function fixed(obj) obj:SetAttribute("LegacyFixedColor",true);return obj end
 local function frame(x,y,w,hh,c,p) return fixed(node("Frame",x,y,w,hh,{BackgroundColor3=c},p)) end
 local function round(obj,r) create("UICorner",{CornerRadius=UDim.new(0,r)},obj) end
 local function text(class,x,y,w,hh,str,name,p)
  local props={Name=name,Text=str,TextSize=12,Font=Enum.Font.GothamMedium,TextColor3=palette.ink,BackgroundColor3=palette.field,BackgroundTransparency=class=="TextLabel" and 1 or 0}
  if class=="TextBox" then props.ClearTextOnFocus=false elseif class=="TextButton" then props.AutoButtonColor=true end
  local obj=node(class,x,y,w,hh,props,p);obj:SetAttribute("LegacyCustomControl",true);if class~="TextLabel" then round(obj,5) end;return obj
 end
 local sv=frame(12,top,width,width,Color3.new(1,1,1));sv.ClipsDescendants=true;round(sv,8)
 local gradient=create("UIGradient",{Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromHSV(h,1,1))},sv)
 local dark=frame(0,0,width,width,Color3.new(0,0,0),sv);round(dark,8);create("UIGradient",{Rotation=90,Transparency=NumberSequence.new(1,0)},dark)
 local cursor=frame(0,0,13,13,initial,sv);cursor.AnchorPoint=Vector2.new(.5,.5);cursor.ZIndex=26;round(cursor,7);fixed(create("UIStroke",{Color=Color3.new(1,1,1),Thickness=2},cursor))
 local hue=frame(12,top+264,width,8,Color3.new(1,1,1));round(hue,4)
 local stops={};for i=0,6 do stops[#stops+1]=ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,1,1)) end;create("UIGradient",{Color=ColorSequence.new(stops)},hue)
 local function marker(p,w,hh)
  local o=frame(0,0,w,hh,Color3.new(1,1,1),p);o.AnchorPoint=Vector2.new(.5,.5);o.ZIndex=26;round(o,5);fixed(create("UIStroke",{Color=Color3.new(1,1,1),Thickness=2},o));return o
 end
 local pin=marker(hue,7,15)
 local alphaRail,alphaGradient,alphaPin
 if allowAlpha then
  alphaRail=frame(12,top+284,width,8,Color3.new(1,1,1));alphaRail.Name="OpacityRail";round(alphaRail,4)
  local checker=NLUI.IconImage(create,alphaRail,"alpha_checker",Color3.new(1,1,1),.5,.5,8)
  checker:SetAttribute("LegacyFixedColor",true);checker.Size=UDim2.fromScale(1,1);checker.ScaleType=Enum.ScaleType.Tile;checker.TileSize=UDim2.fromOffset(8,8);checker.ZIndex=24
  alphaRail.ClipsDescendants=false
  local shade=frame(0,0,width,8,Color3.new(1,1,1),alphaRail);shade.ZIndex=25;round(shade,4)
  alphaGradient=create("UIGradient",{Transparency=NumberSequence.new(1,0)},shade)
  alphaGradient.Color=ColorSequence.new(initial,initial)
  alphaPin=marker(alphaRail,10,10)
 end
 local mode=text("TextButton",12,rowY,55,24,"HEX","ColorFormat")
 mode.TextXAlignment=Enum.TextXAlignment.Left
 local formatIcon=NLUI.IconImage(create,mode,"chevron",palette.ink,.85,.5,10,90)
 local sw=frame(74,rowY+5,14,14,initial);round(sw,4)
 local value=text("TextBox",93,rowY,allowAlpha and 94 or 137,24,"","ColorValue")
 value.TextSize=11
 local opacity
 if allowAlpha then opacity=text("TextBox",192,rowY,39,24,"","ColorOpacity");opacity.TextSize=11 end
 local reset=text("TextButton",236,rowY,30,24,"","ColorReset")
 local resetIcon=NLUI.IconImage(create,reset,"reset",palette.ink,.5,.5,16)
 local done
 if not live then done=text("TextButton",12,rowY+30,254,26,"Apply","ColorApply") end
 -- Dropdown opens upward above the input line, so it never increases popup height.
 local dropdown=node("Frame",12,rowY-80,74,76,{Name="ColorFormats",BackgroundColor3=palette.field,Visible=false,Active=true});dropdown.ZIndex=30;round(dropdown,6)
 local formats={};for i,name in ipairs({"HEX","RGB","HSV"}) do local b=text("TextButton",3,3+(i-1)*23,68,23,name,"Format"..name,dropdown);b.ZIndex=31;formats[name]=b end
 local held,target;local active=true;local format="HEX";local editing={};local committedH,committedS,committedV,committedA=h,s,v,a
 local function result() return Color3.fromHSV(h,s,v) end
 local function encode() return result():ToHex():upper()..(allowAlpha and string.format("%02X",math.floor(a*255+.5)) or "") end
 local last=encode();local lastDragCommit=-math.huge
 local function display()
  local c=result()
  if format=="RGB" then return string.format("%d, %d, %d",math.round(c.R*255),math.round(c.G*255),math.round(c.B*255)) end
  if format=="HSV" then return string.format("%.1f, %.1f, %.1f",h*360,s*100,v*100) end
  return "#"..encode()
 end
 local function sync()
  local c=result();gradient.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromHSV(h,1,1));cursor.Position=UDim2.fromScale(s,1-v);cursor.BackgroundColor3=c;pin.Position=UDim2.fromScale(h,.5);pin.BackgroundColor3=Color3.fromHSV(h,1,1);sw.BackgroundColor3=c;sw.BackgroundTransparency=1-a
  if alphaRail then alphaGradient.Color=ColorSequence.new(c,c);alphaGradient.Parent.BackgroundColor3=Color3.new(1,1,1);alphaPin.Position=UDim2.fromScale(a,.5);alphaPin.BackgroundColor3=c end
  if not editing[value] then value.Text=display() end
  if opacity and not editing[opacity] then opacity.Text=string.format("%d%%",math.round(a*100)) end
 end
 local function commit(force,drag)
  if not live and not force then return true end
  local key=encode();if key==last then return true end
  if drag and config.MinCommitInterval and os.clock()-lastDragCommit<config.MinCommitInterval then return true end
  lastDragCommit=os.clock()
  local ok,accepted=pcall(config.OnChange or function() end,result(),a,key)
  if not ok or accepted==false then h,s,v,a=committedH,committedS,committedV,committedA;sync();return false end
  last=key;committedH,committedS,committedV,committedA=h,s,v,a;return true
 end
 local function setColor(c,alpha) h,s,v=c:ToHSV();if allowAlpha and alpha~=nil then a=alpha end;sync();return commit(false) end
 local function parseValue(str)
  if format=="HEX" then
   str=str:gsub("%s",""):gsub("^#","");if not str:match("^%x+$") or (#str~=6 and not (allowAlpha and #str==8)) then return false end
   return setColor(Color3.fromRGB(tonumber(str:sub(1,2),16),tonumber(str:sub(3,4),16),tonumber(str:sub(5,6),16)),#str==8 and tonumber(str:sub(7,8),16)/255 or nil)
  end
  local x,y,z=str:match("^%s*([%d%.]+)%s*,%s*([%d%.]+)%s*,%s*([%d%.]+)%s*$");x,y,z=tonumber(x),tonumber(y),tonumber(z)
  if not x or not y or not z then return false end
  if format=="RGB" then if x>255 or y>255 or z>255 then return false end;return setColor(Color3.fromRGB(math.round(x),math.round(y),math.round(z))) end
  if x>360 or y>100 or z>100 then return false end;h,s,v=x/360,y/100,z/100;sync();return commit(false)
 end
 local function bindField(field,parse)
  field.Focused:Connect(function() editing[field]=field.Text end)
  field.FocusLost:Connect(function() local before=editing[field];editing[field]=nil;if active and before~=nil and before~=field.Text then parse(field.Text) end;if active then sync() end end)
 end
 bindField(value,parseValue)
 if opacity then bindField(opacity,function(str) local n=tonumber((str:gsub("%%",""):gsub("%s","")));if not n or n~=n or n<0 or n>100 then return false end;a=n/100;sync();return commit(false) end) end
 mode.Activated:Connect(function() dropdown.Visible=not dropdown.Visible end)
 for name,b in pairs(formats) do b.Activated:Connect(function() format=name;mode.Text=name;dropdown.Visible=false;sync() end) end
 reset.Activated:Connect(function() setColor(initial,allowAlpha and math.clamp(config.Alpha or 1,0,1) or 1) end)
 local function move(input)
  if not target then return end;local size,pos=target.AbsoluteSize,target.AbsolutePosition;if size.X<=0 or size.Y<=0 then return end
  local x=math.clamp((input.Position.X-pos.X)/size.X,0,1)
  if target==hue then h=x elseif target==alphaRail then a=x else s=x;v=1-math.clamp((input.Position.Y-pos.Y)/size.Y,0,1) end;sync();commit(false,true)
 end
 local rails={sv,hue};if alphaRail then rails[#rails+1]=alphaRail end
 for _,f in ipairs(rails) do
  local surface=fixed(create("TextButton",{Name="PickerInput",Text="",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=27,AutoButtonColor=false,Active=true,Selectable=false},f));surface:SetAttribute("LegacyPointerOnly",true)
  if f~=sv then surface.AnchorPoint=Vector2.new(0,.5);surface.Position=UDim2.fromScale(0,.5);surface.Size=UDim2.new(1,0,0,18) end
  surface.InputBegan:Connect(function(input) if not held and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then dropdown.Visible=false;held=input;target=f;move(input) end end)
 end
 local c1=UIS.InputChanged:Connect(function(i) if held and (i==held or held.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then move(i) end end)
 local c2=UIS.InputEnded:Connect(function(i) if held and (i==held or held.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseButton1) then move(i);held=nil;target=nil;if live then commit(true) end end end)
 local c3=UIS.WindowFocusReleased:Connect(function() local wasHeld=held;held=nil;target=nil;if wasHeld and live then commit(true) end end)
 parent.Destroying:Connect(function() active=false;held=nil;target=nil;c1:Disconnect();c2:Disconnect();c3:Disconnect() end)
 if done then done.Activated:Connect(function() if active and commit(true) and config.OnClose then config.OnClose() end end) end
 sync();return {Get=function() return result(),a,encode() end}
end

-- Independent, lazy audio. Asset sources must be explicit Roblox asset URIs/IDs.
function NLUI.AudioAsset(value)
 if type(value)=="number" and value>0 and value%1==0 and value<1e16 then return "rbxassetid://"..string.format("%.0f",value) end
 if type(value)=="string" and (value:match("^rbxassetid://%d+$") or value:match("^rbxasset://")) then return value end
 return nil
end
function NLUI.PreloadAssets(assets,callback)
 local cancelled=false;local list,seen={},{}
 for _,value in ipairs(assets or {}) do local uri=NLUI.AudioAsset(value);if uri and not seen[uri] then seen[uri]=true;list[#list+1]=uri end end
 local handle={};function handle:Cancel() cancelled=true end
 task.spawn(function()
  local provider=game:GetService("ContentProvider")
  for first=1,#list,8 do
   if cancelled then return end;local batch={};for i=first,math.min(first+7,#list) do batch[#batch+1]=list[i] end
   local ok,err=pcall(provider.PreloadAsync,provider,batch,function(uri,status) if not cancelled and callback then pcall(callback,uri,status) end end)
   if not ok and not cancelled and callback then pcall(callback,nil,err) end
  end
 end);return handle
end
function NLUI.CreateMusicPlayer(options)
 options=options or {};local tracks={};for _,entry in ipairs(options.Tracks or {}) do if type(entry)=="table" then local uri=NLUI.AudioAsset(entry.Id or entry.Asset);if uri then tracks[#tracks+1]={Name=tostring(entry.Name or uri),Asset=uri} end end end
 local M={Tracks=tracks,Index=1,Volume=math.clamp(tonumber(options.Volume) or .5,0,1),Speed=1,Repeat="Off",Alive=true};local sound,ended;local paused=false;local changed=Instance.new("BindableEvent");M.Changed=changed.Event
 local function emit() if M.Alive then changed:Fire() end end
 local function ensure()
  if sound then return sound end;sound=Instance.new("Sound");sound.Name="NLUI_Music";sound.Volume=M.Volume;sound.PlaybackSpeed=M.Speed;sound.Parent=game:GetService("SoundService")
  ended=sound.Ended:Connect(function() if not M.Alive then return end;if M.Repeat=="Track" then M:Play(M.Index) elseif M.Repeat=="Playlist" or M.Index<#tracks then M:Play(M.Index%#tracks+1) else emit() end end);return sound
 end
 function M:Play(index) if not self.Alive or not tracks[index or self.Index] then return false end;index=index or self.Index;local obj=ensure();paused=false;obj:Stop();self.Index=index;obj.SoundId=tracks[index].Asset;obj.TimePosition=0;obj:Play();emit();return true end
 function M:Toggle() if not self.Alive then return false end;if not sound then return self:Play() end;if sound.IsPlaying then sound:Pause();paused=true elseif paused then sound:Resume();paused=false else return self:Play() end;emit();return true end
 function M:Stop() paused=false;if sound then sound:Stop() end;emit() end
 function M:Seek(value) if not sound or not sound.IsLoaded or type(value)~="number" or value~=value then return false end;sound.TimePosition=math.clamp(value,0,sound.TimeLength);emit();return true end
 function M:SetVolume(value) if type(value)~="number" or value~=value then return false end;self.Volume=math.clamp(value,0,1);if sound then sound.Volume=self.Volume end;emit();return true end
 function M:SetSpeed(value) if type(value)~="number" or value~=value then return false end;self.Speed=math.clamp(value,.5,2);if sound then sound.PlaybackSpeed=self.Speed end;emit();return true end
 function M:SetRepeat(value) if value~="Off" and value~="Track" and value~="Playlist" then return false end;self.Repeat=value;emit();return true end
 function M:GetState() return {Index=self.Index,Name=tracks[self.Index] and tracks[self.Index].Name or "No tracks",Playing=sound~=nil and sound.IsPlaying,Position=sound and sound.TimePosition or 0,Duration=sound and sound.TimeLength or 0,Volume=self.Volume,Speed=self.Speed,Repeat=self.Repeat} end
 function M:Destroy() if not self.Alive then return end;self.Alive=false;if ended then ended:Disconnect() end;if sound then sound:Destroy();sound=nil end;changed:Destroy() end
 return M
end

local customThemes={}
function NLUI.RegisterTheme(name,roles)
 if type(name)~="string" or name=="" or type(roles)~="table" or ({Graphite=true,Charcoal=true,Midnight=true,Porcelain=true})[name] then return false,"Invalid theme" end
 local out={}
 for key,value in pairs(roles) do
  if typeof(originalTheme[key])~="Color3" or typeof(value)~="Color3" then return false,"Invalid theme role: "..tostring(key) end
  out[key]=value
 end
 customThemes[name]=out;return true
end
local function knownTheme(name) return ({Graphite=true,Charcoal=true,Midnight=true,Porcelain=true})[name]==true or customThemes[name]~=nil end
function NLUI.ListThemes()
 local out={"Graphite","Charcoal","Midnight","Porcelain"};for k in pairs(customThemes) do out[#out+1]=k end;table.sort(out);return out
end

-- A project-scoped JSON store. The host can inject a filesystem; Studio can
-- instead supply its own storage adapter (for example a server-owned store).
function NLUI.ConfigPath(projectId)
 if type(projectId)~="string" or #projectId>64 or not projectId:match("^[%w_%-]+$") then return nil,"Invalid project ID" end
 return "NLUI/configs/"..projectId..".json"
end
function NLUI.CreateJsonStorage(projectId,io)
 local path,err=NLUI.ConfigPath(projectId);if not path then return nil,err end
 io=io or {};local read,write,encode,decode=io.read,io.write,io.encode,io.decode
 if type(read)~="function" or type(write)~="function" or type(encode)~="function" or type(decode)~="function" then return nil,"Storage IO unavailable" end
 local function readBytes(p) local ok,v=pcall(read,p);return ok and type(v)=="string" and v or nil end
 local function parse(bytes)
  if not bytes or #bytes>4000000 then return nil end
  local ok,v=pcall(decode,bytes)
  if not ok or type(v)~="table" or v.version~=1 or type(v.profiles)~="table" or type(v.preferences)~="table" then return nil end
  for name,profile in pairs(v.profiles) do if not cleanName(name) or type(profile)~="table" then return nil end end
  if v.pending and not v.profiles[v.pending] then v.pending=nil end
  if v.preferences.lastSelectedPreset~=nil and (not cleanName(v.preferences.lastSelectedPreset) or not v.profiles[v.preferences.lastSelectedPreset]) then v.preferences.lastSelectedPreset=nil end
  return v
 end
 local primary,backup=readBytes(path),readBytes(path..".bak")
 local state=parse(primary) or parse(backup) or {version=1,profiles={},preferences={}}
 local function exists(p) if type(io.exists)~="function" then return false end;local ok,v=pcall(io.exists,p);return ok and v==true end
 local blocked=(primary~=nil or backup~=nil or exists(path) or exists(path..".bak")) and not parse(primary) and not parse(backup)
 local busy=false
 local function commit(fn)
  if blocked then return false,"Invalid config store; preserve and repair the original files" end
  if busy then return false,"Storage busy" end;busy=true
  local good,result,why=pcall(function()
   local nextState=cloneData(state);local ok,msg=fn(nextState);if ok~=true then return false,msg end
   local bytes=encode(nextState);if type(bytes)~="string" or not parse(bytes) then return false,"Invalid encoded store" end
   if io.ensure then local ready=io.ensure("NLUI/configs");if ready~=true then return false,"Config folder unavailable" end end
   local old=readBytes(path)
   if parse(old) then if write(path..".bak",old)==false or readBytes(path..".bak")~=old then return false,"Backup failed" end end
   if write(path,bytes)==false or readBytes(path)~=bytes then return false,"Write verification failed" end
   state=nextState;return true,msg
  end)
  busy=false;if not good then return false,tostring(result) end;return result,why
 end
 local api={path=path}
 function api.list() local out={};for name,p in pairs(state.profiles) do out[#out+1]={name=name,updated=p.updated} end;return out end
 function api.load(name) return cloneData(state.profiles[name]) end
 function api.save(name,p) if not cleanName(name) or type(p)~="table" then return false,"Invalid profile" end;return commit(function(s) s.profiles[name]=cloneData(p);s.preferences.lastSelectedPreset=name;return true end) end
 function api.rename(old,new,duplicate) return commit(function(s) if not cleanName(new) or not s.profiles[old] or s.profiles[new] then return false,"Invalid or duplicate name" end;s.profiles[new]=cloneData(s.profiles[old]);if not duplicate then s.profiles[old]=nil;if s.pending==old then s.pending=new end;if s.preferences.lastSelectedPreset==old then s.preferences.lastSelectedPreset=new end end;return true end) end
 function api.delete(name) return commit(function(s) if not s.profiles[name] then return false,"Unknown preset" end;s.profiles[name]=nil;if s.pending==name then s.pending=nil end;if s.preferences.lastSelectedPreset==name then s.preferences.lastSelectedPreset=nil end;return true end) end
 function api.queue(name) return commit(function(s) if not s.profiles[name] then return false,"Unknown preset" end;s.pending=name;return true end) end
 function api.cancel() return commit(function(s) s.pending=nil;return true end) end
 function api.getPending() return state.pending end
 function api.getPreference(key) return cloneData(state.preferences[key]) end
 function api.setPreference(key,value) return commit(function(s) s.preferences[key]=cloneData(value);return true end) end
 return api
end
function NLUI.CreatePresetRecall(storage)
 storage=storage or {}
 local M={}
 function M.Last()
  local ok,name=safeCall(storage.getPreference,"lastSelectedPreset")
  return ok and cleanName(name) and name or nil
 end
 function M.Remember(name)
  if not cleanName(name) or type(storage.setPreference)~="function" then return true end
  if M.Last()==name then return true end
  local ok,result,why=safeCall(storage.setPreference,"lastSelectedPreset",name)
  return ok and result==true,why or result
 end
 function M.Rename(old,new)
  if M.Last()==old then return M.Remember(new) end
  return true
 end
 function M.Delete(name)
  if M.Last()~=name then return true end
  local ok,result,why=safeCall(storage.setPreference,"lastSelectedPreset",nil)
  return ok and result==true,why or result
 end
 function M.Startup(queued)
  if cleanName(queued) then return queued,true end
  return M.Last(),false
 end
 return M
end
function NLUI.EnsureConfigFolder()
 if type(isfolder)~="function" or type(makefolder)~="function" then return false end
 for _,path in ipairs({"NLUI","NLUI/configs"}) do
  local ok,exists=pcall(isfolder,path);if not ok then return false end
  if not exists then local made,result=pcall(makefolder,path);if not made or result==false then return false end;local check,yes=pcall(isfolder,path);if not check or not yes then return false end end
 end
 return true
end
function NLUI.CreateLocalStorage(projectId)
 if type(readfile)~="function" or type(writefile)~="function" or type(isfolder)~="function" or type(makefolder)~="function" then return nil,"Local storage unavailable" end
 local http=game:GetService("HttpService")
 return NLUI.CreateJsonStorage(projectId,{read=readfile,write=writefile,exists=isfile,ensure=NLUI.EnsureConfigFolder,encode=function(v) return http:JSONEncode(v) end,decode=function(v) return http:JSONDecode(v) end})
end

    local function themeFor(style)
        local Theme=table.clone(originalTheme)
        if style.theme=="Charcoal" then
            Theme.Content=rgb(25,26,28);Theme.Group=rgb(20,21,23);Theme.Field=rgb(34,35,38);Theme.SidebarTint=rgb(31,32,35);Theme.NavActive=rgb(46,47,51);Theme.Line=rgb(43,44,48);Theme.Popup=Theme.Group
        elseif style.theme=="Midnight" then
            Theme.Content=rgb(13,17,25);Theme.Group=rgb(17,22,32);Theme.Field=rgb(24,30,43);Theme.SidebarTint=rgb(19,25,36);Theme.NavActive=rgb(34,43,59);Theme.Line=rgb(32,40,54);Theme.Popup=Theme.Group
        elseif style.theme=="Porcelain" then
            Theme.Content=rgb(235,235,234)
            Theme.Group=rgb(228,228,227)
            Theme.Line=rgb(195,196,197)
            Theme.Field=rgb(215,216,218)
            Theme.Label=rgb(83,84,87)
            Theme.Title=rgb(37,38,41)
            Theme.Dim=rgb(104,105,108)
            Theme.NavHeader=rgb(106,107,111)
            Theme.NavText=rgb(91,92,96)
            Theme.NavTextActive=rgb(31,32,35)
            Theme.NavIcon=rgb(110,111,115)
            Theme.NavActive=rgb(204,205,207)
            Theme.SidebarTint=rgb(221,221,219)
            Theme.Logo=rgb(44,45,48)
            Theme.HeaderIcon=rgb(82,83,86)
            Theme.KnobOff=rgb(253,253,253)
            Theme.TrackOff=rgb(193,194,196)
            Theme.KnobOn=rgb(250,251,255)
            Theme.SliderKnob=rgb(247,249,255)
            Theme.Value=rgb(79,80,84)
            Theme.Name=rgb(41,42,45)
            Theme.Popup=rgb(231,232,233)
            Theme.LegacyBody=rgb(84,85,89)
            Theme.LegacyDetail=rgb(92,93,97)
            Theme.LegacyMotion=rgb(96,97,101)
            Theme.LegacyHelp=rgb(88,89,93)
            Theme.LegacyMuted=rgb(101,102,106)
            Theme.LegacyMinor=rgb(94,95,99)
            Theme.LegacyInfo=rgb(67,68,72)
            Theme.LegacyMapText=rgb(55,56,60)
            Theme.LegacyBright=rgb(42,43,46)
            Theme.LegacyInputText=rgb(48,49,52)
            Theme.LegacyButtonText=rgb(46,47,50)
            Theme.LegacyEditText=rgb(39,40,43)
            Theme.LegacyPathText=rgb(47,48,51)
            Theme.LegacyButton=rgb(213,214,215)
            Theme.LegacyButtonActive=rgb(187,189,193)
            Theme.LegacyEdit=rgb(220,221,222)
            Theme.LegacyPathAscend=rgb(198,200,203)
            Theme.LegacyPathDescend=rgb(207,209,211)
            Theme.LegacyPath=rgb(216,217,219)
            Theme.LegacyTile=rgb(225,226,227)
            Theme.LegacyDivider=rgb(192,193,195)
            Theme.LegacyFocus=rgb(218,219,220)
            Theme.BrandSurface=rgb(208,211,217)
            Theme.BrandText=rgb(63,71,90)
            Theme.BrandGradientEdge=rgb(145,151,163)
            Theme.BorderHighlight=rgb(164,168,175)
        end
        Theme.TabActive=Theme.NavActive
        if style.theme~="Graphite" then
            Theme.FieldStroke=Theme.Line:Lerp(Theme.Label,.12)
            Theme.SliderTrack=Theme.Line
            Theme.SidebarEdge=Theme.Line
            Theme.PopupHover=Theme.NavActive
        end
        if customThemes[style.theme] then for k,v in pairs(customThemes[style.theme]) do Theme[k]=v end end
        local hex=style.accent
        if type(hex)=="string" and hex:match("^%x%x%x%x%x%x$") then
            local color=rgb(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16))
            local opacity=math.clamp(tonumber(style.accentOpacity) or 1,0,1)
            color=Theme.Button:Lerp(color,opacity)
            for _,key in ipairs({"Button","TrackOn","SliderFill","Link","NavIconActive"}) do Theme[key]=color end
            Theme.TrackOnStroke=color:Lerp(Color3.new(1,1,1),.15);Theme.ButtonHover=color:Lerp(Color3.new(1,1,1),.15)
        end
        return Theme
    end
    local function paletteFor(Theme) return {base=Theme.Content,rail=Theme.SidebarTint,card=Theme.Group,
        field=Theme.Field,line=Theme.Line,ink=Theme.Title,muted=Theme.Label,
        blue=Theme.Button,selection=Theme.NavActive,mint=Theme.Title.R<.5 and rgb(27,120,68) or rgb(52,199,114),
        amber=Theme.Title.R<.5 and rgb(145,90,22) or rgb(247,191,113),danger=Theme.Title.R<.5 and rgb(162,49,53) or rgb(255,183,184),
        trackOff=Theme.TrackOff,trackOn=Theme.TrackOn,knobOff=Theme.KnobOff,knobOn=Theme.KnobOn,
        sliderTrack=Theme.SliderTrack,sliderFill=Theme.SliderFill,sliderKnob=Theme.SliderKnob,
        fieldStroke=Theme.FieldStroke,navIcon=Theme.NavIcon,navIconActive=Theme.NavIconActive,section=Theme.NavHeader}
    end

-- CoreHost: independent, cooperative, core-first scheduler for Roblox Studio.
-- Callbacks must not yield. Optional work never runs before the core callback.
local CoreHost = {}
CoreHost.__index = CoreHost
function CoreHost.new(options)
    options = options or {}
    assert(type(options.step) == 'function', 'step required')
    return setmetatable({step=options.step, budget=options.budget or .002, interval=options.interval or .1,
        clock=options.clock or os.clock, nextAt=0, jobs={}, stats={frames=0,skipped=0,coreMs=0,optionalMs=0,errors=0},
        alive=true, running=false}, CoreHost)
end
function CoreHost:add(name, callback)
    assert(type(callback)=='function' and self.alive)
    local entry={name=name,callback=callback,alive=true}
    table.insert(self.jobs,entry)
    return function() entry.alive=false end
end
function CoreHost:tick(dt)
    if not self.alive or self.running then return end
    self.running=true
    local start=self.clock()
    local ok,err=pcall(self.step,dt)
    local after=self.clock()
    local s=self.stats; s.frames=s.frames+1; s.coreMs=(after-start)*1000
    s.optionalMs=0
    if not ok then s.errors=s.errors+1; self.lastError=err; self.running=false; return end
    if self.alive and after>=self.nextAt then
        self.nextAt=after+self.interval
        if after-start>=self.budget then s.skipped=s.skipped+1
        else
            -- Round-robin prevents starvation of the last optional job.
            local n=#self.jobs; local visited=0
            while visited<n and self.alive do
                if self.clock()-start>=self.budget then s.skipped=s.skipped+1;break end
                self.cursor=(self.cursor or 0)%n+1
                local job=self.jobs[self.cursor];visited=visited+1
                if job.alive then
                    local good,why=pcall(job.callback,dt,math.max(0,self.budget-(self.clock()-start)))
                    if not good then job.alive=false;s.errors=s.errors+1;self.lastError=why end
                end
            end
            s.optionalMs=(self.clock()-after)*1000
        end
    end
    self.running=false
end
function CoreHost:start(signal)
    assert(self.alive,'destroyed')
    if not self.connection then self.connection=signal:Connect(function(dt) self:tick(dt) end) end
end
function CoreHost:destroy()
    self.alive=false
    if self.connection then self.connection:Disconnect();self.connection=nil end
    self.jobs={}
end



-- Diagnostic-only per-scope elapsed-time logger. Frame delta is NOT CPU time.
local function createCpuLog(projectId, state)
 if type(projectId)~="string" or not projectId:match("^[%w_%-]+$") or #projectId>64 then return nil,"Invalid project ID" end
 if type(writefile)~="function" or type(makefolder)~="function" then return nil,"Local diagnostic storage unavailable" end
 local dir="NLUI/logs/"..projectId.."_cpu"
 for _,path in ipairs({"NLUI","NLUI/logs",dir}) do
  if not (type(isfolder)=="function" and isfolder(path)) then
   local ok,err=pcall(makefolder,path);if not ok and not (type(isfolder)=="function" and isfolder(path)) then return nil,tostring(err) end
  end
 end
 local http=game:GetService("HttpService") -- JSON encoding only; no HTTP requests.
 local engineStats=game:GetService("Stats")
 -- Bounded histogram: percentiles are bucket upper bounds, not exact samples.
 local edges={.01,.025,.05,.1,.2,.5,1,2,4,8,16,33.3,66.7,100,250,500,1000}
 local function recordHistogram(hist,ms)
  local lo,hi=1,#edges+1
  while lo<hi do local mid=math.floor((lo+hi)/2);if mid<=#edges and ms<=edges[mid] then hi=mid else lo=mid+1 end end
  hist[lo]=(hist[lo] or 0)+1
 end
 local function quantile(hist,n,q,maxMs)
  if n==0 then return nil end
  local rank=math.ceil(n*q);local seen=0
  for i=1,#edges+1 do seen=seen+(hist[i] or 0);if seen>=rank then return math.min(edges[i] or maxMs,maxMs) end end
  return maxMs
 end
 local function denseHistogram(hist)
  local out={};for i=1,#edges+1 do out[i]=hist[i] or 0 end;return out
 end
 local log={alive=true,scopes={},skips={},frames=0,frameSum=0,framePeak=0,slow16=0,slow33=0,seq=0,started=os.clock(),session=tostring(os.time()).."_"..tostring(math.floor(os.clock()*1000000)),lastWriteMs=0,spikes={},droppedSpikes=0,frameSpikes={},droppedFrameSpikes=0,frameId=0,heapSamples={},nextHeap=0,sessionStart=os.clock(),frameHistogram={},previousFlush=nil,heapPrev=nil}
 function log:spike(name,ms)
  local isFrame=name=="frame.delta";local target=isFrame and self.frameSpikes or self.spikes
  if #target>=256 then if isFrame then self.droppedFrameSpikes+=1 else self.droppedSpikes+=1 end;return end
  target[#target+1]={scope=name,ms=ms,t_s=os.clock()-self.sessionStart,frame=self.frameId}
 end
 function log:mark(name,seconds,ok)
  if not self.alive or not finite(seconds) or seconds<0 then return end
  local v=self.scopes[name]
  if not v then v={name=name,calls=0,total_ms=0,max_ms=0,over_2ms=0,over_8ms=0,errors=0,histogram={}};self.scopes[name]=v end
  local ms=seconds*1000;v.calls=v.calls+1;v.total_ms=v.total_ms+ms;v.max_ms=math.max(v.max_ms,ms);recordHistogram(v.histogram,ms)
  if ms>=2 then v.over_2ms=v.over_2ms+1 end;if ms>=8 then v.over_8ms=v.over_8ms+1;self:spike(name,ms) end
  if ok==false then v.errors=v.errors+1 end
 end
 function log:skip(name,n) if self.alive and n>0 then self.skips[name]=(self.skips[name] or 0)+n end end
 function log:frame(dt)
  if not self.alive or not finite(dt) or dt<=0 then return end
  self.frameId+=1;self.frames=self.frames+1;self.frameSum=self.frameSum+dt;self.framePeak=math.max(self.framePeak,dt);recordHistogram(self.frameHistogram,dt*1000)
  if dt>=.0333 then self:spike("frame.delta",dt*1000) end
  local now=os.clock();if now>=self.nextHeap then
   self.nextHeap=now+.25;local ok,heap=pcall(gcinfo)
   if ok and finite(heap) and #self.heapSamples<48 then
    self.heapSamples[#self.heapSamples+1]={t_s=now-self.sessionStart,frame=self.frameId,kb=heap,delta_kb=self.heapPrev and heap-self.heapPrev or nil}
    self.heapPrev=heap
   end
  end
  if dt>=.0167 then self.slow16=self.slow16+1 end;if dt>=.0333 then self.slow33=self.slow33+1 end
 end
 function log:flush(reason)
  if self.flushing then return end;self.flushing=true
  local started=os.clock();self.seq=self.seq+1
  local rows={};for _,row in pairs(self.scopes) do
   row.avg_ms=row.total_ms/math.max(1,row.calls)
   row.p50_ms_upper=quantile(row.histogram,row.calls,.50,row.max_ms)
   row.p95_ms_upper=quantile(row.histogram,row.calls,.95,row.max_ms)
   row.p99_ms_upper=quantile(row.histogram,row.calls,.99,row.max_ms)
   row.histogram=denseHistogram(row.histogram);rows[#rows+1]=row
  end
  table.sort(rows,function(a,b) if a.total_ms==b.total_ms then return a.name<b.name end;return a.total_ms>b.total_ms end)
  local stateOk,st=pcall(state or function() return {} end)
  local memOk,mem=pcall(function() return engineStats:GetTotalMemoryUsageMb() end)
  local luaOk,heap=pcall(function() return gcinfo() end)
  local payload={schema=2,extension_schema=4,histogram_edges_ms=edges,frame_histogram=denseHistogram(self.frameHistogram),frame_p50_ms_upper=quantile(self.frameHistogram,self.frames,.50,self.framePeak*1000),frame_p95_ms_upper=quantile(self.frameHistogram,self.frames,.95,self.framePeak*1000),frame_p99_ms_upper=quantile(self.frameHistogram,self.frames,.99,self.framePeak*1000),previous_flush=self.previousFlush,spikes=self.spikes,spikes_dropped=self.droppedSpikes,frame_spikes=self.frameSpikes,frame_spikes_dropped=self.droppedFrameSpikes,heap_samples=self.heapSamples,session=self.session,sequence=self.seq,utc=os.date("!%Y-%m-%dT%H:%M:%SZ"),reason=reason,interval_s=started-self.started,frames=self.frames,fps=self.frameSum>0 and self.frames/self.frameSum or 0,frame_avg_ms=self.frames>0 and self.frameSum*1000/self.frames or 0,frame_max_ms=self.framePeak*1000,frames_ge_16_7ms=self.slow16,frames_ge_33_3ms=self.slow33,scopes=rows,skipped=self.skips,state=stateOk and st or {},engine_memory_mb=memOk and mem or nil,lua_heap_kb=luaOk and heap or nil,previous_log_write_ms=self.lastWriteMs,notes="Elapsed scope times, nested scopes overlap; frame delta includes engine/GPU/wait; not total CPU attribution. Histogram percentiles are upper bounds; sampled scopes are not complete. Heap deltas are not allocation counts or GC timings. previous_flush belongs to previous sequence."}
  self.scopes={};self.skips={};self.spikes={};self.droppedSpikes=0;self.frameSpikes={};self.droppedFrameSpikes=0;self.heapSamples={};self.frames=0;self.frameSum=0;self.framePeak=0;self.slow16=0;self.slow33=0;self.started=started;self.frameHistogram={}
  local prepareMs=(os.clock()-started)*1000;local encodeAt=os.clock()
  local ok,encoded=pcall(http.JSONEncode,http,payload)
  local encodeMs=(os.clock()-encodeAt)*1000;local writeMs=0;local err=encoded
  local size=ok and type(encoded)=="string" and #encoded or 0
  if ok then
   local writeAt=os.clock();local callOK,result=pcall(writefile,string.format("%s/cpu_%02d.json",dir,(self.seq-1)%24+1),encoded)
   writeMs=(os.clock()-writeAt)*1000;ok=callOK and result~=false;err=result
  end
  self.lastWriteMs=(os.clock()-started)*1000
  self.previousFlush={sequence=self.seq,prepare_ms=prepareMs,encode_ms=encodeMs,write_ms=writeMs,total_ms=self.lastWriteMs,bytes=size,ok=ok}
  -- A flush is a background job, not frame CPU. Report into the NEXT interval.
  self:mark("diagnostic.flush.prepare",prepareMs/1000,true);self:mark("diagnostic.flush.encode",encodeMs/1000,size>0);self:mark("diagnostic.flush.write",writeMs/1000,ok)
  self.flushing=false
  if not ok and not self.warned then self.warned=true;warn("[NLUI CPU log] "..tostring(err)) end
 end
 function log:stop(reason) if not self.alive then return end;self.alive=false;self:flush(reason or "unload") end
 task.spawn(function() while log.alive do task.wait(10);if log.alive then log:flush("interval") end end end)
 return log
end

local function makeScheduler()
 local jobs={};local cursor=0;local alive=true;local elapsed=0;local binds={};local real=game:GetService("RunService")
 local profiling=false;local stats={samples=0,total=0,peak=0,skipped=0,errors=0,renderTotal=0,renderPeak=0,overruns=0};local sampleRing={};local head=0
 local renderSpent=0;local renderBudget=.001;local serial=0;local diagnostic;local jobSerial=0;local jobLabels={[1368]="trail",[1501]="aura",[1637]="footprints",[1819]="cape",[1928]="orbit_aura",[2070]="glow_hat",[2210]="walk_waves",[2587]="atmosphere",[2821]="time_of_day",[2872]="snow",[2937]="fireflies",[3589]="target_watch",[3612]="target_visual_update",[3771]="death_fade",[3867]="death_effect",[4215]="rain",[4499]="crosshair",[4573]="crosshair_box",[4732]="cosmetics_state",[5033]="watermark"}
 local function record(dt) if not profiling then return end;stats.samples+=1;stats.total+=dt;stats.peak=math.max(stats.peak,dt);head=head%256+1;sampleRing[head]=dt end
 local function subscribe(fn)
  jobSerial=jobSerial+1
  local line; if type(debug.info)=="function" then local ok,v=pcall(debug.info,fn,"l");if ok then line=v end end
  local rec={fn=fn,dt=0,active=true,name="NLUI.callback."..(jobLabels[line] or (line and "line_"..tostring(line) or "unknown"))};jobs[#jobs+1]=rec
  local c={Connected=true};function c:Disconnect() rec.active=false;c.Connected=false end;c.Destroy=c.Disconnect;return c
 end
 local s={}
 function s:StartDiagnostic(projectId,state) if diagnostic then return true end;local ok,result,why=pcall(createCpuLog,projectId,state);if not ok or not result then return false,tostring(ok and why or result) end;diagnostic=result;return true end
 function s:StopDiagnostic() if not diagnostic then return true end;local active=diagnostic;diagnostic=nil;local ok,why=pcall(active.stop,active,"disabled");return ok,why end
 function s:IsDiagnosticActive() return diagnostic~=nil end
 function s:DiagnosticMark(name,seconds,ok) if diagnostic then diagnostic:mark(name,seconds,ok) end end
 function s:DiagnosticSkip(name,n) if diagnostic then diagnostic:skip(name,n) end end
 function s:DiagnosticFrame(dt) if diagnostic then diagnostic:frame(dt) end end
 s.Heartbeat={Connect=function(_,fn) return subscribe(fn) end};s.RenderStepped=s.Heartbeat
 function s:BindToRenderStep(name,priority,fn)
  self:UnbindFromRenderStep(name);serial+=1
  -- Preserve camera/render ordering. These jobs are measured, not silently dropped.
  local actual="NLUI_"..tostring(s).."_"..serial;binds[name]=actual
  real:BindToRenderStep(actual,priority,function(dt)
   if not alive then return end
   local start=os.clock();local ok,why=pcall(fn,dt);local spent=os.clock()-start;renderSpent+=spent
   if diagnostic then diagnostic:mark("NLUI.render."..tostring(name),spent,ok) end
   if profiling then stats.renderTotal+=spent;stats.renderPeak=math.max(stats.renderPeak,spent);if not ok then stats.errors+=1 end end
   if not ok then self:UnbindFromRenderStep(name);warn("[NLUI render] "..tostring(why)) end
  end)
 end
 function s:UnbindFromRenderStep(name) if binds[name] then real:UnbindFromRenderStep(binds[name]);binds[name]=nil end end
 function s:SetProfiling(value) profiling=value==true end
 function s:GetStats()
  local out=table.clone(stats);out.average=stats.samples>0 and stats.total/stats.samples or 0;out.jobs=#jobs;out.renderJobs=0;for _ in pairs(binds) do out.renderJobs+=1 end
  local ordered=table.clone(sampleRing);table.sort(ordered);out.p95=ordered[math.max(1,math.ceil(#ordered*.95))] or 0;out.p99=ordered[math.max(1,math.ceil(#ordered*.99))] or 0;return out
 end
 function s:tick(dt,budget)
  if not alive then return end
  local spent=renderSpent;renderSpent=0;renderBudget=math.max(0,budget or .001)
  local start=os.clock();if spent>renderBudget and profiling then stats.overruns+=1 end
  elapsed+=math.max(0,dt or 0);if elapsed<1/30 then local used=spent+os.clock()-start;record(used);return used end;dt=elapsed;elapsed=0
  local n=0;for i=1,#jobs do local rec=jobs[i];if rec.active then n+=1;jobs[n]=rec;rec.dt=math.min(.1,rec.dt+dt) end end
  for i=#jobs,n+1,-1 do jobs[i]=nil end
  if n==0 then local used=spent+os.clock()-start;record(used);return used end
  local available=math.max(0,renderBudget-spent);local count=0
  while count<n and os.clock()-start<available do
   cursor=cursor%n+1;local rec=jobs[cursor];count+=1
   if rec and rec.active then local value=rec.dt;rec.dt=0;local markAt=diagnostic and os.clock();local ok,err=pcall(rec.fn,value);if markAt and diagnostic then diagnostic:mark(rec.name,os.clock()-markAt,ok) end;if not ok then rec.active=false;if profiling then stats.errors+=1 end;warn("[NLUI tick] "..tostring(err)) end end
  end
  if diagnostic then diagnostic:skip("NLUI.scheduler.jobs",n-count) end;if profiling then stats.skipped+=n-count end;local used=spent+os.clock()-start;record(used);return used
 end
 function s:destroy() if not alive then return end;alive=false;if diagnostic then local activeLog=diagnostic;diagnostic=nil;pcall(activeLog.stop,activeLog) end;for _,name in pairs(binds) do real:UnbindFromRenderStep(name) end;table.clear(binds);table.clear(jobs) end
 return s
end

-- Shared screen-space popup geometry. All offsets are physical GUI pixels.
local function popupPosition(anchor,host,width,height,scale,below)
    local p=anchor.AbsolutePosition-host.AbsolutePosition
    local a=anchor.AbsoluteSize
    local v=host.AbsoluteSize
    local w,h=width*scale,height*scale
    local gap=6*scale
    local x,y=p.X+a.X+gap,p.Y
    if below then
        x,y=p.X,p.Y+a.Y+gap
        if y+h>v.Y-4 then y=p.Y-h-gap end
    elseif x+w>v.X-4 then
        local left=p.X-w-gap
        if left>=4 or p.X>v.X-p.X-a.X then x=left end
    end
    return UDim2.fromOffset(math.clamp(x,4,math.max(4,v.X-w-4)),math.clamp(y,4,math.max(4,v.Y-h-4)))
end

-- A nested branch overlaps the parent rim; its lower edge tracks its owner row.
local function branchAbovePosition(anchor,host,parentPopup,width,height,scale,bottomPopup)
    local p=parentPopup.AbsolutePosition-host.AbsolutePosition
    local a=parentPopup.AbsoluteSize
    local v=host.AbsoluteSize
    local w,h=width*scale,height*scale
    local overlap=10*scale
    local right=p.X+a.X-overlap
    local left=p.X-w+overlap
    local x=right
    if right+w>v.X-4 and (left>=4 or p.X>v.X-p.X-a.X) then x=left end
    local y=anchor.AbsolutePosition.Y-host.AbsolutePosition.Y+anchor.AbsoluteSize.Y*.5-h
    if bottomPopup then
        y=bottomPopup.AbsolutePosition.Y-host.AbsolutePosition.Y+bottomPopup.AbsoluteSize.Y-h
    end
    return UDim2.fromOffset(math.clamp(x,4,math.max(4,v.X-w-4)),math.clamp(y,4,math.max(4,v.Y-h-4)))
end

-- Local avatar cosmetics. Official avatar APIs only. Never apply a description to
-- the live Humanoid, parent imported models, or change the physical character rig.
function NLUI.IsLocalAccessoryEffect(inst,char)
 if not char or not inst then return false end
 if not (inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Light") or inst:IsA("Smoke") or inst:IsA("Fire") or inst:IsA("Sparkles")) then return false end
 local node=inst.Parent
 while node and node~=char do
  if node:IsA("Accessory") and node.Parent==char then return true end
  node=node.Parent
 end
 return false
end
function NLUI.CreateAvatarChanger(ctx)
 local P,player,run=ctx.Players,ctx.Player,ctx.RunService
 local A={profileStrings={},status={Skin="Not applied",Accessories="Not applied",Clothing="Not applied"},values={SkinUser=0,Outfit=0,Bundle=0,AccessoryUser=0,HideAccessories=false},effectOptions={All=true,Particles=true,Lighting=true,Links=true,Potato=false}}
 local groups={Head={"Head"},Torso={"Torso","UpperTorso","LowerTorso"},LeftArm={"Left Arm","LeftUpperArm","LeftLowerArm","LeftHand"},RightArm={"Right Arm","RightUpperArm","RightLowerArm","RightHand"},LeftLeg={"Left Leg","LeftUpperLeg","LeftLowerLeg","LeftFoot"},RightLeg={"Right Leg","RightUpperLeg","RightLowerLeg","RightFoot"}}
 local slotNames={"Hat","Hair","Face","Neck","Shoulders","Front","Back","Waist"}
 local bodySlots={"Head","Torso","LeftArm","RightArm","LeftLeg","RightLeg"}
 local states={Skin={enabled=false,serial=0},Accessories={enabled=false,serial=0}}
 local requested={Skin=false,Clothing=false}
 local classic={{"ClassicShirt","Shirt"},{"ClassicPants","Pants"},{"ClassicTShirt","GraphicTShirt"}}
 local layered={"TShirt","Shirt","Pants","Jacket","Sweater","Shorts","LeftShoe","RightShoe","DressSkirt"}
 local clothingKeys={};local layeredKeys={}
 for _,v in ipairs(classic) do clothingKeys[v[1]]=true;A.values[v[1]]=0 end
 for _,v in ipairs(layered) do local k="Layer"..v;clothingKeys[k]=true;layeredKeys[v]=k;A.values[k]=0 end
 A.clothingKeys=clothingKeys
 local function hasClothing(cfg) for k in pairs(clothingKeys) do if cfg[k]~=0 then return true end end;return false end
 for _,k in ipairs(bodySlots) do A.values[k]=0 end
 A.values.Face=0
 for _,k in ipairs(slotNames) do A.values[k.."Accessory"]="";A.values[k.."Hidden"]=false end
 local alive=true
 local profileRestoring=false
 local removedChar
 local conn,added,removing
 local parts,frames={},{}
 local hiddenAllowed={SpecialMesh=true,SurfaceAppearance=true,Decal=true,Texture=true}
 local function say(msg)
  if not alive then return end
  local kind,detail=msg:match("^(%a+): (.*)$")
  if kind and A.status[kind] then A.status[kind]=detail;if A.PaintStatus then pcall(A.PaintStatus,kind,detail) end end
  if kind=="Skin" and requested.Clothing then A.status.Clothing=detail;if A.PaintStatus then pcall(A.PaintStatus,"Clothing",detail) end end
  pcall(ctx.Report,msg)
 end
 local function destroy(x) if x then pcall(function() x:Destroy() end) end end
 local function id(value)
  if type(value)=="number" then
   assert(value>=0 and value<=9007199254740991 and value%1==0,"Invalid Roblox ID")
   return value
  end
  local s=tostring(value):match("^%s*(.-)%s*$")
  if s=="" then return 0 end
  assert(s:match("^%d+$") and #s<=16,"Use a numeric Roblox ID")
  local n=tonumber(s);assert(n and n>=0 and n<=9007199254740991 and n%1==0,"Invalid Roblox ID")
  return n
 end
 local function ids(value)
  assert(type(value)=="string" and #value<=300,"Use a comma-separated list of asset IDs")
  if not value:find("%S") then return "",0 end
  local out,seen={},{}
  for token in (value..","):gmatch("(.-),") do
   local n=id(token);assert(n>0,"Accessory ID must be positive")
   if not seen[n] then seen[n]=true;out[#out+1]=string.format("%.0f",n) end
   assert(#out<=12,"At most 12 accessories per slot")
  end
  return table.concat(out,","),#out
 end
 local function bundleId(value)
  if type(value)=="string" then
   local s=value:match("^%s*(.-)%s*$")
   local host,path=s:match("^https?://([^/]+)(/.*)$")
   if host then
    assert(host:lower()=="www.roblox.com" or host:lower()=="roblox.com","Use a Roblox Marketplace bundle link")
    local n,tail=path:match("^/bundles/(%d+)(.*)$")
    assert(n and (tail=="" or tail:match("^[/#?]")),"Use a /bundles/ link, not a catalog asset")
    value=n
   end
  end
  return id(value)
 end
 A.ParseId=id;A.ParseIds=ids;A.ParseBundleId=bundleId
 -- Resolve the actual catalog asset type, never infer it from name or MeshId.
 local assetSlots={Head={"Skin","Head"},DynamicHead={"Skin","Head"},Face={"Skin","Face"},Torso={"Skin","Torso"},LeftArm={"Skin","LeftArm"},RightArm={"Skin","RightArm"},LeftLeg={"Skin","LeftLeg"},RightLeg={"Skin","RightLeg"},Hat={"Accessories","HatAccessory"},HairAccessory={"Accessories","HairAccessory"},FaceAccessory={"Accessories","FaceAccessory"},NeckAccessory={"Accessories","NeckAccessory"},ShoulderAccessory={"Accessories","ShouldersAccessory"},FrontAccessory={"Accessories","FrontAccessory"},BackAccessory={"Accessories","BackAccessory"},WaistAccessory={"Accessories","WaistAccessory"},Shirt={"Clothing","ClassicShirt"},Pants={"Clothing","ClassicPants"},TShirt={"Clothing","ClassicTShirt"}}
 for _,v in ipairs(layered) do assetSlots[v.."Accessory"]={"Clothing","Layer"..v} end
 local function catalogId(token)
  token=token:match("^%s*(.-)%s*$")
  local host,path=token:match("^https?://([^/]+)(/.*)$")
  if host then
   assert(host:lower()=="roblox.com" or host:lower()=="www.roblox.com","Use a Roblox catalog link")
   local n,tail=path:match("^/catalog/(%d+)(.*)$")
   assert(n and (tail=="" or tail:match("^[/#?]")),"Use a catalog asset, not a bundle link")
   token=n
  end
  local n=id(token);assert(n>0,"Enter a positive asset ID");return n
 end
 local function resolveAsset(n)
  local market=assert(ctx.MarketplaceService,"Marketplace unavailable")
  local ok,info=pcall(function() return market:GetProductInfoAsync(n,Enum.InfoType.Asset) end)
  if not ok then info=market:GetProductInfo(n,Enum.InfoType.Asset) end
  assert(type(info)=="table","Asset metadata unavailable")
  local name
  for _,v in ipairs(Enum.AssetType:GetEnumItems()) do if v.Value==info.AssetTypeId then name=v.Name;break end end
  local entry=assetSlots[name];assert(entry,"Unsupported avatar asset type: "..tostring(name or info.AssetTypeId))
  return entry[1],entry[2],name
 end
 -- All-or-nothing import. Transient text isn't saved into Legacy's profile.
 function A.ImportAssets(kind,input,callback)
  if not alive or A.importBusy then return false,"Another asset lookup is running" end
  local ok,list=pcall(function()
   assert(type(input)=="string" and #input<=2400,"Enter up to 12 catalog IDs or links")
   local out,seen={},{}
   for token in (input..","):gmatch("(.-),") do
    local n=catalogId(token);if not seen[n] then seen[n]=true;out[#out+1]=n end
    assert(#out<=12,"At most 12 IDs per lookup")
   end
   return out
  end)
  if not ok then return false,tostring(list) end
  A.importBusy=true
  task.defer(function()
   local success,result=pcall(function()
    local staged,used={},{}
    for _,n in ipairs(list) do
     local category,key,name=resolveAsset(n)
     assert(category==kind,"Asset "..string.format("%.0f",n).." belongs to "..category.." ("..name..")")
     if category=="Accessories" then
      staged[key]=staged[key] or {};table.insert(staged[key],string.format("%.0f",n))
     else
      assert(not used[key],"More than one asset for "..key);used[key]=true;staged[key]=n
     end
    end
    if kind=="Accessories" then for k,v in pairs(staged) do
     local old=A.values[k];staged[k]=ids((old~="" and old.."," or "")..table.concat(v,","))
    end end
    assert(alive,"Avatar changer unloaded")
    for k,v in pairs(staged) do A.SetValue(k,v) end
    return #list
   end)
   A.importBusy=false
   if alive and callback then pcall(callback,success,result) end
  end)
  return true
 end
 local function updateBundleInfo(info)
  A.bundleInfo=info
  if A.PaintBundle then pcall(A.PaintBundle) end
 end
 function A.SetValue(k,v)
  assert(A.values[k]~=nil,"Unknown avatar setting")
  if k=="HideAccessories" or k:sub(-6)=="Hidden" then assert(type(v)=="boolean");A.values[k]=v
  elseif k=="Bundle" then local n=bundleId(v);if A.values.Bundle~=n then A.values.Bundle=n;updateBundleInfo(nil) end
  elseif k:sub(-9)=="Accessory" then A.values[k]=ids(v);A.values[k:sub(1,-10).."Hidden"]=false
  elseif (groups[k] or clothingKeys[k]) and v==-1 then A.values[k]=-1
  else A.values[k]=id(v) end
 end
 -- Empty inherits; explicit zero hides only the corresponding local visual.
 -- Keep preset-compatible numeric body values and separate boolean accessory flags.
 function A.SetInput(k,v)
  if type(v)=="string" and v:match("^%s*0%s*$") then
   if groups[k] or clothingKeys[k] then A.SetValue(k,-1);return end
   if k:sub(-9)=="Accessory" then A.SetValue(k,"");A.SetValue(k:sub(1,-10).."Hidden",true);return end
  end
  A.SetValue(k,v)
 end
 function A.InputValue(k)
  local v=A.values[k]
  if (groups[k] or clothingKeys[k]) and v==-1 or k:sub(-9)=="Accessory" and A.values[k:sub(1,-10).."Hidden"] then return "0" end
  return type(v)=="number" and (v>0 and string.format("%.0f",v) or "") or v
 end
 -- Explicit UI selection, not preset hydration: a full bundle replaces prior
 -- manual body overrides. A user can still add new overrides afterwards.
 function A.SelectFullBundle(value,info)
  local n=bundleId(value);assert(n>0,"Enter a Bundle ID first")
  if info then assert(info.id==n and info.supported and next(info.parts)~=nil,"No supported body parts to use") end
  local cached=info or (A.bundleInfo and A.bundleInfo.id==n and A.bundleInfo or nil)
  A.values.Bundle=n;A.values.Outfit=0;A.values.SkinUser=0;A.values.Face=0
  for _,slot in ipairs(bodySlots) do A.values[slot]=0 end
  updateBundleInfo(cached)
  say("Skin: Full bundle selected; apply skin when ready")
 end
 -- A cloned cosmetic effect keeps its original enabled state. Never activate
 -- an effect that was disabled in the source, or follow an external reference.
 local effectClass={ParticleEmitter="Particles",Smoke="Particles",Fire="Particles",Sparkles="Particles",PointLight="Lighting",SpotLight="Lighting",SurfaceLight="Lighting",Beam="Links",Trail="Links"}
 -- The accessory controller is the sole owner of cloned effect visibility.
 -- Detached effects keep their original attachment references; never destroy and
 -- reload an asset merely to change the visual options.
 local function updateEffects(view,firstPerson)
  if not view or not view.effects then return end
  local o=A.effectOptions
  local reduced=ctx.IsPotato and ctx.IsPotato() or false
  local allow=o.All and (o.Potato or not reduced) and not firstPerson
  for _,entry in ipairs(view.effects) do
   local obj,parent=entry.obj,entry.parent
   if parent and parent:IsDescendantOf(view.folder) then
    local wanted=entry.enabled and allow and o[entry.kind]
    if wanted then
     if obj.Parent~=parent then obj.Parent=parent end
     if not obj.Enabled then obj.Enabled=true end
    else
     if obj.Enabled then obj.Enabled=false end
     if obj.Parent then
      if obj:IsA("ParticleEmitter") or obj:IsA("Trail") then pcall(function() obj:Clear() end) end
      -- Fire/Smoke/Sparkles have no Clear(). Remove the effect from the
      -- rendered hierarchy as well, so an OFF choice cannot keep emitting.
      obj.Parent=nil
     end
    end
   end
  end
  view.effectsFirstPerson=firstPerson
 end
 local function destroyView(view)
  if not view then return end
  -- Restore only local clothing values still owned by this view. No rig or physics changes.
  for i=#(view.clothingUndo or {}),1,-1 do
   local edit=view.clothingUndo[i]
   pcall(function()
    if edit.created then destroy(edit.obj)
    elseif edit.obj.Parent==view.char and edit.obj[edit.property]==edit.applied then
     edit.obj[edit.property]=edit.original
    end
   end)
  end
  view.clothingUndo=nil
  -- Layered clothes are the only owned accessories attached to the live rig.
  -- Destroy all staged/committed copies first, then restore original layers.
  for _,plan in ipairs(view.layerPlan or {}) do destroy(plan.acc) end
  view.layerPlan=nil
  for i=#(view.layerUndo or {}),1,-1 do
   local edit=view.layerUndo[i]
   pcall(function()
    if edit.acc.Parent==view.char and edit.obj:IsDescendantOf(edit.acc) and not edit.obj.Enabled then edit.obj.Enabled=edit.original end
   end)
  end
  view.layerUndo=nil
  -- Detached effects are not children of the folder and need explicit cleanup.
  for _,entry in ipairs(view.effects or {}) do destroy(entry.obj) end
  destroy(view.folder)
 end
 function A.RefreshEffects()
  local view=states.Accessories.view
  if view then updateEffects(view,ctx.IsFirstPerson and ctx.IsFirstPerson() or false) end
 end
 function A.SetEffectOption(key,value)
  assert(A.effectOptions[key]~=nil and type(value)=="boolean","Invalid accessory effect option")
  A.effectOptions[key]=value
  if not profileRestoring then A.RefreshEffects() end
 end
 -- Skin uses only local visual transparency, leaving the engine-owned
 -- LocalTransparencyModifier and camera/rotation controller untouched.
 local function skinVisibility(view,hide)
  if (view.skinHidden==true)==hide then return end
  view.skinHidden=hide
  for obj,old in pairs(view.hidden) do
   if obj.Parent then
    if hide then
     view.hidden[obj]=obj.Transparency
     obj.Transparency=1
    elseif obj.Transparency==1 then
     obj.Transparency=old
    end
   end
  end
 end
 local function clearView(st)
  local view=st.view;st.view=nil
  if not view then return end
  destroyView(view)
  if view.skinVisual then
   skinVisibility(view,false);A.skinDiagnostic=nil
   if A.PaintRotation then pcall(A.PaintRotation,nil) end
  else
   for obj,old in pairs(view.hidden) do
    pcall(function() if obj.Parent and obj.LocalTransparencyModifier==1 then obj.LocalTransparencyModifier=old end end)
   end
  end
  for obj,old in pairs(view.hiddenEffects or {}) do
   pcall(function() if obj.Parent and not obj.Enabled then obj.Enabled=old end end)
  end
 end
 local function syncRender()
  local function needsRender(st)
   local v=st.view
   return v~=nil and (#v.items>0 or next(v.hidden)~=nil or v.effects~=nil)
  end
  local wanted=needsRender(states.Skin) or needsRender(states.Accessories)
  if not wanted then
   if conn then run:UnbindFromRenderStep(conn);conn=nil end
   table.clear(parts);table.clear(frames);return
  end
  if conn then return end
  conn="NLUIAvatarVisual_"..tostring(A)
  -- Run after camera and character update, not in the unordered RenderStepped event.
  run:BindToRenderStep(conn,Enum.RenderPriority.Character.Value+1,function()
   if not alive then return end
   local n=0
   local firstPerson=ctx.IsFirstPerson and ctx.IsFirstPerson() or false
   for _,st in pairs(states) do
    local view=st.view
    if view then
     if player.Character~=view.char or not view.char.Parent then clearView(st)
     elseif not view.folder.Parent then
      clearView(st)
      -- A replacement CurrentCamera can destroy its old cosmetic descendants.
      if view.skinVisual and st.enabled then A.Refresh("Skin") end
     else
      if view.skinVisual then
       local parent=ctx.Workspace.CurrentCamera or ctx.Folder
       if view.folder.Parent~=parent then view.folder.Parent=parent end
       skinVisibility(view,not firstPerson)
      end
      if view.effects and view.effectsFirstPerson~=firstPerson then updateEffects(view,firstPerson) end
      for _,item in ipairs(view.items) do
       local p,target=item.part,item.target
       if p.Parent and target.Parent then
        local ltm=firstPerson and 1 or 0
        if p.LocalTransparencyModifier~=ltm then p.LocalTransparencyModifier=ltm end
        local cf=target.CFrame*item.offset
        if p.CFrame~=cf then
         if view.skinVisual then p.CFrame=cf
         else n=n+1;parts[n]=p;frames[n]=cf end
        end
       elseif p.Parent then p:Destroy() end
      end
      if view.skinVisual then
       -- Bounded read-only telemetry: distinguish a stationary real root from
       -- a visual copy that fails to follow its source. No rotation is written.
       local now=os.clock()
       if now>=(view.nextRotationSample or 0) then
        view.nextRotationSample=now+1
        local root=view.char:FindFirstChild("HumanoidRootPart")
        local hum=view.char:FindFirstChildOfClass("Humanoid")
        if root and hum then
         local yaw=math.deg(math.atan2(root.CFrame.LookVector.X,root.CFrame.LookVector.Z))
         local turn=view.lastYaw and math.abs((yaw-view.lastYaw+180)%360-180) or 0
         view.lastYaw=yaw
         local errorAngle=0
         for _,item in ipairs(view.items) do
          if item.part.Parent and item.target.Parent then
           local expected=item.target.CFrame*item.offset
           errorAngle=math.max(errorAngle,math.deg(math.acos(math.clamp(item.part.CFrame.LookVector:Dot(expected.LookVector),-1,1))))
          end
         end
         A.skinDiagnostic={turn=turn,meshError=errorAngle,autoRotate=hum.AutoRotate,move=hum.MoveDirection.Magnitude}
         if A.PaintRotation then pcall(A.PaintRotation,A.skinDiagnostic) end
        end
       end
      else
       for obj,old in pairs(view.hidden) do
        if obj.Parent then
         local current=obj.LocalTransparencyModifier
         if not firstPerson and current~=1 then view.hidden[obj]=current;obj.LocalTransparencyModifier=1
         elseif firstPerson and current~=1 then view.hidden[obj]=current end
        end
       end
      end
     end
    end
   end
   for i=#parts,n+1,-1 do parts[i]=nil;frames[i]=nil end
   if n>0 then ctx.Workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged) end
   if not needsRender(states.Skin) and not needsRender(states.Accessories) then syncRender() end
  end)
 end
 -- Clones are sanitized before being parented anywhere in the live DataModel.
 -- On accessories only, retain safe visual effects and their local attachments.
 -- Never retain scripts, constraints, sounds, extra parts or external endpoints.
 local function visualPart(source,target,offset,matchSize,view,accessory)
  assert(source:IsA("BasePart") and target:IsA("BasePart"),"Missing avatar part")
  local p=source:Clone();assert(p,"Cannot clone avatar mesh")
  local ok,err=pcall(function()
   if accessory then
    local candidates={}
    local function prune(parent,depth)
     for _,child in ipairs(parent:GetChildren()) do
      local class=child.ClassName
      local kind=effectClass[class]
      if hiddenAllowed[class] then
       for _,nested in ipairs(child:GetChildren()) do nested:Destroy() end
      elseif class=="Attachment" and depth<3 then prune(child,depth+1)
      elseif kind then
       for _,nested in ipairs(child:GetChildren()) do nested:Destroy() end
       candidates[#candidates+1]={obj=child,parent=parent,kind=kind,enabled=child.Enabled}
       child.Enabled=false
      else child:Destroy() end
     end
    end
    prune(p,0)
    for _,entry in ipairs(candidates) do
     local obj=entry.obj
     local valid=true
     if entry.kind=="Links" then
      local a,b=obj.Attachment0,obj.Attachment1
      valid=a~=nil and b~=nil and a:IsA("Attachment") and b:IsA("Attachment") and a:IsDescendantOf(p) and b:IsDescendantOf(p)
     end
     if valid and #view.effects<64 then view.effects[#view.effects+1]=entry else obj:Destroy() end
    end
   else
    for _,child in ipairs(p:GetChildren()) do
     if not hiddenAllowed[child.ClassName] then child:Destroy()
     else for _,nested in ipairs(child:GetChildren()) do nested:Destroy() end end
    end
   end
   p.Name="NLUIFX_AvatarPart";p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true;p.CastShadow=false
   if matchSize then p.Size=target.Size end
   p.LocalTransparencyModifier=0;p.CFrame=target.CFrame*offset
   p.Parent=view.folder
   view.items[#view.items+1]={part=p,target=target,offset=offset}
  end)
  if not ok then destroy(p);error(err,0) end
  return p
 end
 local function findAttachment(char,name)
  for _,slot in ipairs(bodySlots) do
   for _,partName in ipairs(groups[slot]) do
    local part=char:FindFirstChild(partName)
    local a=part and part:IsA("BasePart") and part:FindFirstChild(name)
    if a and a:IsA("Attachment") then return part,a end
   end
  end
 end
 local function markHidden(view,obj)
  if view.skinVisual then
   view.hidden[obj]=obj.Transparency
   for _,child in ipairs(obj:GetDescendants()) do
    if child:IsA("Decal") or child:IsA("Texture") then view.hidden[child]=child.Transparency end
   end
  else view.hidden[obj]=obj.LocalTransparencyModifier end
 end
 local function buildSkin(char,model,hum,cfg,view)
  local all=cfg.SkinUser>0 or cfg.Outfit>0
  local r6=hum.RigType==Enum.HumanoidRigType.R6
  -- R6 packages encode visual meshes as CharacterMesh children of the rig,
  -- not as children of the six body parts. Convert them only on cosmetic copies.
  local meshes={}
  if r6 then
   for _,mesh in ipairs(model and model:GetChildren() or {}) do
    if mesh:IsA("CharacterMesh") then meshes[mesh.BodyPart.Name]=mesh end
   end
  end
  local count,missing=0,0
  for _,slot in ipairs(bodySlots) do
   if cfg[slot]==-1 then
    local before=count
    for _,name in ipairs(groups[slot]) do
     local target=char:FindFirstChild(name)
     if target and target:IsA("BasePart") then markHidden(view,target);count=count+1 end
    end
    if count==before then missing=missing+1 end
   elseif all or cfg[slot]>0 or slot=="Head" and cfg.Face>0 then
    local before=count
    for _,name in ipairs(groups[slot]) do
     local target,source=char:FindFirstChild(name),model:FindFirstChild(name)
     if target and source and target:IsA("BasePart") and source:IsA("BasePart") then
      local copy=visualPart(source,target,CFrame.identity,true,view)
      local mesh=meshes[slot]
      if mesh and mesh.MeshId>0 then
       assert(copy:IsA("Part"),"R6 package mesh requires a Part: "..slot)
       local previous=copy:FindFirstChildOfClass("SpecialMesh");destroy(previous)
       local m=Instance.new("SpecialMesh");m.Parent=copy;m.MeshType=Enum.MeshType.FileMesh
       m.MeshId="rbxassetid://"..string.format("%.0f",mesh.MeshId)
       local tex=mesh.OverlayTextureId>0 and mesh.OverlayTextureId or mesh.BaseTextureId
       if tex>0 then m.TextureId="rbxassetid://"..string.format("%.0f",tex) end
      end
      markHidden(view,target);count=count+1
     end
    end
    if count==before then missing=missing+1 end
   end
  end
  assert(count>0 or view.allowEmpty,"No matching visual body parts; enter a body asset, outfit or user ID")
  assert(missing==0,"Character rig has no matching part for "..missing.." selected body slot(s)")
  return count
 end
 -- Stage classic clothing textures from an unparented API model. The temporary
 -- Humanoid and every generated body part are destroyed before committing.
 local function stageClassicClothing(model,cfg,view)
  local count=0
  view.clothingPlan={}
  for _,entry in ipairs(classic) do
   local n=cfg[entry[1]]
   if n~=0 then
    local class=entry[2]=="GraphicTShirt" and "ShirtGraphic" or entry[2]
    local property=class=="ShirtGraphic" and "Graphic" or class.."Template"
    local value=""
    if n>0 then
     local source=assert(model and model:FindFirstChildOfClass(class),"Roblox did not load "..entry[1])
     value=source[property]
     assert(type(value)=="string" and value~="","Roblox returned an empty texture for "..entry[1])
    end
    view.clothingPlan[#view.clothingPlan+1]={class=class,property=property,value=value}
    count=count+1
   end
  end
  return count
 end
 local function commitClassicClothing(view)
  if not view.clothingPlan then return end
  view.clothingUndo={}
  for _,plan in ipairs(view.clothingPlan) do
   local found=false
   for _,obj in ipairs(view.char:GetChildren()) do
    if obj:IsA(plan.class) then
     found=true
     view.clothingUndo[#view.clothingUndo+1]={obj=obj,property=plan.property,original=obj[plan.property],applied=plan.value}
     obj[plan.property]=plan.value
    end
   end
   if not found and plan.value~="" then
    local obj=Instance.new(plan.class)
    view.clothingUndo[#view.clothingUndo+1]={obj=obj,created=true}
    obj[plan.property]=plan.value;obj.Parent=view.char
   end
  end
 end
 -- Stage only catalog layered accessories. No cloned Humanoid, body, scripts,
 -- anchored handles, imported joints or physics constraints enter the character.
 local function stageLayeredClothing(model,char,hum,cfg,view)
  view.layerPlan={};view.layerSlots={}
  local expected,count=0,0
  for _,name in ipairs(layered) do
   local n=cfg["Layer"..name]
   if n~=0 then view.layerSlots[name]=true;count=count+1 end
   if n>0 then expected=expected+1 end
  end
  if expected==0 then return count end
  assert(hum.RigType==Enum.HumanoidRigType.R15,"3D clothing requires a compatible R15 body")
  local wrapped=false
  for _,part in ipairs(char:GetChildren()) do
   if part:IsA("BasePart") and part:FindFirstChildOfClass("WrapTarget") then wrapped=true;break end
  end
  assert(wrapped,"Character has no WrapTarget for 3D clothing")
  local seen={}
  local allowed={Attachment=true,Bone=true,WrapLayer=true,WrapDeformer=true,SurfaceAppearance=true,SpecialMesh=true,Decal=true,Texture=true}
  for _,source in ipairs(model and model:GetChildren() or {}) do
   if source:IsA("Accessory") then
    local kind=source.AccessoryType.Name
    assert(view.layerSlots[kind] and cfg["Layer"..kind]>0 and not seen[kind],"Unexpected or duplicate layered accessory: "..kind)
    local acc=assert(source:Clone(),"Cannot clone layered accessory")
    local plan={acc=acc};view.layerPlan[#view.layerPlan+1]=plan
    local handle=assert(acc:FindFirstChild("Handle"),"Missing layered Handle")
    assert(handle:IsA("MeshPart"),"3D clothing Handle must be a MeshPart")
    for _,child in ipairs(acc:GetChildren()) do if child~=handle then child:Destroy() end end
    for _,obj in ipairs(handle:GetDescendants()) do
     if obj.Parent and not allowed[obj.ClassName] then obj:Destroy() end
    end
    local wrap=assert(handle:FindFirstChildOfClass("WrapLayer"),"Missing WrapLayer: "..kind)
    local target,attach,sourceAt
    for _,a in ipairs(handle:GetChildren()) do
     if a:IsA("Attachment") then
      local part,at=findAttachment(char,a.Name)
      if part then target,attach,sourceAt=part,at,a;break end
     end
    end
    assert(target and attach and sourceAt,"No compatible body attachment: "..kind)
    handle.Anchored=false;handle.CanCollide=false;handle.CanTouch=false;handle.CanQuery=false;handle.Massless=true;handle.RootPriority=-127
    handle.LocalTransparencyModifier=0;wrap.Enabled=true
    plan.handle=handle;plan.target=target;plan.attach=attach;plan.sourceAt=sourceAt
    seen[kind]=true
   end
  end
  assert(#view.layerPlan==expected,"Roblox did not load every requested 3D clothing asset")
  return count
 end
 local function commitLayeredClothing(view)
  if not view.layerSlots then return end
  -- Validate all staged pieces before altering the original appearance.
  for _,plan in ipairs(view.layerPlan) do
   assert(plan.target.Parent==view.char and plan.attach.Parent==plan.target and plan.sourceAt.Parent==plan.handle,"Character attachment changed while loading")
   -- Align the detached handle before attaching it; never reposition the body.
   plan.handle.CFrame=plan.target.CFrame*plan.attach.CFrame*plan.sourceAt.CFrame:Inverse()
   local weld=Instance.new("Weld");weld.Name="AccessoryWeld"
   weld.C0=plan.sourceAt.CFrame;weld.C1=plan.attach.CFrame
   weld.Part0=plan.handle;weld.Part1=plan.target;weld.Parent=plan.handle
  end
  view.layerUndo={}
  for _,acc in ipairs(view.char:GetChildren()) do
   if acc:IsA("Accessory") and view.layerSlots[acc.AccessoryType.Name] then
    local handle=acc:FindFirstChild("Handle")
    local wrap=handle and handle:FindFirstChildOfClass("WrapLayer")
    if wrap then
     view.layerUndo[#view.layerUndo+1]={obj=wrap,original=wrap.Enabled,acc=acc}
     wrap.Enabled=false
     for _,obj in ipairs(acc:GetDescendants()) do
      if obj:IsA("BasePart") then markHidden(view,obj)
      elseif effectClass[obj.ClassName] then view.hiddenEffects[obj]=obj.Enabled end
     end
    end
   end
  end
  for _,plan in ipairs(view.layerPlan) do
   plan.acc.Parent=view.char
   assert(plan.acc.Parent==view.char and not plan.handle.Anchored,"Layered accessory could not be attached safely")
  end
 end
 local function isOriginalWearable(acc)
  local kind=acc.AccessoryType.Name
  return kind=="Hat" or kind=="Hair" or kind=="Face" or kind=="Neck" or kind=="Shoulder" or kind=="Front" or kind=="Back" or kind=="Waist"
 end
 local function buildAccessories(char,model,cfg,view)
  local count,skipped=0,0
  for _,acc in ipairs(model and model:GetChildren() or {}) do
   if acc:IsA("Accessory") then
    local handle=acc:FindFirstChild("Handle")
    local target,at,sourceAt
    if handle and handle:IsA("BasePart") and not handle:FindFirstChildOfClass("WrapLayer") then
     for _,a in ipairs(handle:GetChildren()) do
      if a:IsA("Attachment") then
       local part,attach=findAttachment(char,a.Name)
       if part then target,at,sourceAt=part,attach,a;break end
      end
     end
    end
    if target and count<12 then
     visualPart(handle,target,at.CFrame*sourceAt.CFrame:Inverse(),false,view,true);count=count+1
    else skipped=skipped+1 end
   end
  end
  if model then assert(count>0,"No compatible rigid accessory or matching attachment") end
  local removal=cfg.HideAccessories
  for _,slot in ipairs(slotNames) do if cfg[slot.."Hidden"] then removal=true end end
  if removal then
   for _,acc in ipairs(char:GetChildren()) do
    if acc:IsA("Accessory") and isOriginalWearable(acc) then
     local slot=acc.AccessoryType.Name;if slot=="Shoulder" then slot="Shoulders" end
     if cfg.HideAccessories or cfg[slot.."Hidden"] then
      for _,part in ipairs(acc:GetDescendants()) do
       if part:IsA("BasePart") then markHidden(view,part);count=count+1
       elseif effectClass[part.ClassName] then view.hiddenEffects[part]=part.Enabled end
      end
     end
    end
   end
  end
  view.allowEmpty=not model
  return count,skipped
 end
 -- Bundle inspection is independent of the live character or Skin enable state.
 local function inspectBundle(bundle)
  local details=ctx.AssetService:GetBundleDetailsAsync(bundle)
  assert(type(details)=="table" and type(details.Items)=="table","Bundle details unavailable")
  local map={Head="Head",DynamicHead="Head",Torso="Torso",LeftArm="LeftArm",RightArm="RightArm",LeftLeg="LeftLeg",RightLeg="RightLeg",Face="Face"}
  local found,rank,items={},{},{};local outfit,missingTypes
  local function add(n,name,kind,assetType,source)
   items[#items+1]={id=n,name=tostring(name or assetType or kind),kind=kind,assetType=assetType,slot=map[assetType],source=source}
  end
  for _,item in ipairs(details.Items) do
   if type(item)=="table" then
    local ok,n=pcall(id,item.Id)
    if ok and n>0 then
     local kind=tostring(item.Type or "Unknown")
     local assetType=type(item.AssetType)=="string" and item.AssetType or nil
     add(n,item.Name,kind,assetType,"Bundle")
     if kind=="UserOutfit" then if not outfit then outfit=n end
     elseif kind=="Asset" then
      if not assetType then missingTypes=true end
      local key=map[assetType]
      if key then local priority=assetType=="DynamicHead" and 2 or 1
       if not rank[key] or priority>rank[key] then found[key]=n;rank[key]=priority end
      end
     end
    end
   end
  end
  local supported=details.BundleType==nil or details.BundleType=="BodyParts" or details.BundleType=="DynamicHead"
  local note
  if supported and outfit and (missingTypes or next(found)==nil) then
   local source
   local ok,why=pcall(function()
    source=P:GetHumanoidDescriptionFromOutfitIdAsync(outfit)
    assert(source,"Bundle outfit unavailable")
    for _,slot in ipairs({"Head","Torso","LeftArm","RightArm","LeftLeg","RightLeg","Face"}) do
     local n=id(source[slot] or 0)
     if n>0 and not found[slot] then
      found[slot]=n;add(n,slot,"Asset",slot,"Outfit")
     end
    end
   end)
   destroy(source)
   if not ok then note="Outfit lookup failed: "..tostring(why) end
  end
  if missingTypes then note=note or "Some assets have no type metadata; raw IDs are listed." end
  return {id=bundle,name=tostring(details.Name or ("Bundle "..string.format("%.0f",bundle))),bundleType=details.BundleType,parts=found,items=items,supported=supported,note=note}
 end
 local function bundleParts(cfg,own)
  local info=A.bundleInfo and A.bundleInfo.id==cfg.Bundle and A.bundleInfo or inspectBundle(cfg.Bundle)
  assert(info.supported,"Select a body or dynamic head bundle")
  assert(next(info.parts)~=nil,"Bundle has no supported body assets")
  own.bundleInfo=info
  return info.parts
 end
 -- One explicit lookup at a time. No character, mesh creation or background polling.
 function A.LookupBundle(value,callback)
  local ok,n=pcall(bundleId,value)
  if not ok then return false,tostring(n) end
  if n==0 then return false,"Enter a Bundle ID or Marketplace link" end
  if not alive then return false,"Avatar changer unloaded" end
  if A.lookupBusy then return false,"Another lookup is running; retry when it finishes" end
  A.lookupBusy=true
  task.defer(function()
   local success,result=pcall(inspectBundle,n)
   A.lookupBusy=false
   if not alive then return end
   if success and A.values.Bundle==n then updateBundleInfo(result) end
   if callback then pcall(callback,success,result) end
  end)
  return true
 end
 local function makeDescription(kind,hum,cfg,own)
  local desc
  if kind=="Skin" then
   if cfg.Bundle>0 then
    local found=bundleParts(cfg,own)
    local ok,result=pcall(function() return hum:GetAppliedDescription() end)
    desc=ok and result or Instance.new("HumanoidDescription")
    -- Bundle is the source; zero-valued fields inherit its parts. Do not persist
    -- derived IDs as manual overrides, so switching bundles cannot mix old parts.
    cfg.Outfit=0;cfg.SkinUser=0
    for slot,n in pairs(found) do if cfg[slot]==0 then cfg[slot]=n end end
   elseif cfg.Outfit>0 then desc=P:GetHumanoidDescriptionFromOutfitIdAsync(cfg.Outfit)
   elseif cfg.SkinUser>0 then desc=P:GetHumanoidDescriptionFromUserIdAsync(cfg.SkinUser)
   else local ok,result=pcall(function() return hum:GetAppliedDescription() end);desc=ok and result or Instance.new("HumanoidDescription") end
   own.desc=desc;assert(desc,"Avatar description unavailable")
   desc:SetAccessories({},true)
   -- Clothing-only API model remains detached; only explicitly requested assets
   -- are staged, never a second live Humanoid or body.
   if cfg._ClothingActive then
    for _,entry in ipairs(classic) do local n=cfg[entry[1]];desc[entry[2]]=n>0 and n or 0 end
    local list={}
    for _,name in ipairs(layered) do
     local n=cfg["Layer"..name]
     if n>0 then
      assert(hum.RigType==Enum.HumanoidRigType.R15,"3D clothing requires a compatible R15 body")
      list[#list+1]={AssetId=n,AccessoryType=Enum.AccessoryType[name],IsLayered=true,Order=#list+1}
     end
    end
    desc:SetAccessories(list,true)
   else desc.Shirt=0;desc.Pants=0;desc.GraphicTShirt=0 end
   for _,slot in ipairs(bodySlots) do if cfg[slot]>0 then desc[slot]=cfg[slot] end end
   if cfg.Face>0 then desc.Face=cfg.Face end
   -- Validate the final description, including inherited fields, before the
   -- avatar API rejects a duplicate. Never silently move an asset between slots.
   local seen={}
   for _,slot in ipairs({"Head","Torso","LeftArm","RightArm","LeftLeg","RightLeg","Face"}) do
    local n=desc[slot] or 0
    if n>0 then
     if seen[n] then error(string.format("Asset %.0f: %s + %s. %s",n,seen[n],slot,cfg.Bundle>0 and "Use full bundle or correct IDs" or "Correct duplicate IDs"),0) end
     seen[n]=slot
    end
   end
  else
   desc=Instance.new("HumanoidDescription");own.desc=desc
   if cfg.AccessoryUser>0 then
    local source=P:GetHumanoidDescriptionFromUserIdAsync(cfg.AccessoryUser);own.source=source
    local rigid={}
    for _,a in ipairs(source:GetAccessories(true)) do if not a.IsLayered then rigid[#rigid+1]=a end end
    desc:SetAccessories(rigid,true)
   end
   for _,slot in ipairs(slotNames) do
    local k=slot.."Accessory"
    if cfg[slot.."Hidden"] then desc[k]="" elseif cfg[k]~="" then desc[k]=cfg[k] end
   end
   local list=desc:GetAccessories(true)
   -- Filter inherited user accessories by category too (including Shoulder).
   local filtered={}
   for _,entry in ipairs(list) do
    local slot=entry.AccessoryType and entry.AccessoryType.Name
    if slot=="Shoulder" then slot="Shoulders" end
    if not slot or not cfg[slot.."Hidden"] then filtered[#filtered+1]=entry end
   end
   if #filtered~=#list then desc:SetAccessories(filtered,true);list=filtered end
   local removal=cfg.HideAccessories
   for _,slot in ipairs(slotNames) do if cfg[slot.."Hidden"] then removal=true end end
   assert(#list<=12,"Enter at most 12 rigid accessory IDs")
   own.noModel=#list==0
  end
  -- Older clients may not expose this optional property. Standard asset verification remains enabled.
  pcall(function() desc.UseAvatarSettings=false end)
  return desc
 end
 local function current(st,serial,char) return alive and not profileRestoring and st.enabled and st.serial==serial and player.Character==char and char and char~=removedChar and char.Parent end
 local pump
 pump=function(kind)
  local st=states[kind]
  if profileRestoring or st.running or not st.enabled or not alive or not player.Character or player.Character==removedChar then return end
  st.running=true
  local serial,char,cfg=st.serial,player.Character,table.clone(A.values)
  if kind=="Skin" then
   cfg._ClothingActive=requested.Clothing and hasClothing(cfg)
   if not requested.Skin then
    cfg.Bundle=0;cfg.Outfit=0;cfg.SkinUser=0;cfg.Face=0;for _,slot in ipairs(bodySlots) do cfg[slot]=0 end
   end
  end
  task.defer(function()
   local own={}
   local stage="Character"
   local view={items={},hidden={},hiddenEffects={},char=char,effects=kind=="Accessories" and {} or nil}
   local ok,count,skipped=pcall(function()
    if not current(st,serial,char) then return 0 end
    local hum=char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid",8)
    assert(hum and hum:IsA("Humanoid"),"Character Humanoid not ready")
    if not current(st,serial,char) then return 0 end
    stage="Description ("..tostring(hum.RigType)..")"
    say(kind..": "..stage)
    local onlyHide=false
    if kind=="Skin" and not cfg._ClothingActive and cfg.Bundle==0 and cfg.Outfit==0 and cfg.SkinUser==0 and cfg.Face==0 then
     onlyHide=true
     for _,slot in ipairs(bodySlots) do if cfg[slot]>0 then onlyHide=false;break end end
    end
    if kind=="Skin" and cfg._ClothingActive then
     -- Native clothing cannot reliably render on detached Skin Changer body meshes.
     assert(cfg.Bundle==0 and cfg.Outfit==0 and cfg.SkinUser==0 and cfg.Face==0,"Disable Inventory Changer body overrides before applying clothing")
     for _,slot in ipairs(bodySlots) do assert(cfg[slot]==0,"Disable Inventory Changer body overrides before applying clothing") end
    end
    local desc
    if not onlyHide then desc=makeDescription(kind,hum,cfg,own) else view.allowEmpty=true end
    if kind=="Skin" and cfg._ClothingActive then
     local positive=false
     for _,entry in ipairs(classic) do if cfg[entry[1]]>0 then positive=true;break end end
     for _,name in ipairs(layered) do if cfg["Layer"..name]>0 then positive=true;break end end
     if not positive then own.noModel=true end
    end
    if not current(st,serial,char) then return 0 end
    if not onlyHide and not own.noModel then
     stage="Avatar API ("..tostring(hum.RigType)..")";say(kind..": "..stage)
     own.model=P:CreateHumanoidModelFromDescriptionAsync(desc,hum.RigType,Enum.AssetTypeVerification.Always)
     assert(own.model and own.model:IsA("Model"),"Avatar asset load failed")
    end
    if not current(st,serial,char) then return 0 end
    stage="Visual parts ("..tostring(hum.RigType)..")";say(kind..": "..stage)
    view.folder=Instance.new("Folder");view.folder.Name="NLUIFX_Avatar"..kind
    if kind=="Skin" then
     if cfg._ClothingActive then
      local classicCount=stageClassicClothing(own.model,cfg,view)
      return classicCount+stageLayeredClothing(own.model,char,hum,cfg,view)
     end
     view.skinVisual=true
    return buildSkin(char,own.model,hum,cfg,view)
    end
    return buildAccessories(char,own.model,cfg,view)
   end)
   destroy(own.model);destroy(own.desc);destroy(own.source);destroy(own.clothesBase)
   if ok and (count>0 or view.allowEmpty) and current(st,serial,char) then
    local committed,err=pcall(function()
     -- Reapply to the same character without recording our previous hidden state as original.
     clearView(st)
     for obj in pairs(view.hidden) do if obj.Parent then
      if view.skinVisual then view.hidden[obj]=obj.Transparency else view.hidden[obj]=obj.LocalTransparencyModifier end
     end end
     for obj in pairs(view.hiddenEffects) do if obj.Parent then view.hiddenEffects[obj]=obj.Enabled end end
     view.config=cfg;view.skipped=skipped or 0
     -- Detached skin meshes are local camera cosmetics, not siblings of world FX.
     -- Clothing and accessory parenting is unchanged.
     view.folder.Parent=(view.skinVisual and ctx.Workspace.CurrentCamera) or ctx.Folder;st.view=view
     commitClassicClothing(view)
     commitLayeredClothing(view)
     -- Evaluate the latest options only after the new view is attached to the
     -- protected NLUI folder. A loading request may have yielded in the API.
     if view.effects then updateEffects(view,ctx.IsFirstPerson and ctx.IsFirstPerson() or false) end
     if view.skinVisual then
      local fp=ctx.IsFirstPerson and ctx.IsFirstPerson() or false
      for _,item in ipairs(view.items) do item.part.LocalTransparencyModifier=fp and 1 or 0 end
      skinVisibility(view,not fp)
     else
      for obj in pairs(view.hidden) do if obj.Parent then obj.LocalTransparencyModifier=1 end end
     end
     for obj in pairs(view.hiddenEffects) do if obj.Parent then obj.Enabled=false end end
     syncRender()
    end)
    if committed then
     if kind=="Skin" and own.bundleInfo and A.values.Bundle==own.bundleInfo.id then updateBundleInfo(own.bundleInfo) end
     if view.effects then
      -- One post-commit reconcile handles delayed descendant/engine setup.
      -- Check identity so a cancelled or replaced view is never resurrected.
      local function reconcile()
       if not profileRestoring and current(st,serial,char) and st.view==view then A.RefreshEffects() end
      end
      task.defer(reconcile)
      -- One bounded late reconcile for asynchronous character/asset setup.
      task.delay(.25,reconcile)
     end
     say(kind..": applied "..count..(skipped and skipped>0 and (" (skipped "..skipped..")") or ""))
    else if st.view==view then clearView(st) else destroyView(view) end;say(kind..": "..tostring(err)) end
   else
    destroyView(view)
    if not ok and current(st,serial,char) then say(kind..": "..stage..": "..tostring(count)) end
   end
   st.running=false
   if alive and st.enabled and serial~=st.serial then pump(kind) end
  end)
 end
 local function sameAccessoryView(st)
  local view=st.view
  if st.running or not view or view.char~=player.Character or view.folder.Parent~=ctx.Folder or not view.config or (view.skipped or 0)>0 or #view.effects==0 then return false end
  local cfg=view.config
  if cfg.AccessoryUser~=A.values.AccessoryUser or cfg.HideAccessories or A.values.HideAccessories then return false end
  for _,slot in ipairs(slotNames) do
   if cfg[slot.."Hidden"] or A.values[slot.."Hidden"] or cfg[slot.."Accessory"]~=A.values[slot.."Accessory"] then return false end
  end
  for _,item in ipairs(view.items) do if not item.part.Parent or not item.target.Parent then return false end end
  return true
 end
 function A.Refresh(kind,forceAccessories)
  if profileRestoring then return end
  if kind=="Clothing" then kind="Skin" end
  for k,st in pairs(states) do if (kind==nil or kind==k) and st.enabled then
   if k=="Accessories" and not forceAccessories and sameAccessoryView(st) then
    A.RefreshEffects();say(k..": effects refreshed")
   else
    st.serial=st.serial+1;say(k..": loading avatar assets...");pump(k)
   end
  end end
 end
 -- Profile application is a batch: hydrate IDs/options/toggles first, then
 -- issue one fresh request per enabled controller. Old async jobs cannot commit.
 function A.BeginProfileRestore()
  profileRestoring=true
  for _,st in pairs(states) do if st.running then st.serial=st.serial+1 end end
 end
 function A.EndProfileRestore()
  profileRestoring=false
  A.Refresh(nil,true)
 end
 function A.Enable(kind)
  if kind=="Skin" or kind=="Clothing" then
   if requested[kind] then return end;requested[kind]=true;states.Skin.enabled=true;A.Refresh("Skin");return
  end
  local st=states[kind];if st.enabled then return end;st.enabled=true;A.Refresh(kind)
 end
 function A.Disable(kind)
  if kind=="Skin" or kind=="Clothing" then
   if not requested[kind] then return end;requested[kind]=false
   if requested.Skin or requested.Clothing then clearView(states.Skin);syncRender();A.Refresh("Skin");say(kind..": updating remaining appearance");return end
   local st=states.Skin;st.enabled=false;st.serial=st.serial+1;clearView(st);syncRender();say(kind..": Original restored");return
  end
  local st=states[kind];st.enabled=false;st.serial=st.serial+1;clearView(st);syncRender();say(kind..": Original restored")
 end
 function A.Reset(kind)
  if kind=="Clothing" then for k in pairs(clothingKeys) do A.values[k]=0 end;return end
  for _,k in ipairs(kind=="Skin" and bodySlots or slotNames) do A.values[kind=="Skin" and k or k.."Accessory"]=kind=="Skin" and 0 or "" end
  if kind=="Skin" then A.values.SkinUser=0;A.values.Outfit=0;A.values.Bundle=0;A.values.Face=0;updateBundleInfo(nil) else A.values.AccessoryUser=0;A.values.HideAccessories=false;for _,slot in ipairs(slotNames) do A.values[slot.."Hidden"]=false end end
 end
 added=player.CharacterAdded:Connect(function() removedChar=nil;for _,st in pairs(states) do clearView(st) end;syncRender();A.Refresh() end)
 removing=player.CharacterRemoving:Connect(function(char)
  removedChar=char
  for _,st in pairs(states) do st.serial=st.serial+1;if st.view and st.view.char==char then clearView(st) end end;syncRender()
 end)
 function A.Destroy()
  if not alive then return end;alive=false;added:Disconnect();removing:Disconnect();A.Disable("Clothing");A.Disable("Skin");A.Disable("Accessories")
 end
 return A
end

-- High screen-level priority without changing the sibling ZIndex hierarchy.
-- Only the NLUI container is changed; leave game GUI and core safe insets alone.
NLUI.TopDisplayOrder=2147483647
function NLUI.RaiseScreenGui(screen,requested)
 if not screen or not screen:IsA("ScreenGui") then return end
 local old=screen.DisplayOrder
 local target=requested or NLUI.TopDisplayOrder
 if old>=target then return end
 screen.DisplayOrder=target
 local applied=screen.DisplayOrder
 -- The host can outlive Visuals. Restore only the value owned by this session.
 return function()
  if screen.Parent and screen.DisplayOrder==applied then screen.DisplayOrder=old end
 end
end
local function attachVisuals(r,parent, hostGui, palette, popupHost, onCategory, registerRollback, menuBindings, options)
 options=options or {}
 r.menuPopupPosition=popupPosition
 local Players=game:GetService("Players")
 local RealRunService=game:GetService("RunService")
 local RunService=options.scheduler or RealRunService
 local TweenService=game:GetService("TweenService")
 local UserInputService=game:GetService("UserInputService")
 local Workspace=game:GetService("Workspace")
 local Lighting=game:GetService("Lighting")
 local SoundService=game:GetService("SoundService")
 local Debris=game:GetService("Debris")
 local Stats=game:GetService("Stats")
 local LocalPlayer=Players.LocalPlayer
 local EN={
	["Зелёный"] = "Green",
	["Красный"] = "Red",
	["Серый"] = "Gray",
	["Синий"] = "Blue",
	["Фиолетовый"] = "Purple",
	["Розовый"] = "Pink",
	["Голубой"] = "Light blue",
	["Низкая"] = "Low",
	["Средняя"] = "Medium",
	["Высокая"] = "High",
	["Белый"] = "White",
	["Чёрный"] = "Black",
	["Золотой"] = "Gold",
	["Лёгкий"] = "Light",
	["Средний"] = "Medium",
	["Сильный"] = "Heavy",
	["Игровое"] = "Default",
	["Рассвет"] = "Dawn",
	["День"] = "Day",
	["Закат"] = "Sunset",
	["Ночь"] = "Night",
	["Игровой"] = "Default",
	["Выкл"] = "Off",
	["Густой"] = "Thick",
	["Кастом."] = "Custom.",
	["Нет"] = "None",
	["Кино"] = "Cinema",
	["Холодная"] = "Cold",
	["Тёплая"] = "Warm",
	["Ч/Б"] = "B/W",
	["Яркая"] = "Vivid",
	["Мрачная"] = "Gloomy",
	["Дуги"] = "Arcs",
	["Кольца"] = "Rings",
	["Дуги + кольца"] = "Arcs + rings",
	["Все"] = "All",
	["Только я"] = "Only me",
	["Только другие"] = "Only others",
	["[NN-Project] Ошибка в модуле: "] = "[NN-Project] Module error: ",
	["Неон-фиолет"] = "Neon purple",
	["Мята"] = "Mint",
	["Лайм"] = "Lime",
	["Радуга"] = "Rainbow",
	["Ошибка"] = "Error",
	["Уведомления"] = "Notifications",
	["Код ошибки: "] = "Error code: ",
	["Описание сообщения"] = "Message description",
	["Бот / Rig: "] = "Bot / Rig: ",
	["Опасный импульс погашен."] = "Dangerous impulse neutralized.",
	["Плащ"] = "Cape",
	["Экипировка"] = "Gear",
	["Не удалось %s «%s».\n%s"] = "Failed to %s «%s».\n%s",
	["включить"] = "enable",
	["выключить"] = "disable",
	["Сбой модуля"] = "Module failure",
	["Модуль «%s» успешно %s."] = "Module «%s» successfully %s.",
	["включён"] = "enabled",
	["выключен"] = "disabled",
	["Готово"] = "Done",
	["Запуск"] = "Run",
	["Не удалось выполнить действие «"] = "Failed to perform action «",
	["Сбой действия"] = "Action failed",
	["Недоступно"] = "Unavailable",
	["Не удалось применить «"] = "Failed to apply «",
	["Сбой настройки"] = "Setting failed",
	["Тестовое уведомление. Визуальные эффекты работают корректно."] = "Test notification. Visual effects are working correctly.",
	["Проверка"] = "Test",
	["Это тестовая ошибка: так выглядят сообщения о сбоях модулей."] = "This is a test error: this is how module failure messages look.",
	["файл конфига повреждён"] = "config file is corrupted",
	["Выберите нужный вам FOV, в который должны попадать конечности игрока"] = "Choose the FOV that the player's limbs must fall into",
	["ВИЗУАЛЫ"] = "VISUALS",
	["Персонаж"] = "Character",
	["Следы движения"] = "Motion trails",
	["Неоновые ленты за руками и ногами"] = "Neon ribbons behind hands and feet",
	["Аура частиц"] = "Particle aura",
	["Частицы и свечение вокруг тела"] = "Particles and glow around the body",
	["Орбитальная аура"] = "Orbital aura",
	["Шары с лентами, покачиваются при ходьбе"] = "Orbs with ribbons that bounce as you walk",
	["Светящаяся шляпа"] = "Glowing hat",
	["Конус из лучей над головой"] = "Cone of rays above the head",
	["Один блок, висит на шарнире"] = "One block on a hinge",
	["Цвет"] = "Color",
	["Цвет плаща"] = "Cape color",
	["Материал"] = "Material",
	["ЭФФЕКТЫ"] = "EFFECTS",
	["Бой"] = "Combat",
	["Тряска камеры"] = "Camera shake",
	["Реакция на получаемый урон"] = "Reacts to damage taken",
	["Смерть: молния"] = "Death: lightning",
	["Разрыв на частицы и молния"] = "Particle burst and lightning",
	["Смерть: распад"] = "Death: decay",
	["Рассыпается на частицы, без молнии"] = "Crumbles into particles, no lightning",
	["Цели смерти"] = "Death for",
	["Для кого играет"] = "Who it plays for",
	["Цель"] = "Target",
	["Таргет-эффект"] = "Target effect",
	["Аура на цели в прицеле"] = "Aura on the targeted player",
	["Инфо о цели"] = "Target info",
	["HP, ник и Display Name сверху"] = "HP, nick and Display Name on top",
	["Боты и Rig"] = "Bots and Rigs",
	["Таргет и на ботах с Humanoid"] = "Also targets Humanoid bots",
	["Зона таргета"] = "Target zone",
	["Настроить FOV прицела"] = "Set crosshair FOV",
	["Дистанция"] = "Distance",
	["Макс. дальность"] = "Max range",
	[" ст."] = " st.",
	["Стиль таргета"] = "Aura style",
	["Вид ауры"] = "Aura look",
	["МИР"] = "WORLD",
	["Погода и свет"] = "Weather & light",
	["Снег"] = "Snow",
	["Крупный снег по всей карте"] = "Big snowfall over the whole map",
	["Сила снега"] = "Snow level",
	["Плотность"] = "Density",
	["Светлячки"] = "Fireflies",
	["Мягкие огоньки вокруг игрока"] = "Soft glowing lights around you",
	["Время суток"] = "Time of day",
	["Фиксирует время"] = "Locks the time",
	["Туман"] = "Fog",
	["Пресеты и кастом"] = "Presets and custom",
	["Цвет тумана"] = "Fog color",
	["Для режима «Кастом.»"] = "For «Custom.» mode",
	["Сила тумана"] = "Fog power",
	["Поверхность"] = "Surface",
	["Следы шагов"] = "Footprints",
	["Светящиеся отпечатки на полу"] = "Glowing prints on the floor",
	["Волны при ходьбе"] = "Walk waves",
	["Круги от шагов, прыжка и падения"] = "Ripples from steps, jumps and landings",
	["Интервал волн"] = "Interval",
	["Секунды между"] = "Seconds between",
	["%.1f с"] = "%.1f s",
	["Дальность волн"] = "Range",
	["Радиус, студы"] = "Radius, studs",
	["ЭКРАН"] = "SCREEN",
	["Ватермарка"] = "Watermark",
	["Показывать FPS"] = "Show FPS",
	["Пинг"] = "Ping",
	["Показывать пинг"] = "Show ping",
	["Ник"] = "Nick",
	["Показывать ваш ник"] = "Show your nickname",
	["Тариф"] = "Plan",
	["Показывать тариф"] = "Show plan",
	["Размер"] = "Size",
	["Позиция X"] = "Position X",
	["Лево"] = "Left",
	["Центр"] = "Center",
	["Право"] = "Right",
	["Позиция Y"] = "Position Y",
	["Вверху"] = "Top",
	["Внизу"] = "Bottom",
	["Картинка"] = "Picture",
	["Свой FOV"] = "Custom FOV",
	["Включить управление FOV"] = "Enable FOV control",
	["Значение FOV"] = "FOV value",
	["Цветокоррекция"] = "Color grade",
	["Цвет тона"] = "Tint color",
	["Кино-свечение"] = "Cinematic glow",
	["Bloom и блюр на скорости"] = "Bloom and speed blur",
	["НАСТРОЙКИ"] = "SETTINGS",
	["Стиль"] = "Style",
	["Стиль меню"] = "Menu style",
	["Цвет интерфейса"] = "Interface color",
	["Цвет эффектов"] = "FX color",
	["Неон везде"] = "Neon everywhere",
	["Сила ауры"] = "Aura power",
	["Частицы и свечение"] = "Particles and glow",
	["Масштаб меню"] = "Menu scale",
	["Размер окна"] = "Window size",
	["Невозможно сменить масштаб на мобильном устройстве: доступно только 80%."] = "Cannot change the scale on a mobile device: only 80% is available.",
	["Система"] = "System",
	["Звуки"] = "Sounds",
	["Звуки интерфейса"] = "Interface sounds",
	["Ошибки видны всегда"] = "Errors are always shown",
	["Время показа"] = "Show time",
	["3 сек"] = "3 sec",
	["5 сек"] = "5 sec",
	["8 сек"] = "8 sec",
	["Размер увед."] = "Notif. size",
	["Увед.: X"] = "Notif.: X",
	["Позиция"] = "Position",
	["Так выглядят уведомления."] = "This is how notifications look.",
	["Увед.: Y"] = "Notif.: Y",
	["Защита от выброса за карту"] = "Protection from being flung off the map",
	["Тест уведомления"] = "Test notification",
	["Информационное окно"] = "Info popup",
	["Тест ошибки"] = "Test error",
	["Шаблон с кодом"] = "Template with code",
	["Тест тряски"] = "Test shake",
	["Тест молнии"] = "Test lightning",
	["Молния рядом с вами"] = "Lightning near you",
	["Тест распада"] = "Test decay",
	["Ваше тело рассыпется и вернётся"] = "Your body crumbles and returns",
	["Отключить всё"] = "Disable all",
	["Выключить визуальные модули"] = "Turn off visual modules",
	["Все визуальные модули выключены."] = "All visual modules disabled.",
	["Выгрузить скрипт"] = "Unload script",
	["Убрать NN-Project полностью"] = "Remove NN-Project completely",
	["   Назад"] = "   Back",
	["Версия "] = "Version ",
	["Разработчики"] = "Developers",
	["великий китаец DeepSeek"] = "the great Chinese DeepSeek",
	["Gemini (с деменцией)"] = "Gemini (with dementia)",
	["ВСЕ ПРАВА ЗАЩИЩЕНЫ ВЛАДЕЛЬЦЕМ vio.dev"] = "ALL RIGHTS RESERVED BY THE OWNER vio.dev",
	["О скрипте"] = "About",
	["Конфигов пока нет. Введите имя справа и нажмите «Сохранить»."] = "No configs yet. Enter a name on the right and press «Save».",
	["Да"] = "Yes",
	["Отмена"] = "Cancel",
	["Конфиги"] = "Configs",
	["Имя нового конфига"] = "New config name",
	["Сначала выберите конфиг в списке."] = "Select a config in the list first.",
	["Сохранить"] = "Save",
	["Конфиг «"] = "Config «",
	["» уже есть. Выберите его и нажмите «Переписать»."] = "» already exists. Select it and press «Overwrite».",
	["» сохранён."] = "» saved.",
	["Загрузить"] = "Load",
	["» загружен."] = "» loaded.",
	["Переписать"] = "Overwrite",
	["Переписать конфиг «"] = "Overwrite config «",
	["» текущими настройками?"] = "» with the current settings?",
	["» переписан."] = "» overwritten.",
	["Удалить"] = "Delete",
	["Удалить конфиг «"] = "Delete config «",
	["»? Это нельзя отменить."] = "»? This cannot be undone.",
	["» удалён."] = "» deleted.",
	["Файловая система недоступна: конфиги хранятся только до перезахода в игру."] = "File system unavailable: configs are kept only until you rejoin the game.",
	["Подождите, скрипт ещё загружается."] = "Please wait, the script is still loading.",
	["Загрузка"] = "Loading",
	["⛔ ВНИМАНИЕ"] = "⛔ WARNING",
	["ПРОЧИТАЙТЕ"] = "READ THIS",
	["Скрипт является всего лишь ClientSide-визуалом: он не является эксплойтом, а также fly/ESP/Aim-скриптом. Цель скрипта - всего лишь украсить ваш игровой процесс.\n\nПосле запуска вы подтверждаете, что берёте на себя ответственность за ваш аккаунт и его блокировку."] = "This script is only a ClientSide visual: it is not an exploit and not a fly/ESP/Aim script. Its only purpose is to decorate your gameplay.\n\nBy launching it, you confirm that you take full responsibility for your account and for any ban.",
	["Подтверждаю"] = "I agree",
	["Продолжить"] = "Continue",
	["Добро пожаловать в..."] = "Welcome to...",
	["Подождите"] = "Please wait",
	["Загружаем скрипт, это займет от 10 до 20 секунд. Проявите терпение пожалуйста."] = "Loading the script, this will take from 10 to 20 seconds. Please be patient.",
	["Скрипт загружен. Меню открывается кликом по ватермарке NN-Hub или клавишей RightShift."] = "Script loaded. Open the menu by clicking the NN-Hub watermark or pressing RightShift.",
	["Отключение..."] = "Disconnecting...",
	["До следующего запуска!"] = "See you next launch!",
	["Режим картошки"] = "Potato mode",
	["Убирает текстуры, только у вас"] = "Strips textures, only for you",
	["Дождь"] = "Rain",
	["Тихий быстрый дождь со звуком"] = "Quiet fast rain with sound",
	["Растяг экрана"] = "Stretch res",
	["Сжимает картинку по вертикали"] = "Squeezes the image vertically",
	["Значение"] = "Value",
	["Растяг: 0.50 - 1.00"] = "Stretch: 0.50 - 1.00",
	["Блюр"] = "Blur",
	["Сила на скорости"] = "Power at speed",
	["Свечение"] = "Glow",
	["Сила bloom"] = "Bloom power",
	["Вишня"] = "Cherry",
	["Черника"] = "Blueberry",
	["Голубика"] = "Bog bilberry",
	["Нежный красный"] = "Soft red",
	["Рой"] = "Swarm",
	["Трейл: от торса"] = "Trail: torso",
	["Плоская лента от торса"] = "Flat ribbon from torso",
	["Трейл: от ног"] = "Trail: feet",
	["Лента от ног, видна со всех сторон"] = "Feet ribbon, faces camera",
	["Длина"] = "Length",
	["Макс. длина, студы"] = "Max length, studs",
	["Время"] = "Lifetime",
	["Секунды жизни"] = "Seconds alive",
	["Ширина"] = "Width",
	["Студы"] = "Studs",
	["Орбиты"] = "Orbs",
	["Количество шаров"] = "Orb count",
	["КАМЕРА"] = "CAMERA",
	["Камера"] = "Camera",
	["Прицел"] = "Crosshair",
	["Отставание камеры"] = "Camera bounce",
	["Плавно, не от 1 лица"] = "Smooth, not in 1st person",
	["Сила"] = "Power",
	["Видно своё тело от 1 лица"] = "See your body in first person",
	["Крестик в стиле Minecraft"] = "Minecraft-style cross",
	["Рамка прицела"] = "Crosshair box",
	["Рамка на детали под прицелом"] = "Box on the part you aim at",
	["Рамка"] = "Box",
	["Альфа"] = "Alpha",
	["Прозрачность рамки"] = "Box transparency",
	["Квадрат прицела"] = "Crosshair square",
	["Квадрат парит над поверхностью"] = "Square floating above surface",
	["Квадрат"] = "Square",
	["Прозрачность квадрата"] = "Square transparency",
	["Проверка среды клиента"] = "Checking client environment",
	["Загрузка ассетов и звуков: "] = "Loading assets and sounds: ",
	["Проверяю цельность данных"] = "Verifying data integrity",
	["Успешно, загружаю скрипт"] = "Success, loading the script",
	["Всегда от 3 лица"] = "Always third person",
	["Работает в любой игре"] = "Works in any game",
	["Камера от 3 лица"] = "Third-person camera",
	["FOV этой функции"] = "FOV of this function",
	["С возвращением, "] = "Welcome back, ",
	["Вид и позиция"] = "Look & position",
	["Тесты"] = "Tests",
	["Звук смерти"] = "Death sound",
	["Закрыть"] = "Close",
	["Автор не указан"] = "Unknown artist",
	["Ничего не играет"] = "Nothing is playing",
	["Скорость"] = "Speed",
	["Зациклить"] = "Repeat",
	["нет"] = "off",
	["список"] = "playlist",
	["этот трек"] = "this track",
	["Больше не показывать"] = "Don't show again",
	["Музыка"] = "Music",
	["Подсказка: Звуки работают локально (Пример на Delta: Корневая память - Delta - Workspace - NN-Project - music - туда и вставляете любого формата звук)"] = "Hint: sounds work locally (Delta example: root storage - Delta - Workspace - NN-Project - music - drop audio of any format there)",
	["Файловые функции недоступны в вашем executor, музыка работать не будет."] = "File functions are unavailable in your executor, music won't work.",
	["Не удалось создать папку NN-Project/music."] = "Couldn't create the NN-Project/music folder.",
	["В вашем executor нет getcustomasset, поэтому проиграть файлы не получится."] = "Your executor has no getcustomasset, so files can't be played.",
	["Папка пуста. Положите сюда .mp3 или .ogg файлы."] = "The folder is empty. Put .mp3 or .ogg files here.",
	["в вашем executor нет getcustomasset"] = "your executor has no getcustomasset",
	["Не удалось открыть файл «"] = "Couldn't open file «",
	["Трек не загрузился. Roblox надёжно играет .mp3 и .ogg, другие форматы могут не работать."] = "The track failed to load. Roblox reliably plays .mp3 and .ogg; other formats may not work.",
	["Смещение камеры"] = "Camera offset",
	["Сдвиг камеры по X, Y и Z (не проходит сквозь стены)"] = "Shifts the camera along X, Y and Z (won't pass through walls)",
	["X · вправо"] = "X · right",
	["Y · вверх"] = "Y · up",
	["Z · вперёд"] = "Z · forward",
	["Сбросить камеру"] = "Reset camera",
	["Апельсин"] = "Orange",
	["Золото"] = "Gold",
	["Размер шляпы"] = "Hat size",
	["Высота шляпы"] = "Hat height",
	["Шляпа"] = "Hat",
	["Карточка цели"] = "Target card",
	["Показать превью"] = "Show preview",
	["Объединение двух стилей"] = "Merge two styles",
	["Показывать сразу два стиля ауры"] = "Show two aura styles at once",
	["Второй стиль"] = "Second style",
	["Вид второй ауры"] = "Look of the second aura",
	["HP + логи"] = "HP + logs",
	["Цель в прицеле"] = "Aimed target",
	["Только логи"] = "Logs only",
	["Что считать ударом"] = "What counts as a hit",
	["Радиус попадания"] = "Hit radius",
	["Макс. дистанция до цели"] = "Max distance to target",
	["Звук, когда у цели отнимается HP или по логам"] = "Plays when a target loses HP or by logs",
	["Звук при смерти игрока"] = "Plays a sound when a player dies",
	["Звук"] = "Sound",
	["Какой звук играет"] = "Which sound plays",
	["Громкость"] = "Volume",
	["Звук смерти (громкость)"] = "Death sound volume",
	["Проверить звук"] = "Preview sound",
	["Звук попадания"] = "Hit sound",
	["Звук, когда вы наносите урон"] = "Plays when you deal damage",
	["О скрипте"] = "About this script",
	["Скрипт загружен. Меню открывается кликом по ватермарке или клавишей RightShift."] = "Script loaded. Open the menu by clicking the watermark or pressing RightShift.",
 }
 local function T(s) return EN[s] or s end
 local CONFIG={FxFolderName="NLUI_ClientFX",SnowTexture="rbxasset://textures/particles/smoke_main.dds",RainTexture="rbxasset://textures/particles/smoke_main.dds",RainSquash=-2,DeathParticleTexture="rbxassetid://102651850556408",LowHpThreshold=.30}
local DEATH_SOUNDS = {
	{ Name = "Agpa (1)", Id = 102651850556408 },
	{ Name = "Agpa (2)", Id = 104673402060812 },
	{ Name = "Rust Headshot", Id = 138750331387064 },
	{ Name = "Neverlose", Id = 139452805868562 },
	{ Name = "TF2 Headshot", Id = 138901307926331 },
	{ Name = "Skeet", Id = 140247876667835 },
}
-- Звуки попадания (функция "Звук попадания")
local HIT_SOUNDS = {
	{ Name = "Bubble", Id = 121434237134952 },
	{ Name = "OSU!", Id = 123941247147792 },
}
local SOUND_IDS = {
	Notify = 104673402060812,
	Error = 107294127858629,
	On = 8037925892,
	Off = 8037926758,
	Disintegrate = 102651850556408, -- теперь только прощание при выгрузке; из эффектов смерти убран
	Rain = 1516791621,
	Intro = 91896029011112,
}
local TI = {
	Fast = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Medium = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Slow = TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Expo = TweenInfo.new(0.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
	In = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
	Back = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
}
local AURA_LEVELS = {
	{ Name = T("Низкая"), Rate = 0.6, Glow = 5.5 },
	{ Name = T("Средняя"), Rate = 1.0, Glow = 7.0 },
	{ Name = T("Высокая"), Rate = 1.8, Glow = 9.0 },
}
local UI_SCALES = { 0.8, 1.0, 1.2 }
local NOTIFY_DURATIONS = { 3, 5, 8 }
local GEAR_COLORS = {
	{ Name = T("Фиолетовый"), Color = Color3.fromRGB(150, 90, 255) },
	{ Name = T("Синий"), Color = Color3.fromRGB(60, 120, 255) },
	{ Name = T("Красный"), Color = Color3.fromRGB(255, 60, 70) },
	{ Name = T("Зелёный"), Color = Color3.fromRGB(60, 230, 120) },
	{ Name = T("Белый"), Color = Color3.fromRGB(245, 245, 255) },
	{ Name = T("Чёрный"), Color = Color3.fromRGB(22, 22, 28) },
	{ Name = T("Золотой"), Color = Color3.fromRGB(255, 195, 60) },
	{ Name = T("Розовый"), Color = Color3.fromRGB(255, 100, 200) },
}
local CAPE_MATERIALS = {
	{ Name = "Neon", Material = Enum.Material.Neon },
	{ Name = "Forcefield", Material = Enum.Material.ForceField },
	{ Name = "Glass", Material = Enum.Material.Glass },
}
local SNOW_LEVELS = {
	{ Name = T("Лёгкий"), Rate = 120 },
	{ Name = T("Средний"), Rate = 260 },
	{ Name = T("Сильный"), Rate = 480 },
}
CONFIG.RainLevels = {
	{ Name = "Light", Rate = 260 },
	{ Name = "Original", Rate = 520 },
	{ Name = "Heavy", Rate = 780 },
}
local TIME_PRESETS = {
	{ Name = T("Игровое") },
	{ Name = T("Рассвет"), Clock = 6.2 },
	{ Name = T("День"), Clock = 14 },
	{ Name = T("Закат"), Clock = 18.3 },
	{ Name = T("Ночь"), Clock = 0 },
}
local FOG_MODES = {
	{ Name = T("Игровой") },
	{ Name = T("Выкл"), Start = 900000, End = 1000000, Density = 0, Haze = 0, Color = Color3.fromRGB(190, 186, 210) },
	{ Name = T("Лёгкий"), Start = 40, End = 900, Density = 0.22, Haze = 0.9, Color = Color3.fromRGB(176, 172, 200) },
	{ Name = T("Густой"), Start = 0, End = 260, Density = 0.5, Haze = 2.4, Color = Color3.fromRGB(150, 146, 175) },
	{ Name = T("Кастом."), Custom = true, Start = 30, End = 700, Density = 0.3, Haze = 1.2 },
}
local GRADES = {
	{ Name = T("Нет") },
	{ Name = T("Кино"), Contrast = 0.18, Saturation = 0.2, Brightness = 0.01, Tint = Color3.fromRGB(255, 246, 236) },
	{ Name = T("Холодная"), Contrast = 0.12, Saturation = 0.05, Brightness = 0, Tint = Color3.fromRGB(200, 225, 255) },
	{ Name = T("Тёплая"), Contrast = 0.1, Saturation = 0.15, Brightness = 0.02, Tint = Color3.fromRGB(255, 225, 190) },
	{ Name = T("Ч/Б"), Contrast = 0.2, Saturation = -1, Brightness = 0, Tint = Color3.fromRGB(255, 255, 255) },
	{ Name = T("Яркая"), Contrast = 0.15, Saturation = 0.5, Brightness = 0.03, Tint = Color3.fromRGB(255, 255, 255) },
	{ Name = T("Мрачная"), Contrast = 0.25, Saturation = -0.35, Brightness = -0.06, Tint = Color3.fromRGB(210, 205, 225) },
	{ Name = T("Кастом."), Custom = true, Contrast = 0.12, Saturation = 0.1, Brightness = 0 },
}
local TARGET_STYLES = { "Constellation", "Helix", "Ghost Trail", "Ring", "Orbital Cube", "Orbital", "Swarm" }
local DEATH_TARGETS = { T("Все"), T("Только я"), T("Только другие") }

-- Пользовательские настройки (индексы в списках выше)
local Settings = {
	AuraLevel = 2, UiScale = 2, NotifyDurationIndex = 2, UiSkin = 5,
	GearColor = 1, CapeMaterial = 1, CapeCustomColor = Color3.fromRGB(150,90,255), GradeTintMode=1,
	SnowLevel = 2, RainLevel = 2, WeatherMode = 2, Time = 1, Fog = 1, Grade = 1, TargetStyle = 6, TargetStyle2 = 4, DeathTargets = 1,
	Fov = 70, WaveInterval = 4, WaveRange = 7,
	FogColor = Color3.fromRGB(176, 172, 200), GradeTint = Color3.fromRGB(255, 240, 230),
	FogStrength = 45,
	WmScale = 75, NotifyScale = 100, WmH = 2, WmV = 1, NotifyH = 3, NotifyV = 2,
	TargetFov = 12, TargetRange = 150,
	StretchRes = 0.75, BlurPower = 45, GlowPower = 38,
	FireflyColor = Color3.fromRGB(200, 255, 120), FireflySize = 50, FireflyHeight = options.cameraProfile=="Overhead" and -1 or 5,
	TrailLength = 25, TrailLife = 8, TrailWidth = 12, OrbitCount = 6, CamBounce = 40,
	CryptoTrailStyle=1,CryptoTrailTheme=4,CryptoConnector=1,CryptoTrailSize=12,CryptoSpacing=25,CryptoTrailColor=Color3.fromRGB(148,95,255),
	CryptoAuraStyle=1,CryptoAuraTheme=4,CryptoAuraSize=15,CryptoRadius=38,CryptoOrbitSpeed=15,CryptoAuraColor=Color3.fromRGB(148,95,255),
	BoxSize = 100, BoxAlpha = 45, CrosshairSize = 100,
	ThirdDistance = 10, ThirdFov = 70,
	DeathSound = 1, DeathVolume = 80, HitSound = 1, HitVolume = 70, HitMode = 1, HitRange = 120,
	CamX = 0, CamY = 0, CamZ = 0, -- смещение камеры в десятых долях студа
	MusicVolume = 60, MusicSpeed = 100, MusicLoop = 1, -- плеер: громкость %, скорость %, зацикливание
	HatSize = 100, HatHeight = 0, -- размер шляпы в %, высота в десятых долях студа
	TargetInfoX = 100, TargetInfoY = 24, TargetInfoScale = 100, -- X и Y в половинках процента экрана (200 = 100%)
}
local NSK = NumberSequenceKeypoint.new
local NS = NumberSequence.new

--- Создаёт Instance, выставляет свойства, добавляет детей. Parent ставится последним.
local function Create(className, props, children)
	local inst = Instance.new(className)
    local ok, err = pcall(function()
	local parent = nil
	for key, value in pairs(props or {}) do
		if key == "Parent" then
			parent = value
		else
			inst[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
    end)
    if not ok then inst:Destroy();error(err,0) end
	return inst
end

local function Corner(radius)
	return Create("UICorner", { CornerRadius = radius })
end

local function Tween(inst, info, goal)
	local tw = TweenService:Create(inst, info, goal)
	tw:Play()
	return tw
end

local function Lerp(a, b, t)
	return a + (b - a) * t
end

--- Независимое от FPS экспоненциальное сглаживание: value += (target - value) * ExpAlpha(k, dt)
local function ExpAlpha(speed, dt)
	return 1 - math.exp(-speed * dt)
end
local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _items = {} }, Maid)
end

function Maid:Give(item)
	self._items[#self._items + 1] = item
	return item
end

function Maid:Clean()
	local items = self._items
	self._items = {}
	for i = #items, 1, -1 do
		local item = items[i]
		local ok, err = pcall(function()
        local kind = typeof(item)
		if kind == "RBXScriptConnection" then
			item:Disconnect()
		elseif kind == "Instance" then
			if item:IsA("TweenBase") then
				item:Cancel()
			end
			item:Destroy()
		elseif kind == "function" then
			pcall(item)
		elseif kind == "thread" then
			pcall(task.cancel, item)
		elseif kind == "table" then
			if type(item.Clean) == "function" then
				item:Clean()
			elseif type(item.Destroy) == "function" then
				item:Destroy()
			end
		end
        end)
        if not ok then warn("[NLUI Visuals cleanup] "..tostring(err)) end
	end
end
Maid.Destroy = Maid.Clean

local Root = Maid.new() -- owned resources for this visual session
if registerRollback then registerRollback(function() Root:Clean() end) end
-- Bridge mode uses the existing host ScreenGui, so no Legacy source edit is needed.
Root:Give(NLUI.RaiseScreenGui(hostGui,options.displayOrder))
Root.visualLock=(function()
 local M,groups={},{}
 local binding="NLUIVisualLock_"..tostring({})
 local bound,alive=false,true
 local function tick()
  for id,entry in pairs(groups) do
   local obj=entry.object
   if obj.Parent then
    local ok,err=pcall(function()
     for key,value in pairs(entry.values) do
      local current=obj[key]
      local same=current==value
      if not same and type(current)=="number" and type(value)=="number" then
       same=id=="Time" and math.abs((current-value+12)%24-12)<=.002
        or id~="Time" and math.abs(current-value)<=math.max(1e-5,math.abs(value)*1e-7)
      end
      if not same then
       if entry.onChange then entry.onChange(key,current) end
       obj[key]=value
      end
     end
    end)
    if not ok then warn("[NLUI VisualLock] "..tostring(err));M.clear(id) end
   elseif entry.repair and not entry.pending then
    entry.pending=true
    task.defer(function()
     if alive and groups[id]==entry then
      local ok,err=pcall(entry.repair)
      if not ok then warn("[NLUI VisualLock] "..tostring(err));M.clear(id) end
     end
    end)
   end
  end
 end
 function M.clear(id)
  groups[id]=nil
  if bound and next(groups)==nil then RealRunService:UnbindFromRenderStep(binding);bound=false end
 end
 function M.set(id,obj,values,repair,onChange)
  if not alive then return end
  groups[id]={object=obj,values=values,repair=repair,onChange=onChange}
  if not bound then
   RealRunService:BindToRenderStep(binding,Enum.RenderPriority.Last.Value+1,tick);bound=true
  end
 end
 function M.destroy()
  alive=false;table.clear(groups)
  if bound then RealRunService:UnbindFromRenderStep(binding);bound=false end
 end
 Root:Give(M.destroy)
 return M
end)()
Root.bindingGeneration = {}
Root.suspended = {}
Root.cosmeticIds = {Aura=true,OrbitAura=true,GlowHat=true,Cape=true,TrailTorso=true,TrailFeet=true,FootTrails=true}

-- Хелперы персонажа
local function GetHumanoid(char)
	char = char or LocalPlayer.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function GetRoot(char)
	char = char or LocalPlayer.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function GetCamera()
	return Workspace.CurrentCamera
end

-- Cosmetic effects follow the scene around the character, not the elevated camera.
function Root.weatherOrigin()
    local root = GetRoot()
    if options.cameraProfile=="Overhead" and root and root.Parent then return root.Position end
    local cam = GetCamera()
    if cam then return cam.CFrame.Position + cam.CFrame.LookVector * 20 end
    return nil
end

-- Папка для всех клиентских 3D-эффектов
local OldFx = Workspace:FindFirstChild(CONFIG.FxFolderName)
if OldFx then
	OldFx:Destroy()
end
local FxFolder = Create("Folder", { Name = CONFIG.FxFolderName, Parent = Workspace })
Root:Give(FxFolder)
local AudioFolder = Create("Folder", {Name="NLUI_VisualAudio",Parent=SoundService})
Root:Give(AudioFolder)

-- Общие параметры луча (обновляются перед каждым вызовом)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

--- Raycast, игнорирующий своего персонажа и папку эффектов.
--- respectCollide = true: пропускает детали с CanCollide = false (удобно для пола).
local function Raycast(origin, direction, character, respectCollide)
	local list = { FxFolder }
	if character then
		list[2] = character
	end
	rayParams.FilterDescendantsInstances = list
	rayParams.RespectCanCollide = respectCollide == true
	return Workspace:Raycast(origin, direction, rayParams)
end

--- Привязывает билдер к персонажу: вызывается сейчас и при каждом респавне.
--- builder(char, charMaid, isAlive): charMaid чистится при смерти/респавне/выключении.
--- isAlive() нужно проверять после любых WaitForChild.
local function BindCharacter(parentMaid, builder)
    local owner = Root.bindingOwner
    local ownerGeneration = owner and Root.bindingGeneration[owner]
	local charMaid = Maid.new()
	parentMaid:Give(charMaid)
	local generation = 0

	local function attach(char)
		generation += 1
		local mine = generation
		charMaid:Clean()
		charMaid:Give(task.defer(function()
			local ok, err = pcall(builder, char, charMaid, function()
				return mine == generation and char.Parent ~= nil
			end)
			if not ok then
                warn(T("[NN-Project] Ошибка в модуле: ") .. tostring(err))
                if owner and Root.bindingFailure then
                    task.defer(function()
                        if mine == generation and Root.bindingGeneration[owner] == ownerGeneration then
                            Root.bindingFailure(owner, err)
                        end
                    end)
                end
			end
		end))
	end

	if LocalPlayer.Character then
		attach(LocalPlayer.Character)
	end
	parentMaid:Give(LocalPlayer.CharacterAdded:Connect(attach))
	parentMaid:Give(LocalPlayer.CharacterRemoving:Connect(function()
		generation += 1
		charMaid:Clean()
	end))
	-- Поднимается первым при очистке: отменяет билдеры, которые ещё ждут WaitForChild
	parentMaid:Give(function()
		generation += 1
	end)
end
local Palette = {
	Index = 1,
	Changed = Instance.new("BindableEvent"),
	Schemes = {
		{ Name = T("Неон-фиолет"), A = Color3.fromRGB(150, 90, 255), B = Color3.fromRGB(235, 110, 255) },
		{ Name = T("Мята"), A = Color3.fromRGB(80, 255, 200), B = Color3.fromRGB(80, 160, 255) },
		{ Name = T("Закат"), A = Color3.fromRGB(255, 140, 80), B = Color3.fromRGB(255, 60, 150) },
		{ Name = T("Лайм"), A = Color3.fromRGB(190, 255, 70), B = Color3.fromRGB(60, 230, 140) },
		{ Name = T("Радуга"), Rainbow = true, A = Color3.fromRGB(255, 80, 80), B = Color3.fromRGB(80, 80, 255) },
	{ Name = T("Белый"), A = Color3.fromRGB(255, 255, 255), B = Color3.fromRGB(205, 215, 240) },
	{ Name = T("Вишня"), A = Color3.fromRGB(135, 22, 50), B = Color3.fromRGB(205, 55, 85) },
	{ Name = T("Черника"), A = Color3.fromRGB(28, 42, 125), B = Color3.fromRGB(70, 100, 210) },
	{ Name = T("Голубика"), A = Color3.fromRGB(130, 190, 255), B = Color3.fromRGB(195, 228, 255) },
	{ Name = T("Нежный красный"), A = Color3.fromRGB(255, 125, 125), B = Color3.fromRGB(255, 180, 175) },
	{ Name = T("Апельсин"), A = Color3.fromRGB(255, 115, 0), B = Color3.fromRGB(255, 175, 45) },
	{ Name = T("Золото"), A = Color3.fromRGB(255, 196, 40), B = Color3.fromRGB(255, 228, 125) },
	},
}

-- Keep the original scheme indices stable for existing profiles and hotkeys.
Palette.CustomIndex=#Palette.Schemes+1
Palette.Custom={Name="Custom",A=Palette.Schemes[1].A,B=Palette.Schemes[1].B}
Settings.EffectColorA=Palette.Custom.A;Settings.EffectColorB=Palette.Custom.B
function Palette.Current()
 return Palette.Index==Palette.CustomIndex and Palette.Custom or Palette.Schemes[Palette.Index]
end

function Palette.IsRainbow()
	return Palette.Current().Rainbow == true
end

function Palette.GetColors()
	local scheme = Palette.Current()
	if scheme.Rainbow then
		local t = os.clock() * 0.15
		return Color3.fromHSV(t % 1, 0.75, 1), Color3.fromHSV((t + 0.3) % 1, 0.75, 1)
	end
	return scheme.A, scheme.B
end

function Palette.Sequence()
	local scheme = Palette.Current()
	if scheme.Rainbow then
		local t = os.clock() * 0.15
		local keys = {}
		for i = 0, 4 do
			keys[#keys + 1] = ColorSequenceKeypoint.new(i / 4, Color3.fromHSV((t + i * 0.2) % 1, 0.75, 1))
		end
		return ColorSequence.new(keys)
	end
	return ColorSequence.new(scheme.A, scheme.B)
end
 Root:Give(Palette.Changed)
 local Features,Modules={},{}
 local function IsEnabled(id) return Features[id]==true end
 -- Presentation-only aliases. Never change Player.Name, account identifiers or remote calls.
 Root.streamer={alias="Streamer",other={},next=0,active=false}
 function Root.streamerName(player,username)
  local st=Root.streamer
  if not st.active then return username and player.Name or player.DisplayName end
  if player==LocalPlayer then return st.alias end
  local id=player.UserId
  if not st.other[id] then st.next=st.next+1;st.other[id]=string.format("Player %03d",st.next) end
  return st.other[id]
 end
 -- Keep the HUD below the menu as sibling layers, regardless of HUD child ZIndex.
 local menuLayer=popupHost
 while menuLayer and menuLayer.Parent~=hostGui do menuLayer=menuLayer.Parent end
 if menuLayer and menuLayer:IsA("GuiObject") then
  menuLayer.ZIndex=math.max(2,menuLayer.ZIndex)
 end
 local ScreenGui=Create("Frame",{Name="NLUIVisualOverlay",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=1,Parent=hostGui})
 Root:Give(ScreenGui)
 local THEME={Text=palette.ink,Error=palette.danger,SwitchOn=palette.blue,Background=palette.base,Stroke=palette.line,Panel=palette.card,AccentSoft=palette.blue,Muted=palette.muted}
 -- HUD colors follow the current palette, including future widgets.
 function Root.hudPalette()
  local light=palette.base.R*.2126+palette.base.G*.7152+palette.base.B*.0722>.5
  local ink=palette.ink
  return {bg=palette.base,ink=ink,muted=palette.muted:Lerp(ink,.35),
   textStrokeTransparency=light and 1 or .90,
   widgetStrokeTransparency=light and 1 or .92,
   infoStrokeTransparency=light and 1 or .85,
   accent=palette.blue:Lerp(ink,light and .72 or .45),
   outline=light and Color3.fromRGB(255,255,255) or Color3.fromRGB(0,0,0)}
 end
 Root.hudColors=Root.hudPalette()
 function Root.hudTextStyle(obj)
  obj.TextStrokeColor3=Root.hudColors.outline;obj.TextStrokeTransparency=Root.hudColors.textStrokeTransparency
  obj.TextTransparency=0;obj.TextScaled=false;obj.TextWrapped=false
  obj.TextYAlignment=Enum.TextYAlignment.Center
 end
 -- HUD foreground is independent of panel opacity, even over bright scenery.
 function Root.hudOverlayTextStyle(obj)
  Root.hudTextStyle(obj)
  local c=obj.TextColor3
  local light=c.R*.2126+c.G*.7152+c.B*.0722>.5
  obj.TextStrokeColor3=light and Color3.new(0,0,0) or Color3.new(1,1,1)
  obj.TextStrokeTransparency=.35
 end
 local function Make(class,props,children)
  local skin=props.Skin;props.Skin=nil
  for prop,key in pairs(skin or {}) do props[prop]=THEME[key] end
  return Create(class,props,children)
 end
local function IsFirstPerson()
	local cam = GetCamera()
	if not cam then
		return false
	end
 local char=LocalPlayer.Character
 local head=char and char:FindFirstChild("Head")
 if not head then return false end
 local distance=(cam.CFrame.Position-head.Position).Magnitude
 if cam.CameraType==Enum.CameraType.Scriptable then return distance<1.4 end
 return distance<1.8 and (LocalPlayer.CameraMode==Enum.CameraMode.LockFirstPerson or (cam.Focus.Position-cam.CFrame.Position).Magnitude<1.1)
end

--- ShiftLock: курсор заблокирован по центру экрана
local function IsLockedCenter()
	return UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
end
local function robloxSoundPath(override,id)
 if type(override)=="string" and (override:match("^rbxasset://") or override:match("^rbxassetid://%d+$")) then return override end
 if type(id)=="number" and id>0 and id%1==0 then return "rbxassetid://"..tostring(id) end
 return nil
end
local function PlayAsset(id, volume, lifetime)
 local path=robloxSoundPath(options.localSounds and options.localSounds[id],id)
 if not path then return nil end
 local sound=Create("Sound",{Name="NLUIFX_Sound",SoundId=path,Volume=math.clamp(volume or .5,0,2),Parent=AudioFolder})
 sound:Play();Debris:AddItem(sound,lifetime or 8);return sound
end
-- Local-only currency artwork. No asset loading, character mutation or physics forces.
do
 local C={Themes={"Bitcoin","Monero","Solana","Mixed","Dollars"},MaxTrail=24}
 Root.crypto=C
 local colors={Color3.fromRGB(255,183,54),Color3.fromRGB(255,116,42),Color3.fromRGB(130,97,255),Color3.fromRGB(75,225,125)}
 local function frame(parent,x,y,w,h,col,rotation,round)
  local f=Create("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundColor3=col,BorderSizePixel=0,Rotation=rotation or 0,Parent=parent})
  if round then Create("UICorner",{CornerRadius=UDim.new(1,0),Parent=f}) end
  return f
 end
 local function text(parent,txt,col)
  return Create("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text=txt,TextScaled=true,Font=Enum.Font.GothamBold,TextColor3=col,TextStrokeTransparency=.65,Parent=parent})
 end
 local function anchor(parent)
  return Create("Part",{Name="NLUIFX_CurrencyAnchor",Size=Vector3.new(.1,.1,.1),Transparency=1,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Parent=parent})
 end
 local function gui(parent,part)
  return Create("BillboardGui",{Adornee=part,Enabled=false,AlwaysOnTop=false,LightInfluence=0,MaxDistance=160,Size=UDim2.fromScale(1,1),Parent=parent})
 end
 local function kind(theme,i)
  if theme==4 then return (i-1)%3+1 end
  return theme==5 and 4 or math.clamp(theme,1,3)
 end
 local function coin(folder,theme,i)
  local p=anchor(folder);local g=gui(p,p);local k=kind(theme,i);local col=colors[k]
  local halo=frame(g,.5,.5,.98,.98,col,0,true);halo.BackgroundTransparency=.84
  local disc=frame(g,.5,.5,.76,.76,col,0,true)
  local rim=Create("UIStroke",{Color=col:Lerp(Color3.new(1,1,1),.5),Thickness=2,Parent=disc})
  local inside=frame(disc,.5,.5,.82,.82,Color3.fromRGB(28,24,32),0,true)
  Create("UIStroke",{Color=col,Thickness=1,Transparency=.22,Parent=inside})
  if k==3 then
   for j=1,3 do frame(inside,.5,.28+(j-1)*.22,.59,.13,j==2 and Color3.fromRGB(94,128,255) or Color3.fromRGB(58,236,190),-13,false) end
  elseif k==1 then
   local ink=col:Lerp(Color3.new(1,1,1),.2)
   text(inside,"B",ink)
   frame(inside,.44,.12,.055,.13,ink,0,false);frame(inside,.57,.12,.055,.13,ink,0,false)
   frame(inside,.44,.88,.055,.13,ink,0,false);frame(inside,.57,.88,.055,.13,ink,0,false)
  else
   text(inside,k==2 and "M" or "$",col:Lerp(Color3.new(1,1,1),.2))
  end
  return {Part=p,Gui=g,Halo=halo,Rim=rim,BaseColor=col}
 end
 local function tint(o,color)
  if o.Color~=color then o.Color=color;o.Halo.BackgroundColor3=color;o.Rim.Color=color:Lerp(Color3.new(1,1,1),.35) end
 end
 local function connector(o,mode)
  if mode==1 then return end
  local g=gui(o.Part,o.Part);local f=frame(g,.5,.5,1,1,Color3.new(1,1,1),0,false);f.BackgroundTransparency=1
  local items={}
  if mode==2 then
   for i=1,4 do
    local r=frame(f,(i-.5)/4,.5,.36,.65,Color3.new(1,1,1),i%2==0 and -12 or 12,true);r.BackgroundTransparency=1
    items[#items+1]=Create("UIStroke",{Thickness=2,Color=Color3.new(1,1,1),Parent=r})
   end
  elseif mode==3 then
   -- Zigzag in billboard plane: normalized points and explicit segment lengths.
   local points={{.03,.5},{.22,.17},{.39,.77},{.55,.25},{.72,.8},{.97,.5}}
   for i=1,#points-1 do
    local a,b=points[i],points[i+1];local dx,dy=b[1]-a[1],(b[2]-a[2])*.35
    items[#items+1]=frame(f,(a[1]+b[1])/2,(a[2]+b[2])/2,math.sqrt(dx*dx+dy*dy)+.025,.13,Color3.new(1,1,1),math.deg(math.atan2(dy,dx)),true)
   end
  else
   for i=1,2 do
    local note=frame(f,i/3,.5,.38,.8,Color3.fromRGB(36,128,76),i==1 and -12 or 12,false)
    Create("UIStroke",{Color=Color3.fromRGB(145,245,165),Thickness=1,Parent=note});text(note,"$",Color3.fromRGB(215,255,220))
   end
  end
  o.Link=g;o.LinkFrame=f;o.LinkItems=items;o.LinkMode=mode
 end
 local function link(o,prev,color)
  if not o.Link then return end
  if not prev or not prev.Gui.Enabled then o.Link.Enabled=false;return end
  local delta=prev.Part.Position-o.Part.Position;local gap=delta.Magnitude
  if gap<.2 or gap>10 then o.Link.Enabled=false;return end
  local cam=GetCamera()
  if not cam then o.Link.Enabled=false;return end
  local a=cam:WorldToViewportPoint(o.Part.Position);local b=cam:WorldToViewportPoint(prev.Part.Position)
  if a.Z<=0 or b.Z<=0 or math.abs(b.X-a.X)+math.abs(b.Y-a.Y)<3 then o.Link.Enabled=false;return end
  o.Link.StudsOffsetWorldSpace=delta*.5
  o.Link.Size=UDim2.fromScale(gap*.8,gap*.8)
  o.LinkFrame.Size=UDim2.fromScale(1,.35)
  o.LinkFrame.Rotation=math.deg(math.atan2(b.Y-a.Y,b.X-a.X))
  if o.LinkColor~=color then
   o.LinkColor=color
   for _,obj in ipairs(o.LinkItems) do if obj:IsA("UIStroke") then obj.Color=color else obj.BackgroundColor3=color end end
  end
  o.Link.Enabled=true
 end
 function C.aura(root,cmaid)
  local folder=Create("Folder",{Name="NLUIFX_CryptoAura",Parent=FxFolder});cmaid:Give(folder)
  local count=math.clamp(math.floor(Settings.OrbitCount),2,16);local coins={}
  for i=1,count do coins[i]=coin(folder,Settings.CryptoAuraTheme,i);coins[i].Part.Position=root.Position;coins[i].Gui.Enabled=true end
  local auraAnchor=anchor(folder);local glow=gui(auraAnchor,auraAnchor);local layers={};local glowColor
  for i,scale in ipairs({1,.75,.5}) do
   local ring=frame(glow,.5,.5,scale,scale,Settings.CryptoAuraColor,0,true);ring.BackgroundTransparency=.96
   local stroke=Create("UIStroke",{Color=Settings.CryptoAuraColor,Thickness=1,Transparency=.82,Parent=ring});layers[i]={ring,stroke}
  end
  auraAnchor.Position=root.Position;glow.Enabled=true
  local phase=0;local last=os.clock();local nextTick=0
  cmaid:Give(RunService.Heartbeat:Connect(function()
   local now=os.clock();if now<nextTick then return end;nextTick=now+1/30
   local dt=math.min(now-last,.1);last=now
   if not root.Parent then return end
   phase=(phase+dt*Settings.CryptoOrbitSpeed/10)%(math.pi*2)
   local center=root.Position;local col=Settings.CryptoAuraColor;local radius=Settings.CryptoRadius/10
   auraAnchor.Position=center;local glowSize=radius*1.45*(1+.06*math.sin(now*2));glow.Size=UDim2.fromScale(glowSize,glowSize)
   if glowColor~=col then glowColor=col;for _,layer in ipairs(layers) do layer[1].BackgroundColor3=col;layer[2].Color=col end end
   for i,o in ipairs(coins) do
    local angle=phase+2*math.pi*(i-1)/count
    o.Part.Position=center+Vector3.new(math.cos(angle)*radius,.25+math.sin(angle*2+now)*.8,math.sin(angle)*radius)
    local size=Settings.CryptoAuraSize/10*(.94+.06*math.sin(now*3+i))
    o.Gui.Size=UDim2.fromScale(size,size);tint(o,col)
   end
  end))
 end
 function C.trail(root,cmaid,mode)
  local folder=Create("Folder",{Name="NLUIFX_CryptoTrail",Parent=FxFolder});cmaid:Give(folder)
  local pool={};local active={};local cursor=0;local previous=nil;local nextTick=0;local serial=0;local lastSample
  -- Mixed pool cycles 1,2,3. Capacity is divisible by three.
  for i=1,C.MaxTrail do local o=coin(folder,Settings.CryptoTrailTheme,i);connector(o,Settings.CryptoConnector);pool[i]=o end
  local function hide(o) o.Gui.Enabled=false;if o.Link then o.Link.Enabled=false end end
  local function clear()
   for _,o in ipairs(active) do hide(o) end;table.clear(active);previous=nil;lastSample=nil
  end
  local function add(pos,now,path)
   cursor=cursor%C.MaxTrail+1;local o=pool[cursor]
   if o.Gui.Enabled then for j,v in ipairs(active) do if v==o then table.remove(active,j);break end end end
   hide(o);serial+=1;o.Serial=serial;o.Born=now;o.Path=path;o.Part.Position=pos
   o.Prev=previous;o.PrevSerial=previous and previous.Serial or 0
   o.Gui.Size=UDim2.fromScale(Settings.CryptoTrailSize/10,Settings.CryptoTrailSize/10);tint(o,Settings.CryptoTrailColor);o.Gui.Enabled=true
   active[#active+1]=o;previous=o
  end
  local path=0
  cmaid:Give(RunService.Heartbeat:Connect(function()
   local now=os.clock();if now<nextTick then return end;nextTick=now+1/20
   if not root.Parent then clear();return end
   local pos=root.Position+Vector3.new(0,mode=="feet" and -2.4 or .15,0)
   local spacing=Settings.CryptoSpacing/10
   if not lastSample then lastSample=pos end
   local delta=pos-lastSample;local distance=delta.Magnitude
   if distance>32 then clear();lastSample=pos;path=0
   elseif distance>=spacing then
    local n=math.min(4,math.floor(distance/spacing));local step=distance/n
    for j=1,n do path+=step;add(lastSample+delta*(j/n),now,path) end
    lastSample=pos
   end
   local life=Settings.TrailLife*.1;local col=Settings.CryptoTrailColor
   for i=#active,1,-1 do
    local o=active[i];local age=now-o.Born
    if age>=life or path-o.Path>Settings.TrailLength then hide(o);table.remove(active,i)
    else
     local fade=math.clamp((life-age)/(life*.4),0,1);local size=Settings.CryptoTrailSize/10*fade
     o.Gui.Size=UDim2.fromScale(size,size);tint(o,col)
    end
   end
   for _,o in ipairs(active) do
    local prev=o.Prev
    link(o,prev and prev.Serial==o.PrevSerial and prev or nil,col)
   end
   if previous and not previous.Gui.Enabled then previous=nil end
  end))
 end
end

local function makeTrailModule(mode)
	local M = {}
	local maid
	local live = {}

	local function apply(entry)
		entry.Trail.Lifetime = Settings.TrailLife * 0.1
		entry.Trail.MaxLength = Settings.TrailLength
		local half = Settings.TrailWidth * 0.05
		entry.A0.Position = entry.Base + Vector3.new(0, half, 0)
		entry.A1.Position = entry.Base - Vector3.new(0, half, 0)
	end

	function M.Refresh()
		for _, entry in ipairs(live) do
			if entry.Trail.Parent then
				apply(entry)
			end
		end
	end

	function M.Enable()
		maid = Maid.new()
		live = {}
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not humanoid or not root or not isAlive() then
				return
			end
			live = {}
			if Settings.CryptoTrailStyle==2 then Root.crypto.trail(root,cmaid,mode);return end
			local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
			local targets = {}
			if mode == "torso" then
				local torso = char:WaitForChild(r15 and "UpperTorso" or "Torso", 5)
				if torso then
					targets[1] = { Part = root, Base = root.CFrame:PointToObjectSpace(torso.Position) }
				end
			else
				for _, name in ipairs(r15 and { "LeftFoot", "RightFoot" } or { "Left Leg", "Right Leg" }) do
					local part = char:WaitForChild(name, 5)
					if part then
						targets[#targets + 1] = { Part = root, Base = root.CFrame:PointToObjectSpace(part.Position) + Vector3.new(0, -part.Size.Y / 2 + 0.15, 0) }
					end
				end
			end
			if not isAlive() then
				return
			end

			local entries = {}
			for _, target in ipairs(targets) do
				local a0 = Create("Attachment", { Parent = target.Part })
				local a1 = Create("Attachment", { Parent = target.Part })
				local trail = Create("Trail", {
					Attachment0 = a0, Attachment1 = a1, MinLength = 0.05, FaceCamera = mode == "feet",
					LightEmission = 1, LightInfluence = 0, Enabled = false, Color = Palette.Sequence(),
					Transparency = NS({ NSK(0, 0.1), NSK(1, 1) }), WidthScale = NS({ NSK(0, 1), NSK(1, 0) }),
					Parent = target.Part,
				})
				local entry = { Trail = trail, A0 = a0, A1 = a1, Base = target.Base }
				apply(entry)
				cmaid:Give(trail)
				cmaid:Give(a0)
				cmaid:Give(a1)
				entries[#entries + 1] = entry
				live[#live + 1] = entry
			end

			local function applyColors()
				local sequence = Palette.Sequence()
				for _, entry in ipairs(entries) do
					entry.Trail.Color = sequence
				end
			end
			cmaid:Give(Palette.Changed.Event:Connect(applyColors))

			local smooth, colorTimer = 0, 0
			cmaid:Give(RunService.Heartbeat:Connect(function(dt)
				if not root.Parent then
					return
				end
				smooth += (root.AssemblyLinearVelocity.Magnitude - smooth) * ExpAlpha(10, dt)
				local moving = smooth > 3
				for _, entry in ipairs(entries) do
					if entry.Trail.Enabled ~= moving then
						entry.Trail.Enabled = moving
					end
				end
				if Palette.IsRainbow() then
					colorTimer += dt
					if colorTimer > 0.1 then
						colorTimer = 0
						applyColors()
					end
				end
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		live = {}
	end

	return M
end

Modules.TrailTorso = makeTrailModule("torso")
Modules.TrailFeet = makeTrailModule("feet")

-- ----------------------------------------------------------------------------
-- 7.2 Aura: частицы вокруг тела + мягкое свечение, которое дышит и растёт со скоростью
-- ----------------------------------------------------------------------------
Modules.Aura = (function()
	local M = {}
	local maid

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not root or not isAlive() then
				return
			end
			local level = AURA_LEVELS[Settings.AuraLevel]

			-- Контейнеры-Attachment на трёх высотах тела; в каждом два эмиттера
			local emitterData = {}
			for _, height in ipairs({ -1.4, 0, 1.4 }) do
				local att = Create("Attachment", { Name = "NLUIFX_AuraContainer", Position = Vector3.new(0, height, 0), Parent = root })
				cmaid:Give(att)

				-- Лёгкие "мотыльки": медленно плывут вверх и тают
				local motes = Create("ParticleEmitter", {
					Name = "NLUIFX_Motes",
					Color = Palette.Sequence(),
					LightEmission = 1,
					LightInfluence = 0,
					Size = NS({ NSK(0, 0), NSK(0.2, 0.45), NSK(1, 0) }),
					Transparency = NS({ NSK(0, 1), NSK(0.15, 0.2), NSK(1, 1) }),
					Lifetime = NumberRange.new(1.2, 2.4),
					Rate = 6 * level.Rate,
					Speed = NumberRange.new(0.5, 2.5),
					SpreadAngle = Vector2.new(180, 180),
					Drag = 1.5,
					Acceleration = Vector3.new(0, 1.2, 0),
					Rotation = NumberRange.new(0, 360),
					RotSpeed = NumberRange.new(-60, 60),
					LockedToPart = false,
					Parent = att,
				})
				-- Редкие яркие искры, быстро взлетают
				local embers = Create("ParticleEmitter", {
					Name = "NLUIFX_Embers",
					Color = Palette.Sequence(),
					LightEmission = 1,
					LightInfluence = 0,
					Size = NS({ NSK(0, 0.25), NSK(1, 0) }),
					Transparency = NS({ NSK(0, 0), NSK(1, 1) }),
					Lifetime = NumberRange.new(0.6, 1.1),
					Rate = 2.5 * level.Rate,
					Speed = NumberRange.new(1, 3),
					SpreadAngle = Vector2.new(60, 60),
					Acceleration = Vector3.new(0, 5, 0),
					LockedToPart = false,
					Parent = att,
				})
				emitterData[#emitterData + 1] = { Emitter = motes, Base = 6 * level.Rate }
				emitterData[#emitterData + 1] = { Emitter = embers, Base = 2.5 * level.Rate }
			end

			-- Свечение: несколько вложенных полупрозрачных кругов дают мягкий радиальный градиент
			local glow = Create("BillboardGui", {
				Name = "NLUIFX_AuraGlow",
				Adornee = root,
				AlwaysOnTop = false,
				LightInfluence = 0,
				Size = UDim2.fromScale(level.Glow, level.Glow),
				Parent = root,
			})
			cmaid:Give(glow)
			local layers = {}
			for i, scale in ipairs({ 1, 0.82, 0.66, 0.52, 0.4, 0.3 }) do
				layers[i] = Create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(scale, scale),
					BackgroundTransparency = 0.94,
					BorderSizePixel = 0,
					Parent = glow,
				}, { Corner(UDim.new(1, 0)) })
			end

			local function applyColors()
				local A, B = Palette.GetColors()
				local sequence = Palette.Sequence()
				for _, data in ipairs(emitterData) do
					data.Emitter.Color = sequence
				end
				for i, layer in ipairs(layers) do
					layer.BackgroundColor3 = A:Lerp(B, (i - 1) / (#layers - 1))
				end
			end
			applyColors()
			cmaid:Give(Palette.Changed.Event:Connect(applyColors))

			local smooth = 0
			local renderName = "NLUI_ParticleAura"
			RunService:BindToRenderStep(renderName, Enum.RenderPriority.Last.Value, function(dt)
				if not root.Parent then
					return
				end
				dt = math.clamp(dt, 0, 0.1)
				local speed = root.AssemblyLinearVelocity.Magnitude
				smooth += (speed - smooth) * ExpAlpha(8, dt)

				-- Размер свечения = база * (1 + дыхание sin + прирост от скорости)
				local pulse = 1 + math.sin(os.clock() * 2.2) * 0.07 + math.clamp(smooth / 80, 0, 0.2)
				local size = level.Glow * pulse
				glow.Size = UDim2.fromScale(size, size)

				local boost = 1 + math.clamp(smooth / 25, 0, 1.5)
                for _, data in ipairs(emitterData) do
                    local rate=data.Base*boost
                    if math.abs(data.Emitter.Rate-rate)>0.01 then data.Emitter.Rate=rate end
                end
                if Palette.IsRainbow() then applyColors() end
			end)
			cmaid:Give(function() RunService:UnbindFromRenderStep(renderName) end)
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 7.3 FootTrails: светящиеся отпечатки на полу (пул деталей, без спама Instance)
-- ----------------------------------------------------------------------------
Modules.FootTrails = (function()
	local M = {}
	local maid
	local pool, all = {}, {}

	local function release(rec)
		if rec.Tween then
			rec.Tween:Cancel()
			rec.Tween = nil
		end
		rec.Part.Parent = nil
		pool[#pool + 1] = rec
	end

	local function newRecord()
		local part = Create("Part", {
			Name = "NLUIFX_Footprint",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Cylinder, -- ось цилиндра = X, поэтому ставим её вдоль нормали
			Size = Vector3.new(0.05, 1.3, 0.8),
			Transparency = 1,
		})
		local sparks = Create("ParticleEmitter", {
			Rate = 0,
			Lifetime = NumberRange.new(0.25, 0.5),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(35, 35),
			Acceleration = Vector3.new(0, -12, 0),
			Drag = 2,
			Size = NS({ NSK(0, 0.28), NSK(1, 0) }),
			Transparency = NS({ NSK(0, 0), NSK(1, 1) }),
			LightEmission = 1,
			LightInfluence = 0,
			EmissionDirection = Enum.NormalId.Right, -- локальная +X = нормаль поверхности
			Parent = part,
		})
		local rec = { Part = part, Sparks = sparks, Tween = nil }
		all[#all + 1] = rec
		return rec
	end

	--- Ставит отпечаток: forward лежит в плоскости поверхности, side = -1 (левая) / +1 (правая нога)
	local function place(position, normal, forward, side, big)
		local rec = table.remove(pool) or newRecord()
		if rec.Tween then
			rec.Tween:Cancel()
			rec.Tween = nil
		end
		local part = rec.Part
		local A, B = Palette.GetColors()
		local color = side > 0 and A or B
		local length = big and 1.7 or 1.25
		local width = big and 1.0 or 0.75

		local right = forward:Cross(normal)
		local center = position + right * side * 0.42 + normal * 0.04

		part.Size = Vector3.new(0.05, length, width)
		part.CFrame = CFrame.fromMatrix(center, normal, forward) -- X = нормаль, Y = направление шага
		part.Color = color
		part.Transparency = 0.2
		part.Parent = FxFolder
		rec.Sparks.Color = ColorSequence.new(color)
		rec.Sparks:Emit(big and 6 or 3)

		local tw = TweenService:Create(part, TweenInfo.new(big and 1.6 or 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Transparency = 1,
			Size = Vector3.new(0.05, length * 0.55, width * 0.55),
		})
		rec.Tween = tw
		tw.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and rec.Tween == tw then
				release(rec)
			end
		end)
		tw:Play()
	end

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not humanoid or not root or not isAlive() then
				return
			end

			local lastPos = root.Position
			local travelled = 0 -- пройденная по земле дистанция с прошлого шага
			local side = 1

			cmaid:Give(RunService.Heartbeat:Connect(function()
				if humanoid.Health <= 0 then
					return
				end
				local pos = root.Position
				local dx, dz = pos.X - lastPos.X, pos.Z - lastPos.Z
				lastPos = pos

				-- В воздухе следов нет; дистанция обнуляется
				if humanoid.FloorMaterial == Enum.Material.Air then
					travelled = 0
					return
				end
				local moved = math.sqrt(dx * dx + dz * dz)
				if moved > 6 then -- телепорт
					travelled = 0
					return
				end
				local vel = root.AssemblyLinearVelocity
				local horizontal = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
				if horizontal < 2 then
					travelled = 0
					return
				end

				travelled += moved
				local sprinting = horizontal > 20
				local stride = sprinting and 3.4 or 2.3 -- расстояние между шагами
				if travelled < stride then
					return
				end
				travelled = 0

				-- Луч вниз находит пол прямо под ногами
				local result = Raycast(root.Position, Vector3.new(0, -6, 0), char, true)
				if not result then
					return
				end
				local forward = Vector3.new(vel.X, 0, vel.Z)
				forward = forward - result.Normal * forward:Dot(result.Normal) -- проекция на плоскость пола
				if forward.Magnitude < 1e-3 then
					return
				end
				side = -side
				place(result.Position, result.Normal, forward.Unit, side, sprinting)
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		for _, rec in ipairs(all) do
			if rec.Tween then
				rec.Tween:Cancel()
				rec.Tween = nil
			end
			rec.Part:Destroy()
		end
		pool, all = {}, {}
	end

	return M
end)()


-- ----------------------------------------------------------------------------
-- 7.4 Общие хелперы экипировки и свечения
-- ----------------------------------------------------------------------------
--- Мягкое свечение из вложенных полупрозрачных кругов (BillboardGui, размер в студах)
local function BuildGlow(parent, adornee, studs, alpha)
	local gui = Create("BillboardGui", {
		Name = "NLUIFX_Glow", Adornee = adornee, AlwaysOnTop = false, LightInfluence = 0,
		Size = UDim2.fromScale(studs, studs), Parent = parent,
	})
	local layers = {}
	for i, scale in ipairs({ 1, 0.78, 0.58, 0.4, 0.26 }) do
		layers[i] = Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(scale, scale), BackgroundTransparency = alpha or 0.9, BorderSizePixel = 0, Parent = gui,
		}, { Corner(UDim.new(1, 0)) })
	end
	return gui, layers
end

local function GearColor()
	return Settings.GearColor==#GEAR_COLORS+1 and Settings.CapeCustomColor or GEAR_COLORS[Settings.GearColor].Color
end

local function ApplyGearLook(part, material, color)
	part.Material = material
	part.Color = color
	part.Reflectance = 0
	if material == Enum.Material.Glass then
		part.Transparency = 0.35
		part.Reflectance = 0.1
	elseif material == Enum.Material.Neon then
		part.Transparency = 0.08
	else
		part.Transparency = 0
	end
end

local function GetTorso(char, humanoid)
	return char:WaitForChild(humanoid.RigType == Enum.HumanoidRigType.R15 and "UpperTorso" or "Torso", 10)
end

-- ----------------------------------------------------------------------------
-- 7.5 Cape: плащ ИЗ ОДНОГО БЛОКА на шарнире (пружина зависит от скорости и падения)
-- ----------------------------------------------------------------------------
Modules.Cape = (function()
	local M = {}
	local maid,activeBlock

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not humanoid or not root or not isAlive() then
				return
			end
			local torso = GetTorso(char, humanoid)
			if not torso or not isAlive() then
				return
			end
			local torsoName = torso.Name

			local width = math.clamp(torso.Size.X * 0.95, 1.4, 2.4)
			local height, thickness = 3.3, 0.1
			local anchorLocal = Vector3.new(0, torso.Size.Y * 0.5 - 0.1, torso.Size.Z * 0.5 + 0.05)

			local block = Create("Part", {
				Name = "NLUIFX_Cape", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
				Massless = true, CastShadow = false, Size = Vector3.new(width, height, thickness), Parent = FxFolder,
			})
			cmaid:Give(block)
            activeBlock=block
            cmaid:Give(function() if activeBlock==block then activeBlock=nil end end)
			ApplyGearLook(block, CAPE_MATERIALS[Settings.CapeMaterial].Material, GearColor())

			-- Две пружины: наклон назад (angle) и раскачивание в стороны (roll)
			local angle, angVel, roll, rollVel = 0.05, 0, 0, 0
			cmaid:Give(RunService.RenderStepped:Connect(function(dt)
				if not root.Parent then
					return
				end
				-- торс ищется заново каждый кадр: при смене аватара плащ не слетает
				local torso = char:FindFirstChild(torsoName) or root
				dt = math.min(dt, 0.1)
				local rootCF = root.CFrame
				local vel = root.AssemblyLinearVelocity
				local forwardSpeed = vel:Dot(rootCF.LookVector)
				local sideSpeed = vel:Dot(rootCF.RightVector)
				local speedFactor = math.clamp(vel.Magnitude / 30, 0, 1)

				-- Бег вперёд отбрасывает плащ назад; падение раздувает его вверх
				local target = 0.05 + math.clamp(forwardSpeed * 0.035, 0, 1.0)
				target += math.clamp(-vel.Y * 0.012, 0, 0.9)
				target += math.sin(os.clock() * 9) * 0.04 * speedFactor
				local rollTarget = math.clamp(-sideSpeed * 0.02, -0.5, 0.5)

				local k, c = 110, 11
				angVel += ((target - angle) * k - angVel * c) * dt
				angle = math.clamp(angle + angVel * dt, 0.03, 1.45)
				rollVel += ((rollTarget - roll) * k - rollVel * c) * dt
				roll += rollVel * dt

				local anchor = torso.CFrame:PointToWorldSpace(anchorLocal)
				local torsoCF = torso.CFrame
				local rot = torsoCF - torsoCF.Position -- ориентация берётся от торса: плащ как приклеенный
				-- шарнир наверху: поворот вокруг X отклоняет низ блока назад (+Z корня)
				block.CFrame = CFrame.new(anchor) * rot * CFrame.Angles(-angle, 0, roll) * CFrame.new(0, -height / 2, thickness / 2)
			end))
		end)
	end

 function M.Refresh()
  if activeBlock and activeBlock.Parent then ApplyGearLook(activeBlock,CAPE_MATERIALS[Settings.CapeMaterial].Material,GearColor()) end
 end
	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 7.7 OrbitAura: шары на орбитах с лентами; у каждого шара своя пружина (bounce при ходьбе и прыжке)
-- ----------------------------------------------------------------------------
Modules.OrbitAura = (function()
	local M = {}
	local maid

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not root or not isAlive() then
				return
			end
			if Settings.CryptoAuraStyle==2 then Root.crypto.aura(root,cmaid);return end
			local folder = Create("Folder", { Name = "NLUIFX_OrbitAura", Parent = FxFolder })
			cmaid:Give(folder)

			local orbs = {}
			for i = 1, Settings.OrbitCount do
				local part = Create("Part", {
					Name = "Orb" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5),
					Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanQuery = false,
					CanTouch = false, CastShadow = false, CFrame = root.CFrame, Parent = folder,
				})
				local a0 = Create("Attachment", { Position = Vector3.new(0, 0.28, 0), Parent = part })
				local a1 = Create("Attachment", { Position = Vector3.new(0, -0.28, 0), Parent = part })
				local trail = Create("Trail", {
					Attachment0 = a0, Attachment1 = a1, Lifetime = 0.9, MinLength = 0.02, FaceCamera = true,
					LightEmission = 1, LightInfluence = 0, Enabled = false,
					Transparency = NS({ NSK(0, 0.05), NSK(1, 1) }),
					WidthScale = NS({ NSK(0, 1), NSK(1, 0.1) }),
					Parent = part,
				})
				local _, layers = BuildGlow(part, part, 2.4, 0.9)
				local ring = (i - 1) % 2 + 1
				orbs[i] = {
					Part = part, Trail = trail, Layers = layers, Ring = ring,
					Phase = math.floor((i - 1) / 2) * (math.pi * 2 / (ring == 1 and math.ceil(Settings.OrbitCount / 2) or math.floor(Settings.OrbitCount / 2))),
					Dir = ring == 1 and 1 or -0.8,
					-- пружина: разная жёсткость и "ленивость" у каждого шара, чтобы не выглядели приклеенными
					Off = Vector3.zero, OffVel = Vector3.zero, K = 45 + i * 9, Lag = 0.05 + i * 0.006,
				}
			end

			local function applyColors()
				local A, B = Palette.GetColors()
				for i, orb in ipairs(orbs) do
					local c = (i % 2 == 0) and A or B
					orb.Part.Color = c
					orb.Trail.Color = ColorSequence.new(c, (i % 2 == 0) and B or A)
					for _, layer in ipairs(orb.Layers) do
						layer.BackgroundColor3 = c
					end
				end
			end
			applyColors()
			cmaid:Give(Palette.Changed.Event:Connect(applyColors))

			local parts, cframes = {}, {}
			for i, orb in ipairs(orbs) do
				parts[i] = orb.Part
				cframes[i] = CFrame.new()
			end

			local angleBase, smooth = 0, 0
			local lastRootPosition
			local renderName = "NLUI_OrbitalAura"
			RunService:BindToRenderStep(renderName, Enum.RenderPriority.Last.Value, function(dt)
				if not root.Parent then
					return
				end
				dt = math.clamp(dt, 0, 0.1)
				local steps = math.max(1, math.ceil(dt * 60))
				local h = dt / steps
				local vel = root.AssemblyLinearVelocity
				local horizontal = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
				smooth += (vel.Magnitude - smooth) * ExpAlpha(6, dt)
				local speedFactor = math.clamp(horizontal / 20, 0, 1)
				angleBase += dt * 1.5 * (1 + math.clamp(smooth / 40, 0, 0.8))
				local t = os.clock()
				-- покачивание в такт шагам
				local bob = math.sin(t * (7 + speedFactor * 3)) * 0.18 * speedFactor
				local center = root.Position + Vector3.new(0, 0.3 + math.sin(t * 1.3) * 0.2, 0)
				local yaw = t * 0.3
                local p1 = CFrame.new(center) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.rad(28))
                local p2 = CFrame.new(center) * CFrame.Angles(0, yaw + math.pi / 2, 0) * CFrame.Angles(0, 0, math.rad(-28))
                local rootPosition = root.Position
                local resetTrails = not lastRootPosition or (rootPosition - lastRootPosition).Magnitude > 24
                lastRootPosition = rootPosition

				for i, orb in ipairs(orbs) do
					-- цель пружины: шар отстаёт от движения (бег, прыжок, падение) и затем возвращается с отскоком
					local target = Vector3.new(-vel.X, -vel.Y * 0.6, -vel.Z) * orb.Lag
					if target.Magnitude > 1.8 then
						target = target.Unit * 1.8
					end
					if resetTrails then
                        orb.Off, orb.OffVel = Vector3.zero, Vector3.zero
                        orb.Trail.Enabled = false
                    end
                    -- Keep the NN spring but bound the integration step at low FPS.
                    for _ = 1, steps do
                        local acc = (target - orb.Off) * orb.K - orb.OffVel * 7
                        orb.OffVel += acc * h
                        orb.Off += orb.OffVel * h
                    end
                    local plane = orb.Ring == 1 and p1 or p2
					local theta = angleBase * orb.Dir + orb.Phase
					local local_ = Vector3.new(math.cos(theta) * 3.4, 0, math.sin(theta) * 2.9)
					local bobI = (i % 2 == 0) and bob * 0.4 or -bob * 0.4
					cframes[i] = CFrame.new(plane:PointToWorldSpace(local_) + orb.Off + Vector3.new(0, bob + bobI, 0))
				end
				Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
                if resetTrails then
                    for _, orb in ipairs(orbs) do
                        orb.Trail:Clear()
                        orb.Trail.Enabled = true
                    end
                end

				if Palette.IsRainbow() then applyColors() end
			end)
			cmaid:Give(function() RunService:UnbindFromRenderStep(renderName) end)
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 7.8 GlowHat: коническая шляпа из светящихся лучей (Beam) - без блоков и текстур
-- ----------------------------------------------------------------------------
Modules.GlowHat = (function()
	local M = {}
	local maid,refreshGeometry
	local SIDES = 12

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local head = char:WaitForChild("Head", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not head or not root or not isAlive() then
				return
			end
			-- Шляпа следует оригинальной голове, включая анимацию; физика не меняется.
						local size = Settings.HatSize / 100
			local baseY = head.Size.Y * 0.5 - 0.05 + Settings.HatHeight / 10 -- высота: смещение вверх / вниз
			local brimR, hatH = 1.65 * size, 0.75 * size -- широкие поля и низкий конус
			local midH = 0.38 * size
			local wk = math.clamp(size, 0.75, 1.5) -- толщина лучей растёт вместе с размером
			local midR = brimR * (1 - midH / hatH)

			local function point(radius, height, k)
				local a = (k - 1) / SIDES * math.pi * 2
				return Vector3.new(math.cos(a) * radius, baseY + height, math.sin(a) * radius)
			end
			local function att(pos)
				local a = Create("Attachment", { Name = "NLUIFX_HatAttachment", Position = pos, Parent = head })
				cmaid:Give(a)
				return a
			end

			local brim, mid = {}, {}
			for k = 1, SIDES do
				brim[k] = att(point(brimR, -0.1, k))
				mid[k] = att(point(midR, midH, k))
			end
			local tip = att(Vector3.new(0, baseY + hatH, 0))

			local beams = {}
			local function beam(a0, a1, width)
				local b = Create("Beam", {
					Name = "NLUIFX_HatBeam", Attachment0 = a0, Attachment1 = a1, Width0 = width, Width1 = width, Segments = 1,
					LightEmission = 1, LightInfluence = 0, FaceCamera = true,
					Transparency = NS(0.1), Parent = head,
				})
				cmaid:Give(b)
				beams[#beams + 1] = b
			end
			for k = 1, SIDES do
				local nxt = k % SIDES + 1
				beam(brim[k], tip, 0.05 * wk)        -- рёбра конуса
				beam(brim[k], brim[nxt], 0.09 * wk)  -- поля шляпы
				beam(mid[k], mid[nxt], 0.045 * wk)   -- средний обруч
			end

			-- Мягкое свечение вокруг шляпы и искры на кончике
			local gui, layers = BuildGlow(head, head, 3.4 * size, 0.93)
			gui.StudsOffset = Vector3.new(0, baseY + 0.3, 0)
			cmaid:Give(gui)
			local sparkAtt = att(Vector3.new(0, baseY + hatH, 0))
			local sparks = Create("ParticleEmitter", {
				Name = "NLUIFX_HatSparks", Rate = 4, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.5, 1.5),
				SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 1.5, 0),
				Size = NS({ NSK(0, 0.25), NSK(1, 0) }), Transparency = NS({ NSK(0, 0), NSK(1, 1) }),
				LightEmission = 1, LightInfluence = 0, Parent = sparkAtt,
			})

            local function refresh()
                if not isAlive() or not head.Parent then return end
                size=Settings.HatSize/100
                baseY=head.Size.Y*.5-.05+Settings.HatHeight/10
                brimR,hatH=1.65*size,.75*size
                midH=.38*size;wk=math.clamp(size,.75,1.5)
                midR=brimR*(1-midH/hatH)
                for k=1,SIDES do
                    brim[k].Position=point(brimR,-.1,k)
                    mid[k].Position=point(midR,midH,k)
                    local j=(k-1)*3
                    for i,w in ipairs({.05,.09,.045}) do
                        local beam=beams[j+i];beam.Width0=w*wk;beam.Width1=w*wk
                    end
                end
                tip.Position=Vector3.new(0,baseY+hatH,0)
                sparkAtt.Position=tip.Position
                gui.Size=UDim2.fromScale(3.4*size,3.4*size)
                gui.StudsOffset=Vector3.new(0,baseY+.3,0)
            end
            refreshGeometry=refresh
            cmaid:Give(function() if refreshGeometry==refresh then refreshGeometry=nil end end)
            refresh()

			local function applyColors()
				local A, B = Palette.GetColors()
				local seq = ColorSequence.new(A, B)
				for _, b in ipairs(beams) do
					b.Color = seq
				end
				sparks.Color = Palette.Sequence()
				for i, layer in ipairs(layers) do
					layer.BackgroundColor3 = A:Lerp(B, (i - 1) / (#layers - 1))
				end
			end
			applyColors()
			cmaid:Give(Palette.Changed.Event:Connect(applyColors))
			local renderName = "NLUI_GlowingHat"
            RunService:BindToRenderStep(renderName, Enum.RenderPriority.Last.Value, function()
                if head.Parent and Palette.IsRainbow() then applyColors() end
            end)
            cmaid:Give(function() RunService:UnbindFromRenderStep(renderName) end)
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

    function M.Refresh()
        if refreshGeometry then refreshGeometry() end
    end
    M.Rebuild=M.Refresh

	return M
end)()

-- ----------------------------------------------------------------------------
-- 7.9 WalkWaves: волны от шагов, прыжка и приземления (интервал и дальность настраиваются)
-- ----------------------------------------------------------------------------
Modules.WalkWaves = (function()
	local M = {}
	local maid
	local pool, all = {}, {}

	local function release(rec)
		if rec.Tweens then
			for _, tw in ipairs(rec.Tweens) do
				tw:Cancel()
			end
			rec.Tweens = nil
		end
		rec.Part.Parent = nil
		pool[#pool + 1] = rec
	end

	local function newRing()
		local part = Create("Part", {
			Name = "NLUIFX_Wave", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			CastShadow = false, Transparency = 1, Size = Vector3.new(0.5, 0.05, 0.5),
		})
		local surface = Create("SurfaceGui", {
			Face = Enum.NormalId.Top, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(256, 256), LightInfluence = 0, Parent = part,
		})
		pcall(function()
			surface.Brightness = 3 -- неоновая яркость
		end)
		-- два вложенных кольца: широкое мягкое свечение и тонкое яркое ядро
		local glow = Create("UIStroke", { Thickness = 30, Transparency = 0.75 })
		Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86),
			BackgroundTransparency = 1, Parent = surface,
		}, { Corner(UDim.new(1, 0)), glow })
		local stroke = Create("UIStroke", { Thickness = 8, Transparency = 0.05 })
		Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86),
			BackgroundTransparency = 1, Parent = surface,
		}, { Corner(UDim.new(1, 0)), stroke })
		local rec = { Part = part, Stroke = stroke, Glow = glow }
		all[#all + 1] = rec
		return rec
	end

	local function ripple(position, normal, diameter, duration, color, delay)
		local owner=maid
		local function spawn()
            if not owner or maid~=owner then return end
			local rec = table.remove(pool) or newRing()
			if rec.Tweens then
				for _, tw in ipairs(rec.Tweens) do
					tw:Cancel()
				end
			end
			rec.Part.Size = Vector3.new(0.6, 0.05, 0.6)
			rec.Part.CFrame = CFrame.lookAt(position + normal * 0.05, position + normal * 1.05) * CFrame.Angles(-math.pi / 2, 0, 0)
			rec.Stroke.Color = color:Lerp(Color3.new(1, 1, 1), 0.4) -- светлое ядро
			rec.Stroke.Transparency = 0.05
			rec.Glow.Color = color
			rec.Glow.Transparency = 0.7
			rec.Part.Parent = FxFolder
			local grow = TweenService:Create(rec.Part, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(diameter, 0.05, diameter) })
			local fade = TweenService:Create(rec.Stroke, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
			local fadeGlow = TweenService:Create(rec.Glow, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
			rec.Tweens = { grow, fade, fadeGlow }
			grow.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and rec.Tweens and rec.Tweens[1] == grow then
					release(rec)
				end
			end)
			grow:Play()
			fade:Play()
			fadeGlow:Play()
		end
		if delay and delay > 0 then
			task.delay(delay, spawn)
		else
			spawn()
		end
	end

	local function floorBelow(root, char)
		return Raycast(root.Position, Vector3.new(0, -7, 0), char, true)
	end

	--- Дальность волн (радиус, студы) -> диаметр кольца и длительность расхождения
	local function sizes(multiplier)
		local diameter = Settings.WaveRange * 2 * (multiplier or 1)
		return diameter, math.clamp(0.55 + Settings.WaveRange * 0.05, 0.6, 1.8)
	end

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not humanoid or not root or not isAlive() then
				return
			end

			local timer, flip = 0, false
			cmaid:Give(RunService.Heartbeat:Connect(function(dt)
				if humanoid.Health <= 0 then
					return
				end
				timer += dt
				if humanoid.FloorMaterial == Enum.Material.Air then
					return
				end
				local vel = root.AssemblyLinearVelocity
				local horizontal = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
				if horizontal < 2 then
					return
				end
				-- интервал между волнами задаётся в секундах (шаг слайдера 0.1 с)
				if timer < Settings.WaveInterval * 0.1 then
					return
				end
				timer = 0
				local hit = floorBelow(root, char)
				if hit then
					flip = not flip
					local A, B = Palette.GetColors()
					local c = flip and A or B
					local sprinting = horizontal > 20
					local d, dur = sizes(sprinting and 1.3 or 1)
					ripple(hit.Position, hit.Normal, d, dur, c, 0)
					ripple(hit.Position, hit.Normal, d * 0.55, dur * 0.8, c, 0.1)
				end
			end))

			cmaid:Give(humanoid.StateChanged:Connect(function(_, new)
				if new == Enum.HumanoidStateType.Jumping or new == Enum.HumanoidStateType.Landed then
					local hit = floorBelow(root, char)
					if hit then
						local A, B = Palette.GetColors()
						local big = new == Enum.HumanoidStateType.Landed
						local d, dur = sizes(big and 1.6 or 1.1)
						ripple(hit.Position, hit.Normal, d, dur, A, 0)
						ripple(hit.Position, hit.Normal, d * 0.6, dur * 0.8, B, 0.12)
					end
				end
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		for _, rec in ipairs(all) do
			if rec.Tweens then
				for _, tw in ipairs(rec.Tweens) do
					tw:Cancel()
				end
				rec.Tweens = nil
			end
			rec.Part:Destroy()
		end
		pool, all = {}, {}
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.1 HitFX: 3D-взрыв частиц и колец в точке клика / при анимации атаки
-- ----------------------------------------------------------------------------
Modules.HitFX = (function()
	local M = {}
	local maid
	local lastBurst = 0

	local ATTACK_KEYWORDS = { "attack", "slash", "swing", "punch", "hit", "strike", "kick", "stab", "swipe", "melee", "combo" }

	--- Публичная функция-хук: Modules.HitFX.Burst(позиция, нормаль, масштаб)
	--- Доступна всегда (в т.ч. через _G.NNProject.HitBurst), даже если модуль выключен.
	function M.Burst(position, normal, scale)
		normal = normal or Vector3.yAxis
		scale = scale or 1
		local A, B = Palette.GetColors()
		local sequence = Palette.Sequence()

		-- Ось Y якоря = нормаль поверхности (EmissionDirection.Top выстреливает вдоль неё)
		local orient = CFrame.lookAt(position, position + normal) * CFrame.Angles(-math.pi / 2, 0, 0)

		local anchor = Create("Part", {
			Name = "NLUIFX_HitFX",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Transparency = 1,
			Size = Vector3.new(0.2, 0.2, 0.2),
			CFrame = orient,
			Parent = FxFolder,
		})

		-- Искры: конус вокруг нормали, гравитация и сопротивление воздуха
		local sparks = Create("ParticleEmitter", {
			Rate = 0,
			Color = sequence,
			Lifetime = NumberRange.new(0.35, 0.8),
			Speed = NumberRange.new(18 * scale, 42 * scale),
			SpreadAngle = Vector2.new(55, 55),
			Drag = 2.5,
			Acceleration = Vector3.new(0, -35, 0),
			Size = NS({ NSK(0, 0.55), NSK(1, 0) }),
			Transparency = NS({ NSK(0, 0), NSK(0.7, 0.2), NSK(1, 1) }),
			LightEmission = 1,
			LightInfluence = 0,
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-200, 200),
			EmissionDirection = Enum.NormalId.Top,
			Parent = anchor,
		})
		sparks:Emit(math.floor(26 * scale))

		-- Вспышка: один большой быстрый спрайт
		local flash = Create("ParticleEmitter", {
			Rate = 0,
			Color = ColorSequence.new(B),
			Lifetime = NumberRange.new(0.18, 0.25),
			Speed = NumberRange.new(0, 0),
			Size = NS({ NSK(0, 3 * scale), NSK(1, 8 * scale) }),
			Transparency = NS({ NSK(0, 0.2), NSK(1, 1) }),
			LightEmission = 1,
			LightInfluence = 0,
			Parent = anchor,
		})
		flash:Emit(1)

		-- Медленные угольки
		local embers = Create("ParticleEmitter", {
			Rate = 0,
			Color = sequence,
			Lifetime = NumberRange.new(0.8, 1.3),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(80, 80),
			Acceleration = Vector3.new(0, 4, 0),
			Size = NS({ NSK(0, 0.35), NSK(1, 0) }),
			Transparency = NS({ NSK(0, 0), NSK(1, 1) }),
			LightEmission = 1,
			LightInfluence = 0,
			EmissionDirection = Enum.NormalId.Top,
			Parent = anchor,
		})
		embers:Emit(10)

		-- Кольцо-ударная волна, лежащее на поверхности (SurfaceGui на тонкой детали)
		local ringPart = Create("Part", {
			Name = "NLUIFX_Ring",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Transparency = 1,
			Size = Vector3.new(0.5, 0.05, 0.5),
			CFrame = CFrame.lookAt(position + normal * 0.06, position + normal * 1.06) * CFrame.Angles(-math.pi / 2, 0, 0),
			Parent = FxFolder,
		})
		local surface = Create("SurfaceGui", {
			Face = Enum.NormalId.Top,
			SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(256, 256), -- фиксированный холст: кольцо масштабируется вместе с деталью
			LightInfluence = 0,
			Parent = ringPart,
		})
		local ringStroke = Create("UIStroke", { Color = A, Thickness = 14, Transparency = 0 })
		Create("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = surface,
		}, { Corner(UDim.new(1, 0)), ringStroke })
		local d = 18 * scale
		Tween(ringPart, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d, 0.05, d) })
		Tween(ringStroke, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })

		-- Второе кольцо: всегда лицом к камере, чуть позже
		local billboard = Create("BillboardGui", {
			Adornee = anchor,
			Size = UDim2.fromScale(0.5, 0.5), -- масштаб BillboardGui = студы
			StudsOffsetWorldSpace = normal * 0.8,
			LightInfluence = 0,
			Parent = anchor,
		})
		local bbStroke = Create("UIStroke", { Color = B, Thickness = 4, Transparency = 0.1 })
		Create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = billboard }, { Corner(UDim.new(1, 0)), bbStroke })
		task.delay(0.06, function()
			if billboard.Parent then
				Tween(billboard, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.fromScale(10 * scale, 10 * scale) })
				Tween(bbStroke, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
			end
		end)

		Debris:AddItem(anchor, 1.8)
		Debris:AddItem(ringPart, 0.9)
	end

	function M.Enable() end
	function M.Disable() end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.3 ScreenShake: модульная тряска камеры (sin или Perlin-шум), несколько тряск складываются
-- ----------------------------------------------------------------------------
Modules.ScreenShake = (function()
	local M = {}
	local BIND = "NLUIVisual_ScreenShake"
	local active = {}
	local bound = false
	local lastOffset = nil
	local maid

	M.Presets = {
		Light = { 0.12, 0.20 },
		Medium = { 0.30, 0.35 },
		Heavy = { 0.70, 0.55 },
		Explosion = { 1.40, 0.90, { Frequency = 30, Rotation = 1.4 } },
	}

	local function unbind()
		if not bound then
			return
		end
		bound = false
		RunService:UnbindFromRenderStep(BIND)
	end

	-- Выполняется сразу ПОСЛЕ камерного скрипта Roblox (RenderPriority.Camera + 1):
	-- стандартная камера каждый кадр пересчитывает CFrame с нуля, поэтому смещение не накапливается.
	local function step()
		local cam = GetCamera()
		if not cam then
			return
		end
		-- Для Scriptable-камеры (её CFrame никто не сбрасывает) снимаем прошлое смещение вручную
		if lastOffset then
			if cam.CameraType == Enum.CameraType.Scriptable then
				cam.CFrame = cam.CFrame * lastOffset:Inverse()
			end
			lastOffset = nil
		end
		if #active == 0 then
			task.defer(unbind)
			return
		end

		local now = os.clock()
		local px, py, pz, rx, ry, rz = 0, 0, 0, 0, 0, 0
		for i = #active, 1, -1 do
			local s = active[i]
			local elapsed = now - s.Start
			if elapsed >= s.Duration then
				table.remove(active, i)
			else
				-- Амплитуда = интенсивность * (1 - прогресс)^Decay * плавный вход
				local alpha = elapsed / s.Duration
				local fadeIn = math.min(elapsed / s.FadeIn, 1)
				local amp = s.Intensity * ((1 - alpha) ^ s.Decay) * fadeIn
				local t = elapsed * s.Frequency
				local nx, ny, nz
				if s.Mode == "noise" then
					-- Perlin-шум: случайная, но плавная тряска
					nx = math.noise(t, s.Seed, 0.5) * 2
					ny = math.noise(s.Seed, t, 2.5) * 2
					nz = math.noise(t, 4.5, s.Seed) * 2
				else
					-- Синусы с несоизмеримыми частотами и случайными фазами
					nx = math.sin(t + s.Seed)
					ny = math.sin(t * 1.31 + s.Seed * 2.1)
					nz = math.sin(t * 0.77 + s.Seed * 3.7)
				end
				px += nx * amp
				py += ny * amp
				pz += nz * amp * 0.35
				local rot = amp * 1.2 * s.Rotation -- градусы
				rx += ny * rot
				ry += nx * rot
				rz += nz * rot * 1.5
			end
		end

		local offset = CFrame.new(px, py, pz) * CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))
		cam.CFrame = cam.CFrame * offset
		lastOffset = offset
	end

	local function bind()
		if bound then
			return
		end
		bound = true
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, step)
	end

	--- Shake(intensity, duration, options)
	---   intensity  - амплитуда в студах (0.1 слабо, 0.7 сильно, 1.4 взрыв)
	---   duration   - длительность в секундах
	---   options    - { Frequency=22, Rotation=1, Mode="sin"|"noise", Decay=2, FadeIn=0.04 }
	--- Работает всегда, независимо от переключателя модуля.
	function M.Shake(intensity, duration, options)
		options = options or {}
		active[#active + 1] = {
			Start = os.clock(),
			Intensity = intensity or 0.3,
			Duration = math.max(duration or 0.4, 0.05),
			Frequency = options.Frequency or 22,
			Rotation = options.Rotation or 1,
			Mode = options.Mode or "sin",
			Decay = options.Decay or 2,
			FadeIn = math.max(options.FadeIn or 0.04, 0.001),
			Seed = math.random() * 100,
		}
		bind()
	end

	function M.Stop()
		active = {}
        local cam=GetCamera()
        if cam and lastOffset and cam.CameraType==Enum.CameraType.Scriptable then cam.CFrame=cam.CFrame*lastOffset:Inverse() end
        lastOffset=nil;unbind()
	end

	-- Включение модуля = автоматическая тряска при получении урона (сила зависит от урона)
	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			if not humanoid or not isAlive() then
				return
			end
			local last = humanoid.Health
			cmaid:Give(humanoid.HealthChanged:Connect(function(health)
				local delta = last - health
				last = health
				if delta > 0.5 then
					local ratio = math.clamp(delta / math.max(humanoid.MaxHealth, 1), 0, 1)
					M.Shake(math.clamp(0.18 + ratio * 2.4, 0.18, 1.6), 0.3 + ratio * 0.9, { Mode = "noise", Frequency = 26, Rotation = 1.2 })
				end
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()


-- ----------------------------------------------------------------------------
-- 8.4 Atmosphere (теперь "Кино-свечение"): bloom + блюр на высокой скорости
-- ----------------------------------------------------------------------------
Modules.Atmosphere = (function()
	local M = {}
	local S = {}
	local maid
	local token = 0

	function M.Enable()
		token += 1
  if maid then maid:Clean() end
		maid = Maid.new()
		if not S.bloom or not S.bloom.Parent then
			S.bloom = Create("BloomEffect", { Name = "NLUIFX_Bloom", Intensity = 0, Size = 24, Threshold = 1.0, Parent = Lighting })
		end
		if not S.blur or not S.blur.Parent then
			S.blur = Create("BlurEffect", { Name = "NLUIFX_SpeedBlur", Size = 0, Parent = Lighting })
		end
  M.Refresh()
  Root.visualLock.set("CinematicBlur",S.blur,{Enabled=true},function() if IsEnabled("Atmosphere") then M.Enable() end end)
		maid:Give(RunService.Heartbeat:Connect(function(dt)
			local root = GetRoot()
			if not root or not S.blur or not S.blur.Parent then
				return
			end
			local target = math.clamp((root.AssemblyLinearVelocity.Magnitude - 26) / 50, 0, 1) * (Settings.BlurPower / 100 * 20)
			S.blur.Size += (target - S.blur.Size) * ExpAlpha(6, dt)
		end))
	end

	--- Мгновенно применяет силу свечения (вызывается слайдером)
	function M.Refresh()
		if S.bloom and S.bloom.Parent then
   local goal={Enabled=true,Intensity=Settings.GlowPower/100*1.2,Size=30,Threshold=1}
   for k,v in pairs(goal) do S.bloom[k]=v end
   Root.visualLock.set("CinematicBloom",S.bloom,goal,function() if IsEnabled("Atmosphere") then M.Enable() end end)
		end
	end

	local function destroyAll()
  Root.visualLock.clear("CinematicBloom");Root.visualLock.clear("CinematicBlur")
		for _, key in ipairs({ "bloom", "blur" }) do
			if S[key] then
				S[key]:Destroy()
				S[key] = nil
			end
		end
	end

	function M.Disable()
  Root.visualLock.clear("CinematicBloom");Root.visualLock.clear("CinematicBlur")
		token += 1
		local mine = token
		if maid then
			maid:Clean()
			maid = nil
		end
		if S.bloom then
			local info = TweenInfo.new(1.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			Tween(S.bloom, info, { Intensity = 0 })
			if S.blur then
				Tween(S.blur, info, { Size = 0 })
			end
			task.delay(1.4, function()
				if token == mine then
					destroyAll()
				end
			end)
		end
	end

	function M.Destroy()
		token += 1
		if maid then
			maid:Clean()
			maid = nil
		end
		destroyAll()
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.5 Env: туман и цветокоррекция (есть пресеты и "Кастом." с выбором цвета)
-- ----------------------------------------------------------------------------
local Env = {}
local envState = {}
local envTweens={}
local function envTween(object,info,goal)
 local previous=envTweens[object];if previous then previous:Cancel() end
 local tw=Tween(object,info,goal);envTweens[object]=tw
 tw.Completed:Once(function() if envTweens[object]==tw then envTweens[object]=nil end end)
 return tw
end

local function envLightingOrig()
	if not envState.lighting then
		envState.lighting = { FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd, FogColor = Lighting.FogColor }
	end
	return envState.lighting
end

local function envAtmosphere()
	if envState.atmo and not envState.atmo.Parent then
		envState.atmo,envState.atmoOrig,envState.owned = nil,nil,nil
	end
	if not envState.atmo then
		local existing = Lighting:FindFirstChildOfClass("Atmosphere")
		if existing then
			envState.atmo = existing
			envState.owned = false
			envState.atmoOrig = {
				Density = existing.Density, Haze = existing.Haze, Offset = existing.Offset,
				Glare = existing.Glare, Color = existing.Color, Decay = existing.Decay,
			}
		else
			envState.atmo = Create("Atmosphere", {
				Name = "NLUIFX_Atmosphere", Density = 0, Haze = 0, Offset = 0.25, Glare = 0,
				Color = Color3.fromRGB(190, 186, 210), Decay = Color3.fromRGB(100, 95, 125), Parent = Lighting,
			})
			envState.owned = true
			envState.atmoOrig = { Density = 0, Haze = 0 }
		end
	end
	return envState.atmo
end

--- Параметры кастомного тумана по силе (1-100): ближе и плотнее при большем значении
local function customFog()
	local k = Settings.FogStrength / 100
	return { Start = Lerp(120, 0, k), End = Lerp(1600, 140, k), Density = 0.05 + k * 0.6, Haze = k * 4 }
end

function Env.SetFog(index)
 local mode=FOG_MODES[index];assert(mode,"Invalid fog mode")
 Settings.Fog=index
 Root.visualLock.clear("FogLighting");Root.visualLock.clear("FogAtmosphere")
 if envTweens[Lighting] then envTweens[Lighting]:Cancel() end
 if envState.atmo and envTweens[envState.atmo] then envTweens[envState.atmo]:Cancel() end
 if index==1 then
  if envState.lighting then for k,x in pairs(envState.lighting) do Lighting[k]=x end end
  if envState.atmo then
   if envState.owned then envState.atmo:Destroy()
   elseif envState.atmo.Parent and envState.atmoOrig then for k,x in pairs(envState.atmoOrig) do envState.atmo[k]=x end end
  end
  envState.lighting,envState.atmo,envState.atmoOrig,envState.owned=nil,nil,nil,nil
  return
 end
 envLightingOrig()
 local start,finish,density,haze,color=mode.Start,mode.End,mode.Density,mode.Haze,mode.Color
 if mode.Custom then
  local c=customFog();start,finish,density,haze=c.Start,c.End,c.Density,c.Haze;color=Settings.FogColor
 elseif index~=2 then
  -- Shared strength, relative to the original Light/Thick preset at 45%.
  local power=math.clamp(Settings.FogStrength,1,100)/45
  start=start/power;finish=finish/power;density=math.clamp(density*power,0,1);haze=math.clamp(haze*power,0,10);color=Settings.FogColor
 end
 Lighting.FogStart=start;Lighting.FogEnd=finish;Lighting.FogColor=color
 local atmo=envAtmosphere();atmo.Density=density;atmo.Haze=haze;atmo.Color=color
 if index==2 then atmo.Glare=0;atmo.Offset=0
 else local orig=envState.atmoOrig or {};atmo.Glare=orig.Glare or 0;atmo.Offset=orig.Offset or .25 end
 Root.visualLock.set("FogLighting",Lighting,{FogStart=start,FogEnd=finish,FogColor=color},nil,function(key,value)
  if envState.lighting then envState.lighting[key]=value end
 end)
 Root.visualLock.set("FogAtmosphere",atmo,{Density=density,Haze=haze,Color=color,Glare=atmo.Glare,Offset=atmo.Offset},function()
  if Settings.Fog~=1 then Env.SetFog(Settings.Fog) end
 end,function(key,value)
  if not envState.owned and envState.atmoOrig then envState.atmoOrig[key]=value end
 end)
end

-- Edits never change the selected fog mode. Inactive modes only remember settings.
function Env.LiveFog(_userEdit)
 if Settings.Fog==3 or Settings.Fog==4 or Settings.Fog==5 then Env.SetFog(Settings.Fog) end
end

function Env.SetGrade(index)
    envState.gradeGeneration=(envState.gradeGeneration or 0)+1
	Settings.Grade = index
 Root.visualLock.clear("Grade")
	local info = TweenInfo.new(1.0, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	if index==1 and (not envState.cc or not envState.cc.Parent) then return end
	if not envState.cc or not envState.cc.Parent then
		envState.cc = Create("ColorCorrectionEffect", { Name = "NLUIFX_Grade", Parent = Lighting })
	end
	local cc = envState.cc
	local preset = GRADES[index]
	if index == 1 then
		envTween(cc, info, { Contrast = 0, Saturation = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) })
        local generation,owner=envState.gradeGeneration,envState
		task.delay(1.2, function()
			if envState==owner and envState.gradeGeneration==generation and Settings.Grade == 1 and cc.Parent then
				cc:Destroy()
				if envState.cc == cc then
					envState.cc = nil
				end
			end
		end)
	else
		local tint = (preset.Custom or Settings.GradeTintMode==2) and Settings.GradeTint or preset.Tint
  if envTweens[cc] then envTweens[cc]:Cancel() end
  local goal={Enabled=true,Contrast=preset.Contrast,Saturation=preset.Saturation,Brightness=preset.Brightness,TintColor=tint}
  for key,value in pairs(goal) do cc[key]=value end
  Root.visualLock.set("Grade",cc,goal,function() if Settings.Grade~=1 then Env.SetGrade(Settings.Grade) end end)
	end
end

function Env.LiveGrade()
	if Settings.Grade~=1 and envState.cc then
		Env.SetGrade(Settings.Grade)
	end
end

function Env.Destroy()
 Root.visualLock.clear("FogLighting");Root.visualLock.clear("FogAtmosphere");Root.visualLock.clear("Grade")
	for _,tw in pairs(envTweens) do pcall(function() tw:Cancel() end) end
	table.clear(envTweens)
	if envState.lighting then
		pcall(function()
			Lighting.FogStart = envState.lighting.FogStart
			Lighting.FogEnd = envState.lighting.FogEnd
			Lighting.FogColor = envState.lighting.FogColor
		end)
	end
	if envState.cc then
		envState.cc:Destroy()
	end
	if envState.atmo then
		if envState.owned then
			envState.atmo:Destroy()
		elseif envState.atmoOrig then
			for key, value in pairs(envState.atmoOrig) do
				pcall(function()
					envState.atmo[key] = value
				end)
			end
		end
	end
	envState = {}
end

-- ----------------------------------------------------------------------------
-- 8.6 TimeCtl: фиксированное время суток (плавный переход, "Игровое" = не трогаем)
-- ----------------------------------------------------------------------------
local TimeCtl = {}

function TimeCtl.Set(index)
 local preset=assert(TIME_PRESETS[index],"Invalid time preset")
 Settings.Time=index
 Root.visualLock.clear("Time")
 local current=Lighting.ClockTime
 if TimeCtl.original==nil or (TimeCtl.last~=nil and math.abs((current-TimeCtl.last+12)%24-12)>.002) then
  TimeCtl.original=current
 end
 if preset.Clock==nil then
  if TimeCtl.last~=nil and math.abs((current-TimeCtl.last+12)%24-12)<=.002 and TimeCtl.original~=nil then
   Lighting.ClockTime=TimeCtl.original
  end
  TimeCtl.original,TimeCtl.last=nil,nil
  return
 end
 TimeCtl.last=preset.Clock
 Lighting.ClockTime=preset.Clock
 Root.visualLock.set("Time",Lighting,{ClockTime=preset.Clock},nil,function(_,value) TimeCtl.original=value end)
end

function TimeCtl.Destroy() TimeCtl.Set(1) end
Root:Give(function() TimeCtl.Destroy() end)

-- ----------------------------------------------------------------------------
-- 8.7 Snow: крупный непрозрачный снег вокруг камеры (в помещении отключается)
-- ----------------------------------------------------------------------------
Modules.Snow = (function()
	local M = {}
	local maid, emitter

	function M.Refresh()
		if emitter and emitter.Parent then emitter.Rate = SNOW_LEVELS[Settings.SnowLevel].Rate end
	end

	function M.Enable()
		maid = Maid.new()
		local anchor = Create("Part", {
			Name = "NLUIFX_Snow", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(140, 1, 140), Parent = FxFolder,
		})
		maid:Give(anchor)
		local origin = Root.weatherOrigin()
		if origin then anchor.CFrame = CFrame.new(origin + Vector3.new(0, 40, 0)) end
		emitter = Create("ParticleEmitter", {
			Name = "Snow", Enabled = origin ~= nil,
			Texture = CONFIG.SnowTexture,
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
			LightEmission = 0.35,
			LightInfluence = 0.2,
			Size = NS({ NSK(0, 0.8, 0.3), NSK(1, 0.9, 0.3) }), -- крупные хлопья с разбросом размера
			Transparency = NS({ NSK(0, 1), NSK(0.05, 0.05), NSK(0.9, 0.05), NSK(1, 1) }), -- почти непрозрачные
			Lifetime = NumberRange.new(6, 8),
			Rate = SNOW_LEVELS[Settings.SnowLevel].Rate,
			Speed = NumberRange.new(9, 14),
			SpreadAngle = Vector2.new(12, 12),
			EmissionDirection = Enum.NormalId.Bottom,
			Acceleration = Vector3.new(3, 0, 1.5),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-40, 40),
			LockedToPart = false,
			Parent = anchor,
		})

		local indoorTimer = 0.3
		maid:Give(RunService.RenderStepped:Connect(function(dt)
			local pos = Root.weatherOrigin()
            if not pos then emitter.Enabled = false; indoorTimer = 0.3; return end
            anchor.CFrame = CFrame.new(pos + Vector3.new(0, 40, 0))
			indoorTimer += dt
			if indoorTimer > 0.3 then
				indoorTimer = 0
				-- Над камерой есть крыша: снег не идёт
				local roof = Settings.WeatherMode == 1 and Raycast(pos, Vector3.new(0, 70, 0), LocalPlayer.Character, true)
				emitter.Enabled = not roof
				local t = os.clock() * 0.1
				emitter.Acceleration = Vector3.new(math.noise(t, 0.5) * 8, 0, math.noise(0.5, t) * 6)
			end
		end))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		emitter = nil
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.8 Fireflies: светлячки вокруг игрока (цвет и размер настраиваются)
-- ----------------------------------------------------------------------------
Modules.Fireflies = (function()
	local M = {}
	local maid, emitter

	--- Применяет цвет и размер из настроек (вызывается и слайдером, и пикером цвета)
	function M.Refresh()
		if not emitter or not emitter.Parent then
			return
		end
		local c = Settings.FireflyColor
		emitter.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.25), c)
		local s = Settings.FireflySize / 100 * 1.1
		emitter.Size = NS({ NSK(0, 0), NSK(0.2, s), NSK(0.8, s), NSK(1, 0) })
	end

	function M.Enable()
		maid = Maid.new()
		local anchor = Create("Part", {
			Name = "NLUIFX_Fireflies", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(48, options.cameraProfile=="Overhead" and 3 or 8, 48), Parent = FxFolder,
		})
		maid:Give(anchor)
		local origin = Root.weatherOrigin()
		if origin then anchor.CFrame = CFrame.new(origin + Vector3.new(0, Settings.FireflyHeight, 0)) end
		emitter = Create("ParticleEmitter", {
			Name = "Fireflies", Enabled = origin ~= nil,
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			LightEmission = 1, LightInfluence = 0,
			Transparency = NS({ NSK(0, 1), NSK(0.2, 0.1), NSK(0.8, 0.1), NSK(1, 1) }),
			Lifetime = NumberRange.new(6, 9), Rate = 14, Speed = NumberRange.new(0.3, 1.1),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.2, 0), Drag = 0.5,
			LockedToPart = false, Parent = anchor,
		})
		M.Refresh()
        if origin then emitter:Emit(12) end
        maid:Give(RunService.RenderStepped:Connect(function()
            local pos = Root.weatherOrigin()
            if not pos then emitter.Enabled = false; return end
            anchor.CFrame = CFrame.new(pos + Vector3.new(0, Settings.FireflyHeight, 0))
            if not emitter.Enabled then emitter.Enabled = true; emitter:Emit(12) end
        end))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		emitter = nil
	end

	return M
end)()

Modules.Fov = (function()
	local M = {}
	local BIND = "NLUIVisual_Fov"
	local bound = false
	local original, ownerCam, lastFov

	function M.Enable()
		if bound then return end
		ownerCam=GetCamera()
		original=ownerCam and ownerCam.FieldOfView or 70
		lastFov=nil
		bound = true
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 2, function(dt)
			if IsEnabled("ForceThird") then
				return
			end
			local c = GetCamera()
			if c then
				if c~=ownerCam then ownerCam,original,lastFov=c,c.FieldOfView,nil end
    if lastFov and math.abs(c.FieldOfView-lastFov)>.01 then original=c.FieldOfView end
    local want=math.clamp(Settings.Fov,40,120)
    if math.abs(c.FieldOfView-want)>.01 then c.FieldOfView=want end
    lastFov=c.FieldOfView
			end
		end)
	end

	function M.Disable()
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(BIND)
		end
		if ownerCam and ownerCam==GetCamera() and lastFov and math.abs(ownerCam.FieldOfView-lastFov)<.01 then ownerCam.FieldOfView=original end
		ownerCam,lastFov=nil,nil
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.10 Target: таргет-эффект на игроке (и на ботах/Rig) в прицеле курсора или центра экрана.
-- Выбор цели "с допуском": берётся ближайшая к указателю фигура в радиусе, затем проверяется
-- прямая видимость лучом - сквозь стены цель не определяется.
-- ----------------------------------------------------------------------------
Root.observedMobs=setmetatable({}, {__mode="k"})
local Target = { AuraEnabled = false, InfoEnabled = false, RigsEnabled = false, Running = false, Current = nil, Char = nil, Auras = {} }

do
	local maid, ui
	local loseTimer, step = 0, 0
	local hpSmooth = 1
	local ownerChar, ownerHum
	local rigs = {} -- [Humanoid] = true: все гуманоиды карты (боты и обычные Rig)
	local infoShown = false

	--- Положение карточки цели: X и Y из настроек (в половинках процента экрана); hidden - позиция "уехавшей" карточки
	local function infoPos(hidden)
		return UDim2.new(Settings.TargetInfoX / 200, 0, Settings.TargetInfoY / 200, hidden and -110 or 0)
	end

	-- ---- панель информации (сверху по центру, под ватермаркой)
	local function ensureUi()
		if ui then
			return ui
		end
		local panel = Make("CanvasGroup", {
			Name = "TargetInfo", AnchorPoint = Vector2.new(0.5, 0), Position = infoPos(true),
			Size = UDim2.fromOffset(250, 76), GroupTransparency = 1, BorderSizePixel = 0,
			BackgroundTransparency = 0.38, Skin = { BackgroundColor3 = "Background" }, Parent = ScreenGui,
		}, {
			Corner(UDim.new(0, 14)), Make("UIStroke", { Thickness = 1, Transparency = 0.3, Skin = { Color = "Stroke" } }),
			Create("UIScale", { Name = "Scale", Scale = Settings.TargetInfoScale / 100 }),
		})
		local avatar = Make("ImageLabel", {
			Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(56, 56), BorderSizePixel = 0,
			BackgroundTransparency = 0.52, Skin = { BackgroundColor3 = "Panel" }, Parent = panel,
		}, { Corner(UDim.new(0, 10)) })
		local letter = Make("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 26,
			Text = "?", Skin = { TextColor3 = "AccentSoft" }, Parent = avatar,
		})
		local nameLabel = Create("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(76, 8), Size = UDim2.new(1, -86, 0, 20),
			Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = THEME.Text, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Text = "", Parent = panel,
		})
		local userLabel = Make("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(76, 28), Size = UDim2.new(1, -86, 0, 16),
			Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Text = "", Skin = { TextColor3 = "Muted" }, Parent = panel,
		})
		local hpLabel = Make("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(76, 44), Size = UDim2.new(1, -86, 0, 14),
			Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
			Text = "", Skin = { TextColor3 = "AccentSoft" }, Parent = panel,
		})
		local track = Make("Frame", {
			Position = UDim2.fromOffset(76, 62), Size = UDim2.new(1, -86, 0, 6), BorderSizePixel = 0,
			Skin = { BackgroundColor3 = "Panel" }, Parent = panel,
		}, { Corner(UDim.new(1, 0)) })
		local fill = Make("Frame", {
			Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Skin = { BackgroundColor3 = "SwitchOn" }, Parent = track,
		}, { Corner(UDim.new(1, 0)) })
		panel:SetAttribute("LegacyFixedColor",true)
		ui = { Panel = panel, Scale = panel.Scale, Avatar = avatar, Letter = letter, Name = nameLabel, User = userLabel, Hp = hpLabel, Fill = fill, Track = track }
        avatar:GetPropertyChangedSignal("IsLoaded"):Connect(function()
            letter.Visible = Root.streamer.active or avatar.Image == "" or not avatar.IsLoaded
        end)
		Target.ApplyInfoTheme()
		return ui
	end

	function Target.ApplyInfoTheme()
		if not ui then return end
		local c=Root.hudColors
		ui.Panel.BackgroundColor3=c.bg
		ui.Avatar.BackgroundColor3=palette.card
		ui.Track.BackgroundColor3=palette.field
		ui.Fill.BackgroundColor3=palette.blue
		local stroke=ui.Panel:FindFirstChildOfClass("UIStroke")
		if stroke then stroke.Color=palette.line;stroke.Transparency=c.infoStrokeTransparency end
		ui.Name.TextColor3=c.ink;ui.User.TextColor3=c.muted
		ui.Hp.TextColor3=c.accent;ui.Letter.TextColor3=c.accent
		for _,label in ipairs({ui.Name,ui.User,ui.Hp,ui.Letter}) do Root.hudTextStyle(label) end
	end

	local function showPanel(cand)
		local u = ensureUi()
		if cand.Player then
			u.Name.Text = Root.streamerName(cand.Player,false)
			u.User.Text = Root.streamer.active and "Hidden identity" or ("@" .. cand.Player.Name)
			u.Avatar.Image = Root.streamer.active and "" or string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=100&h=100",cand.Player.UserId)
			u.Letter.Text = string.sub(u.Name.Text,1,1)
			u.Letter.Visible = Root.streamer.active or not u.Avatar.IsLoaded
		else
			local shown = cand.Humanoid and cand.Humanoid.DisplayName~="" and cand.Humanoid.DisplayName or cand.Model.Name
			u.Name.Text = shown
			u.User.Text = T("Бот / Rig: ") .. cand.Model.Name
			u.Avatar.Image = ""
			u.Letter.Text = string.upper(string.sub(shown, 1, 1))
			u.Letter.Visible = true
		end
		infoShown = true
		u.Scale.Scale = Settings.TargetInfoScale / 100
		Tween(u.Panel, TI.Medium, { Position = infoPos(false), GroupTransparency = 0 })
	end

	local function hidePanel()
		if ui then
			infoShown = false
			Tween(ui.Panel, TI.In, { Position = infoPos(true), GroupTransparency = 1 })
		end
	end

	--- Применить X / Y / размер сразу (двигаем слайдеры - карточка двигается)
	function Target.LayoutInfo()
		if not ui then
			return
		end
		ui.Scale.Scale = Settings.TargetInfoScale / 100
		if infoShown then
			Tween(ui.Panel, TI.Fast, { Position = infoPos(false) })
		else
			ui.Panel.Position = infoPos(true)
		end
	end

	--- Показать тестовую карточку на 4 секунды, чтобы настроить положение без реальной цели
	local previewToken = 0
	function Target.PreviewInfo()
		if Target.Current and Target.InfoEnabled then
			Target.LayoutInfo()
			return
		end
		local u = ensureUi()
		u.Name.Text = "Preview"
		u.User.Text = "@preview"
		u.Avatar.Image = ""
		u.Letter.Text = "P"
		u.Letter.Visible = true
		u.Hp.Text = "HP: 100 / 100"
		u.Fill.Size = UDim2.fromScale(1, 1)
		u.Scale.Scale = Settings.TargetInfoScale / 100
		if infoShown then
			Tween(u.Panel, TI.Fast, { Position = infoPos(false) })
		else
			infoShown = true
			Tween(u.Panel, TI.Medium, { Position = infoPos(false), GroupTransparency = 0 })
		end
		previewToken += 1
		local mine = previewToken
		task.delay(4, function()
			if mine == previewToken and not (Target.Current and Target.InfoEnabled) then
				hidePanel()
			end
		end)
	end

	-- ---- аура на цели. Стили: Constellation, Helix, Ghost Trail, Ring, Orbital Cube, Orbital, Swarm
	-- Каждый стиль добавляет свои обновлялки (updaters) и покраску (colorers); общий каркас - появление/исчезновение (Appear/Goal).
	local function buildAura(root)
		local aura = { Maid = Maid.new(), Appear = 0, Goal = 1, Root = root }
		local folder = Create("Folder", { Name = "NLUIFX_TargetAura", Parent = FxFolder })
		aura.Maid:Give(folder)
		local styles = { Settings.TargetStyle }
		if Target.MergeEnabled and Settings.TargetStyle2 ~= Settings.TargetStyle then
			styles[2] = Settings.TargetStyle2
		end
		local updaters, colorers = {}, {}

		local function newPart(props)
			local base = {
				Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = folder,
			}
			for k, v in pairs(props) do
				base[k] = v
			end
			return Create("Part", base)
		end

		local function addTrail(part, life, half, startFade)
			local a0 = Create("Attachment", { Position = Vector3.new(0, half, 0), Parent = part })
			local a1 = Create("Attachment", { Position = Vector3.new(0, -half, 0), Parent = part })
			return Create("Trail", {
				Attachment0 = a0, Attachment1 = a1, Lifetime = life, MinLength = 0.02, FaceCamera = true,
				LightEmission = 1, LightInfluence = 0,
				Transparency = NS({ NSK(0, startFade or 0.1), NSK(1, 1) }),
				WidthScale = NS({ NSK(0, 1), NSK(0.6, 0.6), NSK(1, 0) }), Parent = part,
			})
		end

		local function setBall(part, size)
			size = math.max(size, 0.02)
			part.Size = Vector3.new(size, size, size)
		end

		for _, style in ipairs(styles) do
			-- ---- 1. Constellation: звёзды-точки вокруг цели, соединённые тонкими линиями (созвездие)
			if style == 1 then
				local N = 10
				local stars, beams = {}, {}
				for i = 1, N do
					local part = newPart({ Name = "Star" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(0.22, 0.22, 0.22), Material = Enum.Material.Neon })
					stars[i] = {
						Part = part, Att = Create("Attachment", { Parent = part }), Seed = i * 1.7,
						Radius = 1.9 + (i % 3) * 0.45, Height = -2.4 + (i - 1) / (N - 1) * 4.8,
						Speed = (i % 2 == 0 and 1 or -1) * (0.26 + (i % 4) * 0.05),
					}
				end
				for i = 1, N do
					local links = { { i, i % N + 1 } }
					if i % 3 == 1 then
						links[2] = { i, (i + 2) % N + 1 }
					end
					for _, link in ipairs(links) do
						beams[#beams + 1] = Create("Beam", {
							Attachment0 = stars[link[1]].Att, Attachment1 = stars[link[2]].Att, FaceCamera = true, LightEmission = 1,
							LightInfluence = 0, Width0 = 0.05, Width1 = 0.05, Segments = 1,
							Transparency = NS({ NSK(0, 0.3), NSK(1, 0.3) }), Parent = stars[link[1]].Part,
						})
					end
				end
				updaters[#updaters + 1] = function(ap, t, center)
					for _, s in ipairs(stars) do
						local th = t * s.Speed + s.Seed
						local r = s.Radius * ap
						local y = s.Height * ap + math.sin(t * 0.9 + s.Seed) * 0.35
						s.Part.CFrame = CFrame.new(center + Vector3.new(math.cos(th) * r, y, math.sin(th) * r))
						setBall(s.Part, (0.2 + 0.1 * (0.5 + 0.5 * math.sin(t * 3 + s.Seed * 2))) * ap)
					end
					for _, beam in ipairs(beams) do
						beam.Enabled = ap > 0.05
						beam.Width0 = 0.06 * ap
						beam.Width1 = 0.06 * ap
					end
				end
				colorers[#colorers + 1] = function(A, B)
					for i, s in ipairs(stars) do
						s.Part.Color = (i % 2 == 0) and A or B
					end
					for _, beam in ipairs(beams) do
						beam.Color = ColorSequence.new(A, B)
					end
				end

			-- ---- 2. Helix: двойная спираль из светящихся шаров, плавно поднимающаяся вдоль тела
			elseif style == 2 then
				local N = 10
				local orbs = {}
				for strand = 0, 1 do
					for i = 1, N do
						local part = newPart({ Name = "Helix" .. strand .. "_" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(0.2, 0.2, 0.2), Material = Enum.Material.Neon })
						orbs[#orbs + 1] = { Part = part, Trail = addTrail(part, 0.28, 0.08, 0.15), Strand = strand, Index = i }
					end
				end
				updaters[#updaters + 1] = function(ap, t, center)
					for _, o in ipairs(orbs) do
						local frac = ((o.Index - 1) / N + t * 0.16) % 1
						local th = t * 1.4 + frac * math.pi * 3 + o.Strand * math.pi
						local r = 1.7 * ap
						o.Part.CFrame = CFrame.new(center + Vector3.new(math.cos(th) * r, -3 + frac * 6.2, math.sin(th) * r))
						-- у краёв спирали шары гаснут, а на скачке с верха вниз след обрывается
						setBall(o.Part, (0.12 + 0.16 * math.sin(frac * math.pi)) * ap)
						o.Trail.Enabled = ap > 0.05 and frac > 0.04 and frac < 0.96
					end
				end
				colorers[#colorers + 1] = function(A, B)
					for _, o in ipairs(orbs) do
						local c = o.Strand == 0 and A or B
						o.Part.Color = c
						o.Trail.Color = ColorSequence.new(c, o.Strand == 0 and B or A)
					end
				end

			-- ---- 3. Ghost Trail: призрачные огни с длинными мягкими шлейфами
			elseif style == 3 then
				local ghosts = {}
				for i = 1, 5 do
					local part = newPart({
						Name = "Ghost" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), Material = Enum.Material.Neon, Transparency = 0.3,
					})
					ghosts[i] = {
						Part = part, Trail = addTrail(part, 0.95, 0.17, 0.25), Seed = i * 2.1,
						Speed = 0.55 + i * 0.08, Radius = 1.6 + (i % 3) * 0.5,
					}
				end
				updaters[#updaters + 1] = function(ap, t, center)
					for _, g in ipairs(ghosts) do
						local th = t * g.Speed + g.Seed
						local r = g.Radius * ap
						g.Part.CFrame = CFrame.new(center + Vector3.new(
							math.cos(th) * r,
							math.sin(t * 0.7 + g.Seed) * 1.9 * ap + 0.2,
							math.sin(th + 0.6 * math.sin(t * 0.4 + g.Seed)) * r
						))
						g.Part.Transparency = math.clamp(0.25 + 0.2 * math.sin(t * 2 + g.Seed) + (1 - ap), 0, 1)
						setBall(g.Part, 0.4 * ap)
						g.Trail.Enabled = ap > 0.05
					end
				end
				colorers[#colorers + 1] = function(A, B)
					for i, g in ipairs(ghosts) do
						local c = (i % 2 == 0) and A or B
						g.Part.Color = c
						g.Trail.Color = ColorSequence.new(c, (i % 2 == 0) and B or A)
					end
				end

			-- ---- 4. Ring: одно кольцо медленно и плавно скользит от ног к голове и обратно (+ два бледных следа)
			elseif style == 4 then
				local rings = {}
				for i = 1, 3 do
					local part = newPart({ Name = "Ring" .. i, Transparency = 1, Size = Vector3.new(4, 0.05, 4) })
					local strokes = {}
					for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
						local sg = Create("SurfaceGui", {
							Face = face, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(256, 256),
							LightInfluence = 0, Parent = part,
						})
						local stroke = Create("UIStroke", { Thickness = i == 1 and 9 or 6, Transparency = 1 })
						Create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = sg }, { Corner(UDim.new(1, 0)), stroke })
						strokes[#strokes + 1] = stroke
					end
					-- Lag: отставание следа по времени; Mul: насколько он прозрачнее главного кольца
					rings[i] = { Part = part, Strokes = strokes, Lag = (i - 1) * 0.35, Mul = ({ 0.9, 0.35, 0.16 })[i] }
				end
				updaters[#updaters + 1] = function(ap, t, center)
					for _, ring in ipairs(rings) do
						local s = 0.5 + 0.5 * math.sin((t - ring.Lag) * 0.75) -- медленное движение
						s = s * s * (3 - 2 * s)
						local size = math.max(3.6 * ap * (0.94 + 0.06 * math.sin(t * 1.6 - ring.Lag)), 0.1)
						ring.Part.Size = Vector3.new(size, 0.05, size)
						ring.Part.CFrame = CFrame.new(center.X, center.Y - 3 + s * 5.4, center.Z)
						for _, stroke in ipairs(ring.Strokes) do
							stroke.Transparency = 1 - ap * ring.Mul
						end
					end
				end
				colorers[#colorers + 1] = function(A, B)
					for i, ring in ipairs(rings) do
						for _, stroke in ipairs(ring.Strokes) do
							stroke.Color = (i == 1) and A or B
						end
					end
				end

			-- ---- 5. Orbital Cube: неоновые кубики вращаются вокруг игрока
			elseif style == 5 then
				local cubes = {}
				for i = 1, 6 do
					local part = newPart({ Name = "Cube" .. i, Size = Vector3.new(0.5, 0.5, 0.5), Material = Enum.Material.Neon, Transparency = 0.12 })
					-- шлейф живёт на отдельной невращающейся детали, чтобы лента не "мигала"
					local tail = newPart({ Name = "CubeTail" .. i, Transparency = 1, Size = Vector3.new(0.1, 0.1, 0.1) })
					cubes[i] = {
						Part = part, Tail = tail, Trail = addTrail(tail, 0.35, 0.16, 0.2), Phase = (i - 1) * math.pi / 3,
						Height = ({ 1.4, -0.6, 0.7, -1.5, 0.1, -0.2 })[i],
					}
				end
				updaters[#updaters + 1] = function(ap, t, center)
					for _, c in ipairs(cubes) do
						local th = t * 1.35 + c.Phase
						local r = 2.6 * ap
						local pos = center + Vector3.new(math.cos(th) * r, c.Height + math.sin(t * 1.5 + c.Phase) * 0.3, math.sin(th) * r)
						local size = 0.5 * ap
						c.Part.Size = Vector3.new(math.max(size, 0.02), math.max(size, 0.02), math.max(size, 0.02))
						c.Part.CFrame = CFrame.new(pos) * CFrame.Angles(t * 1.8 + c.Phase, t * 1.2, t * 0.9)
						c.Tail.CFrame = CFrame.new(pos)
						c.Trail.Enabled = ap > 0.05
					end
				end
				colorers[#colorers + 1] = function(A, B)
					for i, c in ipairs(cubes) do
						local col = (i % 2 == 0) and A or B
						c.Part.Color = col
						c.Trail.Color = ColorSequence.new(col, (i % 2 == 0) and B or A)
					end
				end

			-- ---- 6. Orbital: обычная орбитальная аура - четыре ленты-дуги по кругу
			elseif style == 6 then
				local arcs = {}
				for i = 1, 4 do
					local part = newPart({ Name = "Arc" .. i, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) })
					local trail = addTrail(part, 0.55, 0.45, 0.1)
					arcs[i] = { Part = part, Trail = trail, Phase = (i - 1) * math.pi / 2, Height = ({ 1.2, -0.2, 0.6, -0.9 })[i] }
				end
				updaters[#updaters + 1] = function(ap, t, center)
					for _, arc in ipairs(arcs) do
						local theta = t * 2.4 + arc.Phase
						local r = 2.5 * ap
						arc.Part.CFrame = CFrame.new(center + Vector3.new(math.cos(theta) * r, arc.Height + math.sin(t * 1.7 + arc.Phase) * 0.25, math.sin(theta) * r))
						arc.Trail.Enabled = ap > 0.05
					end
				end
				colorers[#colorers + 1] = function()
					for _, arc in ipairs(arcs) do
						arc.Trail.Color = Palette.Sequence()
					end
				end

			-- ---- 7. Swarm: яркие искры с короткими полосами по плавным хаотичным траекториям
			else
				local swarm = {}
				for i = 1, 18 do
					local part = newPart({ Name = "Spark" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(0.16, 0.16, 0.16), Material = Enum.Material.Neon })
					swarm[i] = {
						Part = part, Trail = addTrail(part, 0.35, 0.06, 0), Seed = math.random() * 100,
						Speed = 1.2 + math.random() * 1.8, Radius = 1.4 + math.random() * 1.8,
					}
				end
				updaters[#updaters + 1] = function(ap, t, center)
					for _, spark in ipairs(swarm) do
						local tt = t * spark.Speed + spark.Seed
						local r = spark.Radius * ap
						spark.Part.CFrame = CFrame.new(center + Vector3.new(
							math.cos(tt) * r + math.sin(tt * 1.7) * 0.6 * ap,
							math.sin(tt * 1.3) * 2.0 * ap + 0.2,
							math.sin(tt * 0.9 + 1) * r
						))
						spark.Trail.Enabled = ap > 0.05
					end
				end
				colorers[#colorers + 1] = function(A, B)
					for i, spark in ipairs(swarm) do
						local c = (i % 2 == 0) and A or B
						spark.Part.Color = c
						spark.Trail.Color = ColorSequence.new(c, (i % 2 == 0) and B or A)
					end
				end
			end
		end

		function aura.Colors()
			local A, B = Palette.GetColors()
			for _, fn in ipairs(colorers) do
				fn(A, B)
			end
		end
		aura.Colors()

		function aura.Update(dt, t)
			aura.Appear += (aura.Goal - aura.Appear) * ExpAlpha(14, dt)
			local ap = aura.Appear
			local center = root.Position
			for _, fn in ipairs(updaters) do
				fn(ap, t, center)
			end
		end

		aura.Maid:Give(Palette.Changed.Event:Connect(aura.Colors))
		return aura
	end

	local function releaseTarget(immediate)
		local hadTarget = Target.Current ~= nil or Target.Char ~= nil
		Target.Current, Target.Char = nil, nil
		if immediate then
			previewToken += 1
			for _, aura in ipairs(Target.Auras) do aura.Maid:Clean() end
			table.clear(Target.Auras)
			loseTimer, step, hpSmooth = 0, 0, 1
			if ui then
				infoShown = false
				-- A zero-duration tween also replaces any in-flight show/hide tween.
				Tween(ui.Panel, TweenInfo.new(0), {Position=infoPos(true), GroupTransparency=1})
				ui.Name.Text, ui.User.Text, ui.Hp.Text, ui.Letter.Text = "", "", "", ""
				ui.Avatar.Image = ""
				ui.Fill.Size = UDim2.fromScale(0,1)
			end
		elseif hadTarget then
			for _, aura in ipairs(Target.Auras) do aura.Goal = 0 end
			hidePanel()
		end
	end

	local function ownerAlive()
		return ownerChar ~= nil and ownerChar == LocalPlayer.Character and ownerHum ~= nil
			and ownerHum.Parent == ownerChar and ownerHum.Health > 0
	end

	local function targetAlive(cand)
		if not cand or not cand.Model.Parent or not cand.Root.Parent then return false end
		if cand.Humanoid then return cand.Humanoid.Parent == cand.Model and cand.Humanoid.Health > 0 end
		local obs = Root.observedMobs[cand.Model]
		return obs ~= nil and not obs.dead and os.clock()-obs.at < 2
	end

	function Target.ClearObserved(model)
		if Target.Current and Target.Current.Model == model then releaseTarget(true) end
	end

	local function watchOwner()
		local characterMaid = Maid.new()
		maid:Give(characterMaid)
		local function resetOwner()
			ownerHum = nil
			releaseTarget(true)
			table.clear(Root.observedMobs)
		end
		local function attach(char)
			characterMaid:Clean()
			ownerChar = char
			resetOwner()
			local function bindHum(hum)
				if ownerChar ~= char or ownerHum or not hum:IsA("Humanoid") then return end
				ownerHum = hum
				characterMaid:Give(hum.Died:Connect(function()
					if ownerChar == char and ownerHum == hum then resetOwner() end
				end))
				if hum.Health <= 0 then resetOwner() end
			end
			characterMaid:Give(char.ChildAdded:Connect(bindHum))
			characterMaid:Give(char.ChildRemoved:Connect(function(child)
				if ownerChar == char and ownerHum == child then resetOwner() end
			end))
			local hum = GetHumanoid(char)
			if hum then bindHum(hum) end
		end
		maid:Give(LocalPlayer.CharacterAdded:Connect(attach))
		maid:Give(LocalPlayer.CharacterRemoving:Connect(function(char)
			if ownerChar == char then
				characterMaid:Clean(); ownerChar = nil; resetOwner()
			end
		end))
		maid:Give(function() ownerChar, ownerHum = nil, nil end)
		if LocalPlayer.Character then attach(LocalPlayer.Character) end
	end

	local function applyTarget(cand)
		releaseTarget()
		Target.Current = cand
		Target.Char = cand.Model
		hpSmooth = 1
		if Target.AuraEnabled then
			Target.Auras[#Target.Auras + 1] = buildAura(cand.Root)
		end
		if Target.InfoEnabled then
			showPanel(cand)
		end
	end

	-- ---- поиск цели
	local function watchRigs()
  -- No full world traversal. Explicitly registered rigs arrive through observe().
 end

	local function gather()
		local list = {}
		local own = LocalPlayer.Character
		for _, p in ipairs(Players:GetPlayers()) do
			local c = p.Character
			if p ~= LocalPlayer and c then
				local hum, root = c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
				if hum and root and hum.Health > 0 then
					list[#list + 1] = { Model = c, Player = p, Humanoid = hum, Root = root }
				end
			end
		end
		if Target.RigsEnabled then
            local included={}
			for hum in pairs(rigs) do
				local model = hum.Parent
				if model and model:IsA("Model") and model ~= own and hum.Health > 0 and not Players:GetPlayerFromCharacter(model) then
					local root = hum.RootPart or model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
					if root and root:IsA("BasePart") then
						list[#list + 1] = { Model = model, Humanoid = hum, Root = root };included[model]=true
					end
				end
			end
            for model,observed in pairs(Root.observedMobs) do
                if not included[model] and model.Parent and model~=own and os.clock()-observed.at<2 and not observed.dead and not Players:GetPlayerFromCharacter(model) then
                    local root=observed.root
                    if root and root.Parent then list[#list+1]={Model=model,Root=root,Observed=observed} end
                end
            end
		end
		return list
	end

	local function visible(cam, cand, point)
		local origin = cam.CFrame.Position
		local ignore = { FxFolder }
		if LocalPlayer.Character then
			ignore[2] = LocalPlayer.Character
		end
		for _ = 1, 4 do
			rayParams.FilterDescendantsInstances = ignore
			rayParams.RespectCanCollide = false
			local result = Workspace:Raycast(origin, point - origin, rayParams)
			if not result then
				return true
			end
			if result.Instance:IsDescendantOf(cand.Model) then
				return true
			end
			if result.Instance.Transparency >= 0.95 then
				ignore[#ignore + 1] = result.Instance -- невидимая деталь: смотрим сквозь неё
			else
				return false
			end
		end
		return false
	end

	local function detect()
		local cam = GetCamera()
		if not cam then
			return nil
		end
		local vp = cam.ViewportSize
		local pointer = vp / 2 -- прицел таргета всегда в центре экрана (на ПК и на телефоне)
		-- радиус зоны = доля от половины высоты экрана (настраивается кружком в калибровке)
		local radius = vp.Y / 2 * Settings.TargetFov / 100

        local localRoot=GetRoot()
		local camPos = localRoot and localRoot.Position or cam.CFrame.Position
		local scored = {}
		for _, cand in ipairs(gather()) do
			local rp = cand.Root.Position
			if (rp - camPos).Magnitude <= Settings.TargetRange then
				local bestDist, bestPoint = math.huge, rp
				for _, offset in ipairs({ 0, 2.4, -2.4 }) do
					local p = rp + Vector3.new(0, offset, 0)
					local sp = cam:WorldToViewportPoint(p)
					if sp.Z > 0 then
						local d = (Vector2.new(sp.X, sp.Y) - pointer).Magnitude
						if d < bestDist then
							bestDist, bestPoint = d, p
						end
					end
				end
				-- текущая цель "липкая": ей проще удержаться в прицеле
				if Target.Current and Target.Current.Model == cand.Model then
					bestDist *= 0.65
				end
				if bestDist <= radius then
					cand.Point = bestPoint
					cand.Score = bestDist
					scored[#scored + 1] = cand
				end
			end
		end
		table.sort(scored, function(a, b)
			return a.Score < b.Score
		end)
		for i = 1, math.min(#scored, 3) do
			if visible(cam, scored[i], scored[i].Point) then
				return scored[i]
			end
		end
		return nil
	end

	function Target.Start()
		if Target.Running then
			return
		end
		Target.Running = true
		maid = Maid.new()
		watchRigs()
		watchOwner()
		maid:Give(RunService.Heartbeat:Connect(function(dt)
			if not ownerAlive() then
				if Target.Current or Target.Char then releaseTarget(true) end
				return
			end
			if Target.Current and not targetAlive(Target.Current) then releaseTarget(true) end
			step += dt
			if step < 0.033 then
				return
			end
			local elapsed = step
			step = 0
			local cand = detect()
			if cand and targetAlive(cand) then
				loseTimer = 0
				if not Target.Current or cand.Model ~= Target.Current.Model then
					applyTarget(cand)
				end
			else
				loseTimer += elapsed
				if loseTimer > 0.12 then
					releaseTarget()
				end
			end
		end))
		maid:Give(RunService.RenderStepped:Connect(function(dt)
			local t = os.clock()
			for i = #Target.Auras, 1, -1 do
				local aura = Target.Auras[i]
				if aura.Root.Parent then
					aura.Update(dt, t)
				else
					aura.Goal = 0
				end
				if aura.Goal == 0 and aura.Appear < 0.03 then
					aura.Maid:Clean()
					table.remove(Target.Auras, i)
				end
			end
			local cur = Target.Current
            if cur and ui and Target.InfoEnabled then
                local hum=cur.Humanoid
                local obs=Root.observedMobs[cur.Model]
                local hp,maxHp
                if hum and hum.Parent then hp,maxHp=hum.Health,hum.MaxHealth
                elseif obs and os.clock()-obs.at<2 then hp,maxHp=obs.hp,obs.max end
                local known=type(hp)=="number" and type(maxHp)=="number" and maxHp>0
                local ratio=known and math.clamp(hp/maxHp,0,1) or 0
                hpSmooth += (ratio-hpSmooth)*ExpAlpha(12,dt)
                ui.Fill.Size=UDim2.fromScale(hpSmooth,1)
                ui.Fill.BackgroundColor3=ratio<CONFIG.LowHpThreshold and THEME.Error or THEME.SwitchOn
                ui.Hp.Text=known and string.format("HP: %.0f / %.0f",hp,maxHp) or type(hp)=="number" and string.format("HP: %.0f",hp) or "HP: —"
            end
		end))
	end

	--- Перестроить эффекты для текущей цели (после смены флагов или стиля)
	function Target.RefreshPrivacy()
		local cand=Target.Current
		if cand and cand.Player and ui and Target.InfoEnabled then
			ui.Name.Text=Root.streamerName(cand.Player,false)
			ui.User.Text=Root.streamer.active and "Hidden identity" or ("@"..cand.Player.Name)
			ui.Avatar.Image=Root.streamer.active and "" or string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=100&h=100",cand.Player.UserId)
			ui.Letter.Text=string.sub(ui.Name.Text,1,1);ui.Letter.Visible=Root.streamer.active or not ui.Avatar.IsLoaded
		end
	end
	function Target.Refresh()
		local cand = Target.Current
		if not ownerAlive() or not targetAlive(cand) then
			if cand then releaseTarget(true) end
			return
		end
		applyTarget(cand)
	end

	function Target.StopIfIdle()
		if Target.AuraEnabled or Target.InfoEnabled or not Target.Running then
			return
		end
		Target.Running = false
		releaseTarget(true)
		for _, aura in ipairs(Target.Auras) do
			aura.Maid:Clean()
		end
		Target.Auras = {}
		rigs = {}
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	function Target.Destroy()
		Target.AuraEnabled, Target.InfoEnabled = false, false
		Target.StopIfIdle()
		if ui then
			ui.Panel:Destroy()
			ui = nil
		end
	end
end

Modules.TargetAura = {
	Enable = function()
		Target.AuraEnabled = true
		Target.Start()
		Target.Refresh()
	end,
	Disable = function()
		Target.AuraEnabled = false
		Target.Refresh()
		Target.StopIfIdle()
	end,
}

--- Объединение двух стилей: аура рисует сразу два выбранных стиля
Modules.TargetMerge = {
	Enable = function()
		Target.MergeEnabled = true
		Target.Refresh()
	end,
	Disable = function()
		Target.MergeEnabled = false
		Target.Refresh()
	end,
}

Modules.TargetInfo = {
	Enable = function()
		Target.InfoEnabled = true
		Target.Start()
		Target.Refresh()
	end,
	Disable = function()
		Target.InfoEnabled = false
		Target.Refresh()
		Target.StopIfIdle()
	end,
}

--- Включает поддержку ботов и обычных Rig (нужен гуманоид и HumanoidRootPart)
Modules.TargetRigs = {
	Enable = function()
		Target.RigsEnabled = true
	end,
	Disable = function()
		Target.RigsEnabled = false
	end,
}
local DeathFx = {}

do
	local LIGHTNING_TIME = 1.5

	local function bodyParts(char)
		local parts, decals = {}, {}
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				parts[#parts + 1] = d
			elseif d:IsA("Decal") then
				decals[#decals + 1] = d
			end
		end
		return parts, decals
	end

	--- Локальное растворение тела. delays[part] - задержка старта (для "распада" по частям)
    local activeFades={}
    function DeathFx.CancelFades()
        for cancel in pairs(activeFades) do cancel() end
    end
	local function dissolve(parts, decals, duration, delays, restoreAfter)
		local start = os.clock()
		local conn
        local saved={}
        for _,p in ipairs(parts) do saved[p]=p.LocalTransparencyModifier end
        for _,decal in ipairs(decals) do pcall(function() saved[decal]=decal.LocalTransparencyModifier end) end
        local cancelled=false
        local function cancel()
            if cancelled then return end
            cancelled=true;activeFades[cancel]=nil
            if conn then conn:Disconnect() end
            for p,value in pairs(saved) do if p.Parent then pcall(function() p.LocalTransparencyModifier=value end) end end
        end
        activeFades[cancel]=true
		conn = RunService.Heartbeat:Connect(function()
			local elapsed = os.clock() - start
			local done = true
			for _, p in ipairs(parts) do
				if p.Parent then
					local d = delays and delays[p] or 0
					local a = math.clamp((elapsed - d) / duration, 0, 1)
					p.LocalTransparencyModifier = a
					if a < 1 then
						done = false
					end
				end
			end
			for _, d in ipairs(decals) do
				if d.Parent then
					pcall(function()
						d.LocalTransparencyModifier = math.clamp(elapsed / duration, 0, 1)
					end)
				end
			end
			if done and elapsed > duration then
				conn:Disconnect()
			end
		end)
		if restoreAfter then
			task.delay(restoreAfter, function()
                if cancelled then return end
                activeFades[cancel]=nil
				conn:Disconnect()
				for _, p in ipairs(parts) do
					if p.Parent then
						p.LocalTransparencyModifier = 0
					end
				end
				for _, d in ipairs(decals) do
					if d.Parent then
						pcall(function()
							d.LocalTransparencyModifier = 0
						end)
					end
				end
			end)
		end
	end

	-- ---- молния (белая сердцевина + цветное свечение, ветвление, мерцание)
	function DeathFx.Strike(position)
		local A = Palette.GetColors()
		local top = position + Vector3.new(math.random(-6, 6), 70, math.random(-6, 6))
		local holder = Create("Part", {
			Name = "NLUIFX_Lightning", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(position), Parent = FxFolder,
		})
		local beams = {}
		local function bolt(from, to, segments, width, roughness)
			local points = { from }
			for i = 1, segments - 1 do
				local a = i / segments
				local jitter = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * roughness * (1 - a * 0.6)
				points[#points + 1] = from + (to - from) * a + jitter
			end
			points[#points + 1] = to
			local atts = {}
			for i, p in ipairs(points) do
				atts[i] = Create("Attachment", { Parent = holder })
				atts[i].WorldPosition = p
			end
			for i = 1, #atts - 1 do
				beams[#beams + 1] = { Base = 0, Beam = Create("Beam", {
					Attachment0 = atts[i], Attachment1 = atts[i + 1], Width0 = width, Width1 = width, Segments = 1,
					LightEmission = 1, LightInfluence = 0, FaceCamera = true, Color = ColorSequence.new(Color3.new(1, 1, 1)), Parent = holder,
				}) }
				beams[#beams + 1] = { Base = 0.55, Beam = Create("Beam", {
					Attachment0 = atts[i], Attachment1 = atts[i + 1], Width0 = width * 4, Width1 = width * 4, Segments = 1,
					LightEmission = 1, LightInfluence = 0, FaceCamera = true, Color = ColorSequence.new(A), Parent = holder,
				}) }
			end
			return points
		end
		local main = bolt(top, position, 14, 0.45, 9)
		for _ = 1, 3 do
			local origin = main[math.random(3, #main - 3)]
			local dir = Vector3.new(math.random(-10, 10), -math.random(8, 16), math.random(-10, 10))
			bolt(origin, origin + dir, 5, 0.25, 4)
		end
		local light = Create("PointLight", { Range = 45, Brightness = 10, Color = A:Lerp(Color3.new(1, 1, 1), 0.5), Parent = holder })
		Modules.HitFX.Burst(position, Vector3.yAxis, 1.6)

		local cam = GetCamera()
		local dist = cam and (cam.CFrame.Position - position).Magnitude or 999
		if dist < 80 then
			Modules.ScreenShake.Shake(math.clamp(1.2 - dist / 80, 0.2, 1), 0.6, { Mode = "noise", Frequency = 30 })
		end

		local start = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local t = (os.clock() - start) / LIGHTNING_TIME
			if t >= 1 or not holder.Parent then
				conn:Disconnect()
				holder:Destroy()
				return
			end
			local flicker = (math.random() < 0.35) and 0.65 or 0
			local fade = t ^ 2.2
			for _, item in ipairs(beams) do
				item.Beam.Transparency = NS(math.clamp(item.Base + fade + flicker, 0, 1))
			end
			light.Brightness = 10 * (1 - t) * (flicker > 0 and 0.4 or 1)
		end)
	end

	-- ---- разрыв на частицы (текстура из CONFIG.DeathParticleTexture)
	function DeathFx.Shatter(char, rootCF)
		local parts, decals = bodyParts(char)
		for _, part in ipairs(parts) do
			local s = part.Size
			local volume = s.X * s.Y * s.Z
			local e = Create("ParticleEmitter", {
				Rate = 0, Texture = CONFIG.DeathParticleTexture, Color = ColorSequence.new(Color3.new(1, 1, 1)),
				Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(6, 22), SpreadAngle = Vector2.new(180, 180),
				Drag = 1.2, Acceleration = Vector3.new(0, -18, 0), LightEmission = 0.6, LightInfluence = 0,
				Size = NS({ NSK(0, 1.1), NSK(1, 0) }), Transparency = NS({ NSK(0, 0), NSK(0.7, 0.3), NSK(1, 1) }),
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Parent = part,
			})
			e:Emit(math.clamp(math.floor(volume * 4), 4, 28))
			local sparkle = Create("ParticleEmitter", {
				Rate = 0, Color = Palette.Sequence(), Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(8, 26),
				SpreadAngle = Vector2.new(180, 180), Drag = 1.5, Acceleration = Vector3.new(0, -12, 0),
				LightEmission = 1, LightInfluence = 0, Size = NS({ NSK(0, 0.5), NSK(1, 0) }),
				Transparency = NS({ NSK(0, 0), NSK(1, 1) }), Parent = part,
			})
			sparkle:Emit(math.clamp(math.floor(volume * 2), 2, 14))
			Debris:AddItem(e, 2.5)
			Debris:AddItem(sparkle, 2.5)
		end
		local cloud = Create("Part", {
			Name = "NLUIFX_DeathCloud", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(3, 5.5, 1.6), CFrame = rootCF, Parent = FxFolder,
		})
		local ce = Create("ParticleEmitter", {
			Rate = 0, Texture = CONFIG.DeathParticleTexture, Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(5, 20),
			SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(0, -16, 0),
			Size = NS({ NSK(0, 1.2), NSK(1, 0) }), Transparency = NS({ NSK(0, 0), NSK(0.7, 0.3), NSK(1, 1) }),
			LightEmission = 0.6, LightInfluence = 0, Parent = cloud,
		})
		ce:Emit(50)
		Debris:AddItem(cloud, 3)
		dissolve(parts, decals, 0.35, nil, nil)
	end

	-- ---- распад на частицы без молнии: основа - 3D-взрыв удара, тело рассыпается по частям
	function DeathFx.Decay(char, rootCF, restoreAfter)
		local position = rootCF.Position
		Modules.HitFX.Burst(position, Vector3.yAxis, 1.3)

		local parts, decals = bodyParts(char)
		local delays = {}
		for _, part in ipairs(parts) do
			delays[part] = math.random() * 0.5
			local s = part.Size
			local volume = s.X * s.Y * s.Z
			local dust = Create("ParticleEmitter", {
				Rate = 0, Color = Palette.Sequence(), Lifetime = NumberRange.new(0.9, 1.6), Speed = NumberRange.new(2, 9),
				SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.new(0, 6, 0), -- частицы уплывают вверх
				LightEmission = 1, LightInfluence = 0, Size = NS({ NSK(0, 0.45), NSK(1, 0) }),
				Transparency = NS({ NSK(0, 0), NSK(0.6, 0.2), NSK(1, 1) }),
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Parent = part,
			})
			-- эмиссия растянута во времени вместе с растворением части
			task.delay(delays[part], function()
				if dust.Parent then
					dust:Emit(math.clamp(math.floor(volume * 6), 5, 36))
				end
			end)
			Debris:AddItem(dust, 3)
		end
		dissolve(parts, decals, 0.5, delays, restoreAfter)
	end
end

local function makeDeathModule(handler)
	local M = {}
	local maid
    local playerMaids={}

	local function shouldPlay(player)
		local mode = Settings.DeathTargets
		if mode == 2 then
			return player == LocalPlayer
		elseif mode == 3 then
			return player ~= LocalPlayer
		end
		return true
	end

	local function hookCharacter(player, char, cmaid, owner)
		local humanoid = char:WaitForChild("Humanoid", 10)
		if not humanoid or maid~=owner or player.Character~=char then
			return
		end
		local fired = false
		local function onDeath()
			if fired or maid~=owner or player.Character~=char or not shouldPlay(player) then
				return
			end
			fired = true
			-- позиция берётся по корню рига (HumanoidRootPart / Humanoid.RootPart)
			local root = humanoid.RootPart or char:FindFirstChild("HumanoidRootPart")
			local cf = root and root.CFrame or CFrame.new(char:GetPivot().Position)
			handler(char, cf)
		end
		cmaid:Give(humanoid.Died:Connect(onDeath))
		cmaid:Give(humanoid.HealthChanged:Connect(function(health)
			if health <= 0 then
				onDeath()
			end
		end))
	end

	local function hookPlayer(player)
        if playerMaids[player] then return end
		local pmaid = Maid.new()
        playerMaids[player]=pmaid
		local cmaid = Maid.new()
		pmaid:Give(cmaid)
		local function attach(char)
			cmaid:Clean()
			cmaid:Give(task.defer(hookCharacter, player, char, cmaid, maid))
		end
		if player.Character then
			attach(player.Character)
		end
		pmaid:Give(player.CharacterAdded:Connect(attach))
        pmaid:Give(player.CharacterRemoving:Connect(function() cmaid:Clean() end))
	end

	function M.Enable()
		maid = Maid.new()
		for _, player in ipairs(Players:GetPlayers()) do
			hookPlayer(player)
		end
		maid:Give(Players.PlayerAdded:Connect(hookPlayer))
        maid:Give(Players.PlayerRemoving:Connect(function(player)
            local pmaid=playerMaids[player];playerMaids[player]=nil
            if pmaid then pmaid:Clean() end
        end))
        maid:Give(function()
            for _,pmaid in pairs(playerMaids) do pmaid:Clean() end
            table.clear(playerMaids)
        end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end

Modules.DeathFX = makeDeathModule(function(char, cf)
	DeathFx.Strike(cf.Position)
	DeathFx.Shatter(char, cf)
end)

Modules.DeathDecay = makeDeathModule(function(char, cf)
	DeathFx.Decay(char, cf, nil)
end)

-- ---- DeathSound: звук смерти игрока (заменяет стоковые звуки молнии и распада)
do
	local function playDeathSound(position, mine)
		local entry = DEATH_SOUNDS[Settings.DeathSound] or DEATH_SOUNDS[1]
		local volume = Settings.DeathVolume / 100
		if not mine then
			-- чужая смерть: чем дальше, тем тише
			local cam = GetCamera()
			local dist = cam and (cam.CFrame.Position - position).Magnitude or 0
			volume = volume * math.clamp(1 - dist / 260, 0.15, 1)
		end
		PlayAsset(entry.Id, volume, 8)
	end
    Root.observedMobDeathSound=function(cf) playDeathSound(cf.Position,false) end
	Modules.DeathSound = makeDeathModule(function(char, cf)
		playDeathSound(cf.Position, char == LocalPlayer.Character)
	end)
end

-- ---- HitSound: звук попадания. Срабатывает, когда:
--   * у другого игрока или бота отнялось HP (режимы "HP + логи" и "Цель в прицеле"),
--   * в логах (LogService) найден урон от вас (режимы "HP + логи" и "Только логи"),
--   * у получившего урон Humanoid стоит тег "creator" с вашим игроком (любой режим).
do
	local lastPlay = { hp = -10, log = -10 }
 local marker,markerGeneration,lastMarker=nil,0,-math.huge
 local function flashMarker()
  if not marker or not IsEnabled("HitMarker") or os.clock()-lastMarker<.06 then return end
  lastMarker=os.clock();markerGeneration+=1;local generation=markerGeneration
  marker.Visible=true
  task.delay(.16,function() if marker and generation==markerGeneration then marker.Visible=false end end)
 end

	local function playHit(source)
  if not IsEnabled("HitSound") then return end
		local now = os.clock()
		local other = source == "hp" and "log" or "hp"
		if now - lastPlay[source] < 0.06 then
			return
		end
		-- один и тот же удар не должен играть дважды: HP и лог приходят почти одновременно
		if now - lastPlay[other] < 0.35 then
			return
		end
		lastPlay[source] = now
		local entry = HIT_SOUNDS[Settings.HitSound] or HIT_SOUNDS[1]
		PlayAsset(entry.Id, Settings.HitVolume / 100, 4)
	end

 Modules.HitSound={Enable=function() end,Disable=function() end}
 Root.confirmedHit=function()
  flashMarker();playHit("hp")
 end
 Modules.HitMarker={Enable=function()
  marker=Create("TextLabel",{Name="NLUIFX_HitMarker",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(36,36),BackgroundTransparency=1,Text="×",TextColor3=Color3.new(1,1,1),TextStrokeTransparency=.3,Font=Enum.Font.GothamBold,TextSize=28,Visible=false,Parent=ScreenGui})
  marker:SetAttribute("LegacyFixedColor",true)
  Modules.HitSound.Enable()
 end,Disable=function()
  markerGeneration+=1;if marker then marker:Destroy();marker=nil end;Modules.HitSound.Disable()
 end,Preview=flashMarker}
end

-- Cosmetic bridge from existing mob telemetry. No additional world scan, no guessed deaths.
do
 local seen=setmetatable({}, {__mode="k"})
 local lastDeath=-math.huge
 local function observe(mob,model,deadFlag,hp)
  local wantDeath=IsEnabled("DeathFX") or IsEnabled("DeathDecay") or IsEnabled("DeathSound")
  local wantHit=IsEnabled("HitMarker") or IsEnabled("HitSound")
  local wantTarget=IsEnabled("TargetRigs") and (IsEnabled("TargetAura") or IsEnabled("TargetInfo"))
  if not wantDeath and not wantHit and not wantTarget then return end
  if not model:IsA("Model") or Players:GetPlayerFromCharacter(model) then return end
  if type(mob)~="table" then return end
  local state=seen[model]
  if not state then state={};seen[model]=state end
  local before=state.hp
  if type(hp)=="number" then state.hp=hp end
  local dead=deadFlag==true or type(hp)=="number" and hp<=0
  if wantTarget then
   local o=Root.observedMobs[model]
   if not o then o={};Root.observedMobs[model]=o end
   if not o.root or not o.root.Parent then o.root=model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart",true) end
   o.at=os.clock();o.dead=dead
   if dead then Target.ClearObserved(model) end
   if type(hp)=="number" then o.hp=hp end
   local maxHp=mob.max
   if type(maxHp)=="number" and maxHp>0 then o.max=maxHp end
  end
  if not dead and (type(hp)=="number" and hp>0 or deadFlag==false) then state.live=true;state.dead=false end
  if not dead or not state.live or state.dead then return end
  state.dead=true
  if not wantDeath or Settings.DeathTargets==2 or os.clock()-lastDeath<.12 then return end
  local ok,cf=pcall(model.GetPivot,model);if not ok then return end
  lastDeath=os.clock()
  task.defer(function()
   if r.visualMobObservation~=observe then return end
   if IsEnabled("DeathFX") then pcall(DeathFx.Strike,cf.Position) end
   if IsEnabled("DeathFX") or IsEnabled("DeathDecay") then
    -- Emit from a temporary local anchor, never dissolve a game mob model.
    local anchor=Create("Part",{Name="NLUIFX_MobDeath",Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,Transparency=1,Size=Vector3.new(1,1,1),CFrame=cf,Parent=FxFolder})
    local e=Create("ParticleEmitter",{Rate=0,Texture=CONFIG.DeathParticleTexture,Color=Palette.Sequence(),Lifetime=NumberRange.new(.5,1.2),Speed=NumberRange.new(4,12),SpreadAngle=Vector2.new(180,180),LightEmission=.7,Size=NS({NSK(0,.7),NSK(1,0)}),Parent=anchor})
    e:Emit(24);Debris:AddItem(anchor,2)
   end
   if IsEnabled("DeathSound") and Root.observedMobDeathSound then pcall(Root.observedMobDeathSound,cf) end
  end)
 end
 r.visualMobObservation=observe
 Root:Give(function() if r.visualMobObservation==observe then r.visualMobObservation=nil end end)
end
function DeathFx.TestLightning()
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		DeathFx.Strike(root.Position + root.CFrame.LookVector * 12)
	end
end

function DeathFx.TestDecay()
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		DeathFx.Decay(char, root.CFrame, 2.6) -- на тесте тело возвращается через 2.6 с
	end
end

-- ----------------------------------------------------------------------------
Modules.Rain = (function()
	local M = {}
	local maid, sound, emitter

	function M.Refresh()
		if emitter and emitter.Parent then emitter.Rate = CONFIG.RainLevels[Settings.RainLevel].Rate * 2 end
	end

	function M.Enable()
		maid = Maid.new()
		local anchor = Create("Part", {
			Name = "NLUIFX_Rain", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(112, 1, 112), Parent = FxFolder,
		})
		maid:Give(anchor)
		local origin = Root.weatherOrigin()
		if origin then anchor.CFrame = CFrame.new(origin + Vector3.new(0, 23, 0)) end
		emitter = Create("ParticleEmitter", {
			Name = "Rain", Enabled = origin ~= nil,
			Texture = CONFIG.RainTexture,
			Color = ColorSequence.new(Color3.fromRGB(190, 210, 240)),
			LightEmission = 0.55,
			LightInfluence = 0.1,
			Orientation = Enum.ParticleOrientation.VelocityParallel, -- align streaks with fall velocity
			Size = NS({ NSK(0, 0.72, 0.10), NSK(1, 0.60, 0.10) }),
			Squash = NS(-0.65),
			Transparency = NS({ NSK(0, 1), NSK(0.08, 0.15), NSK(0.9, 0.23), NSK(1, 1) }), -- тонкий, спокойный дождь
			Lifetime = NumberRange.new(0.9, 1.1),
			Rate = CONFIG.RainLevels[Settings.RainLevel].Rate * 2,
			Speed = NumberRange.new(42, 55), -- быстрые капли
			SpreadAngle = Vector2.new(1, 1),
			EmissionDirection = Enum.NormalId.Bottom,
			Acceleration = Vector3.new(-18, -8, 8),
			LockedToPart = false,
			Parent = anchor,
		})

		-- зацикленный тихий звук с плавным появлением
        local path=robloxSoundPath(options.localSounds and options.localSounds.Rain,SOUND_IDS.Rain)
        if path then
          sound=Create("Sound",{Name="NLUIFX_RainLoop",SoundId=path,Looped=true,Volume=0,Parent=AudioFolder});sound:Play()
        end
        local mine=sound
        if mine then Tween(mine,TI.Slow,{Volume=.22}) end

		if origin and Settings.WeatherMode~=1 then emitter:Emit(45) end
        local timer, lastRoof = 0.3, nil
		maid:Give(RunService.RenderStepped:Connect(function(dt)
			local pos = Root.weatherOrigin()
            if not pos then emitter.Enabled = false; timer = 0.3; return end
            anchor.CFrame = CFrame.new(pos + Vector3.new(0, 23, 0))
			timer += dt
			if timer > 0.3 then
				timer = 0
				local roof = Settings.WeatherMode == 1 and Raycast(pos, Vector3.new(0, 70, 0), LocalPlayer.Character, true) ~= nil
                emitter.Enabled = not roof
                if mine and mine.Parent and roof ~= lastRoof then
                    lastRoof = roof
                    Tween(mine, TI.Medium, { Volume = roof and 0.08 or 0.22 })
                end
			end
		end))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		emitter = nil
		if sound then
			local s = sound
			sound = nil
			Tween(s, TI.Medium, { Volume = 0 })
			Debris:AddItem(s, 0.8)
		end
	end

	return M
end)()

Modules.Stretch = (function()
	local M = {}
	local BIND = "NLUIVisual_Stretch"
	local bound = false
	local lastY, ownerCam, finalCF

	function M.Enable()
		if bound then
			return
		end
		bound = true
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 3, function()
			local cam = GetCamera()
			if not cam then
				return
			end
			-- у Scriptable-камеры CFrame никто не сбрасывает: сначала снимаем прошлое растяжение
			if lastY and cam==ownerCam and cam.CFrame==finalCF and cam.CameraType == Enum.CameraType.Scriptable then
				cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, 1 / lastY, 0, 0, 0, 1)
			end
			local y = math.clamp(Settings.StretchRes, 0.5, 1)
			cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, y, 0, 0, 0, 1)
			lastY = y
			ownerCam,finalCF=cam,cam.CFrame
		end)
	end

	function M.Disable()
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(BIND)
		end
		if lastY and ownerCam and ownerCam==GetCamera() and ownerCam.CFrame==finalCF then
			ownerCam.CFrame=ownerCam.CFrame*CFrame.new(0,0,0,1,0,0,0,1/lastY,0,0,0,1)
		end
		lastY,ownerCam,finalCF=nil,nil,nil
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11g CameraBounce: камера плавно отстаёт от игрока и пружинит (от первого лица не работает)
-- ----------------------------------------------------------------------------
Modules.CameraBounce = (function()
	local M = {}
	local BIND = "NLUIVisual_CamBounce"
	local bound = false
	local off, vel, applied = Vector3.zero, Vector3.zero, Vector3.zero
	local ownerCam, finalCF

	function M.Enable()
		if bound then
			return
		end
		bound = true
		off, vel, applied = Vector3.zero, Vector3.zero, Vector3.zero
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 4, function(dt)
			local cam, root = GetCamera(), GetRoot()
			if not cam or not root then
				return
			end
			-- у Scriptable-камеры CFrame не сбрасывается: снимаем прошлое смещение
			if cam==ownerCam and cam.CFrame==finalCF and cam.CameraType == Enum.CameraType.Scriptable and applied ~= Vector3.zero then
				cam.CFrame = cam.CFrame - applied
			end
			if IsFirstPerson() then
				off, vel, applied = Vector3.zero, Vector3.zero, Vector3.zero
				return
			end
			dt = math.min(dt, 0.1)
			local strength = Settings.CamBounce / 100
			local pv = root.AssemblyLinearVelocity
			-- цель пружины: камера остаётся позади движения; по вертикали проседает при прыжках и падении
			local target = Vector3.new(-pv.X, -pv.Y * 1.2, -pv.Z) * 0.09 * strength
			local limit = 4 * strength
			if target.Magnitude > limit and limit > 0 then
				target = target.Unit * limit
			end
			vel += ((target - off) * 38 - vel * 8) * dt -- чуть недодемпфированная пружина даёт мягкий отскок
			off += vel * dt
			applied = off
			cam.CFrame = cam.CFrame + off
			ownerCam,finalCF=cam,cam.CFrame
		end)
	end

	function M.Disable()
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(BIND)
		end
		if ownerCam and ownerCam==GetCamera() and ownerCam.CFrame==finalCF then ownerCam.CFrame=ownerCam.CFrame-applied end
		ownerCam,finalCF=nil,nil
		off,vel,applied=Vector3.zero,Vector3.zero,Vector3.zero
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11g2 CamPos: смещение камеры по X / Y / Z (нужно, когда аватар визуально выше настоящего).
-- Сдвиг не проходит сквозь стены: луч от камеры до новой позиции укорачивает смещение.
-- ----------------------------------------------------------------------------
Modules.CamPos = (function()
	local M = {}
	local BIND, BIND_END = "NLUIVisual_CamPos", "NLUIVisual_CamPosEnd"
	local MARGIN = 0.5 -- запас до стены, чтобы камера не упиралась вплотную
	local bound = false
	local applied, finalCF, fraction = Vector3.zero, nil, 1

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	pcall(function()
		params.RespectCanCollide = true -- считаются только стены с включённой коллизией
	end)

	--- Расстояние до ближайшей стены на пути origin -> direction (nil, если путь свободен). Свой персонаж, другие игроки и боты не мешают
	local function wallDistance(origin, direction)
		local ignore = { LocalPlayer.Character }
		for _ = 1, 4 do
			params.FilterDescendantsInstances = ignore
			local hit = Workspace:Raycast(origin, direction, params)
			if not hit then
				return nil
			end
			local model = hit.Instance:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then
				ignore[#ignore + 1] = model
			else
				return hit.Distance
			end
		end
		return nil
	end

	function M.Enable()
		if bound then
			return
		end
		bound = true
		applied, finalCF, fraction = Vector3.zero, nil, 1
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 2, function(dt)
			local cam = GetCamera()
			if not cam then
				return
			end
			-- Scriptable-камера, которую игра не обновляет: CFrame остаётся нашим, поэтому снимаем прошлое смещение
			if finalCF and cam.CFrame == finalCF and applied ~= Vector3.zero then
				cam.CFrame = cam.CFrame - applied
			end
			local cf = cam.CFrame
			local full = cf.RightVector * (Settings.CamX / 10) + Vector3.new(0, Settings.CamY / 10, 0) + cf.LookVector * (Settings.CamZ / 10)
			local length = full.Magnitude
			local target = 1
			if length > 0.01 then
				local wall = wallDistance(cf.Position, full)
				if wall then
					target = math.clamp((wall - MARGIN) / length, 0, 1) -- запас до стены только когда она есть
				end
			end
			-- к стене камера подъезжает сразу, а от стены возвращается плавно
			if target < fraction then
				fraction = target
			else
				fraction += (target - fraction) * ExpAlpha(10, math.min(dt, 0.1))
			end
			applied = full * fraction
			cam.CFrame = cf + applied
		end)
		-- после всех камерных модулей запоминаем итоговый CFrame (нужно для проверки выше)
		RunService:BindToRenderStep(BIND_END, Enum.RenderPriority.Camera.Value + 8, function()
			local cam = GetCamera()
			if cam then
				finalCF = cam.CFrame
			end
		end)
	end

	function M.Disable()
		if not bound then
			return
		end
		bound = false
		RunService:UnbindFromRenderStep(BIND)
		RunService:UnbindFromRenderStep(BIND_END)
		local cam = GetCamera()
		if cam and finalCF and cam.CFrame == finalCF and applied ~= Vector3.zero then
			cam.CFrame = cam.CFrame - applied
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11h FPerson: opt-in eye-level local view for the fixed overhead camera.
-- ----------------------------------------------------------------------------
Modules.FPerson=(function()
 local M={};local BIND="NLUIVisual_FPerson";local bound=false;local char,cm;local parts,changed={},{}
 local function restore()
  for part,rec in pairs(changed) do pcall(function() if part.LocalTransparencyModifier==rec.last then part.LocalTransparencyModifier=rec.original end end) end
  table.clear(changed)
 end
 local function clear() restore();if cm then cm:Clean();cm=nil end;char=nil;table.clear(parts) end
 local function headPart(part,head)
  if part==head then return true end
  local acc=part:FindFirstAncestorOfClass("Accessory");local handle=acc and acc:FindFirstChild("Handle");local attachment=handle and handle:FindFirstChildOfClass("Attachment")
  return attachment and head:FindFirstChild(attachment.Name)~=nil
 end
 function M.Enable()
  if bound then return end;bound=true
  RunService:BindToRenderStep(BIND,Enum.RenderPriority.Camera.Value+5,function()
   local c=LocalPlayer.Character;local head=c and c:FindFirstChild("Head")
   if not head or not IsFirstPerson() then if char then clear() end;return end
   if c~=char then
    clear();char=c;cm=Maid.new()
    local function add(obj) if obj:IsA("BasePart") and obj.Name~="HumanoidRootPart" then parts[obj]=true end end
    for _,obj in ipairs(c:GetDescendants()) do add(obj) end
    cm:Give(c.DescendantAdded:Connect(add))
    cm:Give(c.DescendantRemoving:Connect(function(obj) local rec=changed[obj];if rec and obj.LocalTransparencyModifier==rec.last then obj.LocalTransparencyModifier=rec.original end;parts[obj]=nil;changed[obj]=nil end))
   end
   for part in pairs(parts) do if part.Parent then
    local desired=headPart(part,head) and 1 or 0;local value=part.LocalTransparencyModifier;local rec=changed[part]
    if not rec then rec={original=value};changed[part]=rec elseif value~=rec.last then rec.original=value end
    rec.last=desired;if value~=desired then part.LocalTransparencyModifier=desired end
   end end
  end)
 end
 function M.Disable() if bound then bound=false;RunService:UnbindFromRenderStep(BIND) end;clear() end
 return M
end)()

Modules.Crosshair = (function()
	local M = {}
	local maid

	function M.Enable()
		maid = Maid.new()
		local root = Create("Frame", {
			Name = "NLUIFX_Crosshair", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Visible = false, Parent = ScreenGui,
		}, { Create("UIScale", { Name = "Scale" }) })
		maid:Give(root)
		for _, size in ipairs({ { 16, 2 }, { 2, 16 } }) do
			Create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0, 0), Size = UDim2.fromOffset(size[1], size[2]),
				BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.05, BorderSizePixel = 0, Parent = root,
			}, { Create("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.35 }) })
		end
		maid:Give(RunService.RenderStepped:Connect(function()
			root.Visible = IsFirstPerson() or IsLockedCenter()
			root.Scale.Scale = Settings.CrosshairSize / 100
		end))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11j CrosshairBox: плавающий квадрат над поверхностью в центре экрана (ShiftLock или первое лицо).
-- Квадрат парит над точкой попадания луча, ложится по нормали поверхности (повёрнутые блоки и
-- MeshPart - по их коллизии), медленно вращается. Невидимые детали пропускаются.
-- ----------------------------------------------------------------------------
Modules.CrosshairBox = (function()
	local M = {}
	local maid

	local function hitUnderCrosshair()
		local cam = GetCamera()
		if not cam then
			return nil
		end
		local vp = cam.ViewportSize
		local ray = cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
		local ignore = { FxFolder }
		if LocalPlayer.Character then
			ignore[2] = LocalPlayer.Character
		end
		for _ = 1, 4 do
			rayParams.FilterDescendantsInstances = ignore
			rayParams.RespectCanCollide = false
			local result = Workspace:Raycast(ray.Origin, ray.Direction * 500, rayParams)
			if not result then
				return nil
			end
			if result.Instance.Transparency >= 0.95 then
				ignore[#ignore + 1] = result.Instance
			else
				return result
			end
		end
		return nil
	end

	function M.Enable()
		maid = Maid.new()
		local part = Create("Part", {
			Name = "NLUIFX_CrosshairSquare", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			CastShadow = false, Transparency = 1, Size = Vector3.new(1.2, 0.05, 1.2), Parent = FxFolder,
		})
		maid:Give(part)
		local fills, strokes, guis = {}, {}, {}
		for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
			local sg = Create("SurfaceGui", {
				Face = face, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(128, 128),
				LightInfluence = 0, Enabled = false, Parent = part,
			})
			pcall(function()
				sg.Brightness = 2.5
			end)
			local stroke = Create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4, Transparency = 1 })
			local fill = Create("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundTransparency = 1, Parent = sg }, { stroke })
			guis[#guis + 1], fills[#fills + 1], strokes[#strokes + 1] = sg, fill, stroke
		end

		local current, appear = nil, 0
		maid:Give(RunService.RenderStepped:Connect(function(dt)
			dt = math.min(dt, 0.1)
			local t = os.clock()
			local hit = (IsFirstPerson() or IsLockedCenter()) and hitUnderCrosshair() or nil
			if hit then
				local n = hit.Normal
				local pos = hit.Position + n * (0.35 + math.sin(t * 3) * 0.06) -- парит над поверхностью
				local base = CFrame.lookAt(pos, pos + n) * CFrame.Angles(-math.pi / 2, 0, 0) -- ось Y = нормаль
				local goal = base * CFrame.Angles(0, t * 0.8, 0)
				current = current and current:Lerp(goal, ExpAlpha(16, dt)) or goal
				part.CFrame = current
				appear += (1 - appear) * ExpAlpha(12, dt)
			else
				appear += (0 - appear) * ExpAlpha(12, dt)
			end
			local size = 1.2 * Settings.BoxSize / 100 * (0.6 + 0.4 * appear)
			part.Size = Vector3.new(size, 0.05, size)
			local alpha = Settings.BoxAlpha / 100
			local color = Palette.GetColors()
			for i = 1, #fills do
				guis[i].Enabled = appear > 0.02
				fills[i].BackgroundColor3 = color
				fills[i].BackgroundTransparency = alpha + (1 - alpha) * (1 - appear)
				strokes[i].Transparency = 0.1 + 0.9 * (1 - appear)
			end
		end))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11k ForceThird: камера всегда от 3 лица в любой игре, со своим FOV.
-- Стандартная камера: поднимается минимальный зум. Кастомные системы (первое лицо, Scriptable):
-- если камера оказалась у головы, она отодвигается назад вдоль взгляда (со стеной не пересекается).
-- Совместимо с "Отставанием камеры", косметика при этом показывается как в третьем лице.
-- ----------------------------------------------------------------------------
Modules.ForceThird = (function()
	local M = {}
	local BIND = "NLUIVisual_ForceThird"
	local bound = false
	local saved, ownerCam, oldFov, lastFov

	function M.Enable()
		if bound then
			return
		end
		bound = true
		saved = {
			Mode = LocalPlayer.CameraMode,
			Min = LocalPlayer.CameraMinZoomDistance,
			Max = LocalPlayer.CameraMaxZoomDistance,
		}
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, function(dt)
			local cam = GetCamera()
			local char = LocalPlayer.Character
			local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
			if not cam or not head then
				return
			end
			local dist = Settings.ThirdDistance
			pcall(function()
				if LocalPlayer.CameraMode ~= Enum.CameraMode.Classic then
					LocalPlayer.CameraMode = Enum.CameraMode.Classic
				end
				if LocalPlayer.CameraMaxZoomDistance < dist then
					LocalPlayer.CameraMaxZoomDistance = dist
				end
				if LocalPlayer.CameraMinZoomDistance < dist then
					LocalPlayer.CameraMinZoomDistance = dist
				end
			end)
			-- камера слишком близко к голове (первое лицо чужой системы): отодвигаем назад
			local headPos = head.Position
			local camCF = cam.CFrame
			if (camCF.Position - headPos).Magnitude < 3.5 then
				local back = -camCF.LookVector
				local result = Raycast(headPos, back * dist, char, true)
				local d = result and math.max(result.Distance - 0.4, 0.5) or dist
				cam.CFrame = CFrame.new(headPos + back * d) * (camCF - camCF.Position)
			end
			if cam~=ownerCam then ownerCam,oldFov,lastFov=cam,cam.FieldOfView,nil end
			cam.FieldOfView += (Settings.ThirdFov - cam.FieldOfView) * ExpAlpha(10, dt)
			lastFov=cam.FieldOfView
		end)
	end

	function M.Disable()
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(BIND)
		end
		if ownerCam and ownerCam==GetCamera() and lastFov and math.abs(ownerCam.FieldOfView-lastFov)<.01 then ownerCam.FieldOfView=oldFov end
		ownerCam,oldFov,lastFov=nil,nil,nil
		if saved then
			local s = saved
			saved = nil
			pcall(function()
				LocalPlayer.CameraMinZoomDistance = math.min(s.Min,LocalPlayer.CameraMaxZoomDistance)
				LocalPlayer.CameraMaxZoomDistance = s.Max
				LocalPlayer.CameraMinZoomDistance = s.Min
				LocalPlayer.CameraMode = s.Mode
			end)
		end
	end

	return M
end)()


 local closed=false
 local statusLabel
 local refreshers={}
 local function report(msg)
  if statusLabel then statusLabel.Text=msg end
 end
 Root.avatar=NLUI.CreateAvatarChanger({MarketplaceService=game:GetService("MarketplaceService"),AssetService=game:GetService("AssetService"),Players=Players,Player=LocalPlayer,RunService=RealRunService,Workspace=Workspace,Folder=FxFolder,Report=report,IsFirstPerson=IsFirstPerson,IsPotato=function() return Modules.Potato and Modules.Potato.EffectsReduced() or false end})
 Root:Give(Root.avatar.Destroy)
 Modules.SkinChanger={Enable=function() Root.avatar.Enable("Skin") end,Disable=function() Root.avatar.Disable("Skin") end}
 Modules.AccessoryChanger={Enable=function() Root.avatar.Enable("Accessories") end,Disable=function() Root.avatar.Disable("Accessories") end}
 Modules.ClothingChanger={Enable=function() Root.avatar.Enable("Clothing") end,Disable=function() Root.avatar.Disable("Clothing") end}
 local function set(id,on)
  if closed then return false end
  local m=Modules[id]; if not m then return false end
  if IsEnabled(id)==on then return true end
  if Root.hotkeyActivated then Root.hotkeyActivated[id]=nil end
  if on and id=="TrailTorso" and Features.TrailFeet and not set("TrailFeet",false) then return false end
  if on and id=="TrailFeet" and Features.TrailTorso and not set("TrailTorso",false) then return false end
  if on and id=="DeathFX" and Features.DeathDecay and not set("DeathDecay",false) then return false end
  if on and id=="DeathDecay" and Features.DeathFX and not set("DeathFX",false) then return false end
  Root.bindingGeneration[id]=(Root.bindingGeneration[id] or 0)+1
  local ok,err=true,nil
  Features[id]=on
  if on and Root.cosmeticIds[id] and IsFirstPerson() then
   Root.suspended[id]=true
  elseif not on and Root.suspended[id] then
   Root.suspended[id]=nil
  else
   Root.bindingOwner=id
   ok,err=pcall(on and m.Enable or m.Disable)
   Root.bindingOwner=nil
  end
  Features[id]=on and ok or false
  if id=="ScreenShake" and not on then pcall(m.Stop) end
  if not on and (id=="DeathFX" or id=="DeathDecay") then DeathFx.CancelFades() end
  if not ok then
   Root.bindingGeneration[id]+=1;Root.suspended[id]=nil
   pcall(m.Disable);report(id..": unavailable");warn("NLUI Visuals: "..tostring(err))
  end
  for _,f in ipairs(refreshers) do pcall(f) end
  return ok
 end
 Root.bindingFailure=function(id,err)
  if closed or not IsEnabled(id) then return end
  set(id,false);report(id..": initialization failed");warn("[NLUI Visuals] "..tostring(err))
 end
 -- Keep desired toggle state while first-person cosmetics are temporarily suspended.
 Root:Give(RunService.Heartbeat:Connect(function()
  local now=os.clock()
  if closed or now-(Root.cosmeticChecked or -math.huge)<.2 then return end
  Root.cosmeticChecked=now
  local wanted=false
  for id in pairs(Root.cosmeticIds) do if IsEnabled(id) then wanted=true;break end end
  if not wanted then return end
  local fp=IsFirstPerson()
  for id in pairs(Root.cosmeticIds) do
   if IsEnabled(id) and fp~=(Root.suspended[id]==true) then
    Root.bindingGeneration[id]=(Root.bindingGeneration[id] or 0)+1
    Root.bindingOwner=id
    local ok,err=pcall(fp and Modules[id].Disable or Modules[id].Enable)
    Root.bindingOwner=nil
    if ok then Root.suspended[id]=fp and true or nil
    else Root.suspended[id]=nil;Root.bindingFailure(id,err) end
   end
  end
 end))
 local function rebuild(id)
  if not IsEnabled(id) then return end
  if not set(id,false) or not set(id,true) then error("Cannot rebuild "..id) end
 end
 local function targetRestart()
  local a,i=IsEnabled("TargetAura"),IsEnabled("TargetInfo")
  if a then set("TargetAura",false) end
  if i then set("TargetInfo",false) end
  if a then set("TargetAura",true) end
  if i then set("TargetInfo",true) end
 end
 -- Keep low-graphics option non-destructive: do not modify world materials or collision.
 local shadows
 Modules.LowGraphics={Enable=function() shadows=Lighting.GlobalShadows;Lighting.GlobalShadows=false;Root.visualLock.set("LowGraphics",Lighting,{GlobalShadows=false}) end,
  Disable=function() Root.visualLock.clear("LowGraphics");if shadows~=nil then Lighting.GlobalShadows=shadows;shadows=nil end end}
 -- Lightweight Potato: a one-shot environment snapshot, no world traversal or polling.
 Modules.Potato=(function()
  local M={}
  local enabled=false
  local saved={}
  local function apply(obj,prop,value)
   if not obj then return end
   local ok,old=pcall(function() return obj[prop] end)
   if not ok or old==value then return end
   local wrote=pcall(function() obj[prop]=value end)
   if wrote then
    local read,actual=pcall(function() return obj[prop] end)
    if read and actual~=old then saved[#saved+1]={obj=obj,prop=prop,original=old,applied=actual} end
   end
  end
  local function restore()
   for i=#saved,1,-1 do
    local entry=saved[i]
    pcall(function()
     if entry.obj[entry.prop]==entry.applied then entry.obj[entry.prop]=entry.original end
    end)
    saved[i]=nil
   end
  end
  -- No material or texture overrides: ToolTint can keep its own appearance.
  function M.AppearanceReduced() return false end
  function M.EffectsReduced() return enabled end
  function M.Enable()
   if enabled then return end
   enabled=true
   apply(Lighting,"GlobalShadows",false)
   local terrain=Workspace.Terrain
   apply(terrain,"WaterWaveSize",0)
   apply(terrain,"WaterReflectance",0)
   apply(terrain,"Decoration",false)
   -- Only existing direct Lighting children. Keep color, blur warnings and all
   -- world effects untouched. Do not compete with NLUI's own effect controller.
   for _,obj in ipairs(Lighting:GetChildren()) do
    if obj.Name:sub(1,7)~="NLUIFX_" and (obj:IsA("BloomEffect") or obj:IsA("SunRaysEffect") or obj:IsA("DepthOfFieldEffect")) then
     apply(obj,"Enabled",false)
    end
   end
   Root.avatar.RefreshEffects()
  end
  function M.Disable()
   if not enabled then return end
   enabled=false
   restore()
   Root.avatar.RefreshEffects()
  end
  function M.Flush()
   if not enabled then restore() end
  end
  Root:Give(M.Disable)
  return M
 end)()
 -- Local camera/lighting-only effects. No world or enemy geometry changes.
 do
  local function effect(id,class,props)
   local obj
   Modules[id]={Enable=function() obj=Create(class,{Name="NLUIFX_"..id,Parent=Lighting});Modules[id].Refresh() end,
    Disable=function() Root.visualLock.clear("Effect/"..id);if obj then obj:Destroy();obj=nil end end,
    Refresh=function()
     if not obj or not obj.Parent then return end
     local goal=props();goal.Enabled=true
     for k,x in pairs(goal) do obj[k]=x end
     Root.visualLock.set("Effect/"..id,obj,goal,function() if IsEnabled(id) then Modules[id].Enable() end end)
    end}
  end
  Settings.Exposure=50;Settings.LocalContrast=25;Settings.Bloom=35;Settings.DepthBlur=20;Settings.Vignette=25
  Settings.NightTint=Color3.fromRGB(173,194,235);Settings.NightBrightness=-16;Settings.NightSaturation=-18
  Settings.FullbrightTint=Color3.new(1,1,1);Settings.FullbrightBrightness=20;Settings.FullbrightContrast=-12
  effect("Exposure","ColorCorrectionEffect",function() return {Brightness=(Settings.Exposure-50)/100} end)
  effect("Nightmode","ColorCorrectionEffect",function() return {Brightness=Settings.NightBrightness/100,Saturation=Settings.NightSaturation/100,TintColor=Settings.NightTint} end)
  effect("Fullbright","ColorCorrectionEffect",function() return {Brightness=Settings.FullbrightBrightness/100,Contrast=Settings.FullbrightContrast/100,TintColor=Settings.FullbrightTint} end)
  effect("LocalContrast","ColorCorrectionEffect",function() return {Contrast=Settings.LocalContrast/100} end)
  effect("Bloom","BloomEffect",function() return {Intensity=Settings.Bloom/50,Size=24,Threshold=1.1} end)
  effect("DepthBlur","DepthOfFieldEffect",function() return {FarIntensity=Settings.DepthBlur/100,NearIntensity=0,FocusDistance=35,InFocusRadius=24} end)
  local vignette,gradients
  Modules.Vignette={Enable=function()
   vignette=Create("Frame",{Name="NLUIFX_Vignette",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,Parent=ScreenGui})
   vignette:SetAttribute("LegacyFixedColor",true);gradients={}
   for i=1,4 do
    local edge=Create("Frame",{BorderSizePixel=0,BackgroundColor3=Color3.new(0,0,0),Position=({UDim2.fromScale(0,0),UDim2.fromScale(.82,0),UDim2.fromScale(0,0),UDim2.fromScale(0,.82)})[i],Size=i<=2 and UDim2.fromScale(.18,1) or UDim2.fromScale(1,.18),Parent=vignette})
    gradients[i]=Create("UIGradient",{Rotation=({0,180,90,270})[i],Parent=edge})
   end
   Modules.Vignette.Refresh()
  end,Disable=function() if vignette then vignette:Destroy();vignette=nil;gradients=nil end end,
  Refresh=function() for _,g in ipairs(gradients or {}) do g.Transparency=NumberSequence.new(1-Settings.Vignette/100,1) end end}
  -- Local cosmetic overrides for the player's held models only.
  Settings.ToolTint=Color3.fromRGB(152,176,255) -- retained for old profiles
  Settings.HeldFillTransparency=55;Settings.HeldOutlineTransparency=100
  Root.heldColors={"Shared color","Original"}
  for _,scheme in ipairs(Palette.Schemes) do Root.heldColors[#Root.heldColors+1]=scheme.Name end
  Root.heldColors[#Root.heldColors+1]="Custom";Root.heldCustomIndex=#Root.heldColors
  Root.heldMaterials={"Original","Neon","Metal","Glass","Smooth plastic","Force field","Wood"}
  Settings.SharedLookMaterial=1;Settings.HeldMaterialMode=1
  Root.heldMaterialOptions=table.clone(Root.heldMaterials);table.insert(Root.heldMaterialOptions,"Shared material")
  Root.heldMaterialValues={[2]=Enum.Material.Neon,[3]=Enum.Material.Metal,[4]=Enum.Material.Glass,[5]=Enum.Material.SmoothPlastic,[6]=Enum.Material.ForceField,[7]=Enum.Material.Wood}
  for _,kind in ipairs({"Other"}) do
   Settings[kind.."LookColor"]=1;Settings[kind.."LookMaterial"]=1
   Settings[kind.."CustomColor"]=Settings.ToolTint
   Settings[kind.."LookTexture"]=1;Settings[kind.."LookGlow"]=0;Settings[kind.."LookReflectance"]=0
  end
  local maid,refreshTint
  -- Standard equipment only; an application may provide additional cosmetic roots.
  local function heldRoots(char)
   local roots={}
   for _,obj in ipairs(char:GetChildren()) do
    if obj:IsA("Tool") then
     roots[obj]="Other"
    end
   end
   if type(options.equipmentRoots)=="function" then
    local ok,extra=pcall(options.equipmentRoots,char)
    if ok and type(extra)=="table" then for obj,kind in pairs(extra) do
     if typeof(obj)=="Instance" and obj:IsDescendantOf(char) and (kind==true or kind=="Item" or kind=="Weapon" or kind=="Pickaxe" or kind=="Other") then roots[obj]="Other" end
    end end
   end
   return roots
  end
  Modules.ToolTint={Enable=function()
   maid=Maid.new()
   BindCharacter(maid,function(char,cmaid,isAlive)
    if not isAlive() then return end
    local alive=true;local queued=false;local serial=0
    local owned={};local effects={}
    local function restore(obj,prop,entry)
     pcall(function() if obj.Parent and obj[prop]==entry.applied then obj[prop]=entry.original end end)
    end
    local function clearProps(obj,props)
     for prop,entry in pairs(props) do restore(obj,prop,entry) end
    end
    local function apply(obj,prop,value)
     local props=owned[obj];local entry=props and props[prop]
     if value==nil then
      if entry then restore(obj,prop,entry);props[prop]=nil end
      return
     end
     pcall(function()
      local old=obj[prop]
      if entry and old~=entry.applied then entry.original=old end
      if old~=value then obj[prop]=value end
      if not props then props={};owned[obj]=props end
      if not entry then entry={original=old};props[prop]=entry end
      entry.applied=obj[prop]
     end)
    end
    local function clearEffect(fx)
     for _,obj in pairs(fx) do if typeof(obj)=="Instance" then pcall(function() obj:Destroy() end) end end
    end
    local function update()
     if not alive or not isAlive() then return end
     local roots=heldRoots(char);local wanted={}
     local reduced=Modules.Potato.AppearanceReduced()
     -- Do not compete with Potato over original materials or textures.
     if reduced then
      for obj,props in pairs(owned) do clearProps(obj,props) end
      table.clear(owned)
     end
     for root,fx in pairs(effects) do if not roots[root] then clearEffect(fx);effects[root]=nil end end
     local highlighted=0
     for root,kind in pairs(roots) do
      local index=Settings[kind.."LookColor"]
      local tint=index==1 and Settings.ToolTint or (index==Root.heldCustomIndex and Settings[kind.."CustomColor"] or (index>=3 and Palette.Schemes[index-2] and Palette.Schemes[index-2].A or nil))
      local materialIndex=Settings[kind.."LookMaterial"]
      if Settings.HeldMaterialMode==2 or materialIndex==#Root.heldMaterialOptions then materialIndex=Settings.SharedLookMaterial end
      local material=Root.heldMaterialValues[materialIndex]
      local flat=Settings[kind.."LookTexture"]==2
      local reflectance=Settings[kind.."LookReflectance"]
      local glow=Settings[kind.."LookGlow"]/100
      local objects=root:GetDescendants();table.insert(objects,root)
      local anchor
      for _,obj in ipairs(objects) do
       local node=obj;local excluded=false
       while node and node~=root do
        if roots[node] then excluded=true;break end
        node=node.Parent
       end
       if not excluded then
       if obj:IsA("BasePart") then
        wanted[obj]=true
        if not reduced then
         apply(obj,"Color",tint)
         apply(obj,"Material",material)
         apply(obj,"MaterialVariant",material and "" or nil)
         apply(obj,"Reflectance",reflectance>0 and reflectance/100 or nil)
         if obj:IsA("MeshPart") then apply(obj,"TextureID",flat and "" or nil) end
        end
        if obj.Transparency<1 and (not anchor or obj.Size.Magnitude>anchor.Size.Magnitude) then anchor=obj end
       elseif not reduced and obj:IsA("SpecialMesh") then
        wanted[obj]=true;apply(obj,"TextureId",flat and "" or nil)
        apply(obj,"VertexColor",tint and Vector3.new(tint.R,tint.G,tint.B) or nil)
       elseif not reduced and obj:IsA("SurfaceAppearance") then
        wanted[obj]=true;apply(obj,"Color",tint) -- optional engine property; never detach PBR assets
       elseif not reduced and (obj:IsA("Decal") or obj:IsA("Texture")) then
        wanted[obj]=true;apply(obj,"Color3",tint);apply(obj,"Transparency",flat and 1 or nil)
       end
       end
      end
      local fx=effects[root]
      if not fx then fx={};effects[root]=fx end
      local adornee=(root:IsA("Model") or root:IsA("BasePart")) and root or anchor
      if tint and adornee and highlighted<12 then
       highlighted=highlighted+1
       if fx.highlight and not fx.highlight.Parent then fx.highlight=nil end
       if not fx.highlight then fx.highlight=Create("Highlight",{Name="NLUIFX_HeldTint",DepthMode=Enum.HighlightDepthMode.Occluded,OutlineTransparency=1,Parent=FxFolder}) end
       fx.highlight.Adornee=adornee;fx.highlight.FillColor=tint;fx.highlight.OutlineColor=tint
       fx.highlight.FillTransparency=Settings.HeldFillTransparency/100
       fx.highlight.OutlineTransparency=Settings.HeldOutlineTransparency/100
      elseif fx.highlight then fx.highlight:Destroy();fx.highlight=nil end
      if glow>0 and anchor then
       if fx.light and not fx.light.Parent then fx.light=nil end
       if not fx.light then fx.light=Create("PointLight",{Name="NLUIFX_HeldGlow",Shadows=false,Parent=anchor}) end
       fx.light.Parent=anchor;fx.light.Color=tint or anchor.Color;fx.light.Brightness=glow*2;fx.light.Range=4+glow*8
      elseif fx.light then fx.light:Destroy();fx.light=nil end
     end
     for obj,props in pairs(owned) do if not wanted[obj] then clearProps(obj,props);owned[obj]=nil end end
     for root,fx in pairs(effects) do if not roots[root] then clearEffect(fx);effects[root]=nil end end
    end
    local function schedule()
     if not alive or queued then return end
     queued=true;serial=serial+1;local token=serial
     task.delay(.15,function()
      if not alive or serial~=token or not isAlive() then return end
      queued=false
      local ok,err=pcall(update)
      if not ok then warn("[NLUI held appearance] "..tostring(err)) end
     end)
    end
    local function immediate()
     if not alive or not isAlive() then return end
     serial=serial+1;queued=false
     local ok,err=pcall(update)
     if not ok then warn("[NLUI held appearance] "..tostring(err)) end
    end
    refreshTint=immediate
    local function relevant(obj)
     if obj.Name=="NLUIFX_HeldGlow" then return false end
     if obj:IsA("Tool") or options.equipmentRoots then return true end
     local node=obj.Parent
     while node and node~=char do
      if node:IsA("Tool") then return true end
      node=node.Parent
     end
     return false
    end
    cmaid:Give(char.DescendantAdded:Connect(function(obj) if relevant(obj) then schedule() end end))
    cmaid:Give(char.DescendantRemoving:Connect(function(obj) if relevant(obj) then schedule() end end))
    if options.equipmentChanged then cmaid:Give(options.equipmentChanged:Connect(schedule)) end
    cmaid:Give(function()
     alive=false;serial=serial+1
     if refreshTint==immediate then refreshTint=nil end
     for obj,props in pairs(owned) do clearProps(obj,props) end
     for _,fx in pairs(effects) do clearEffect(fx) end
     table.clear(owned);table.clear(effects)
    end)
    update()
   end)
  end,Disable=function() if maid then maid:Clean();maid=nil end;refreshTint=nil end,
  Refresh=function() if refreshTint then refreshTint() end end}
 end
 -- Compact, read-only status bar. Missing metrics are never guessed.
 local wm,wmConn
 Settings.WatermarkTransparency=60;Settings.HotkeysTransparency=60
 function Root.wmBackground()
  if wm then wm.BackgroundTransparency=Settings.WatermarkTransparency/100 end
 end
 function Root.wmTheme()
  if not wm then return end
  wm.BackgroundColor3=Root.hudColors.bg
  Root.wmBackground()
  wm.Label.TextColor3=Root.hudColors.ink;Root.hudOverlayTextStyle(wm.Label)
  wm.Avatar.ImageTransparency=0
 end
 local wmFields={Logo=true,Fps=true,Ping=true,Nick=true,Avatar=true,Loss=true,Time=true}
 local wmPos=3
 local wmVertical=1
 local wmSize=100
 Root.wmDensity=2
 local function wmLayout()
  if not wm then return end
  local x=({0,.5,1})[wmPos];local y=wmVertical==1 and 0 or 1
  wm.AnchorPoint=Vector2.new(x,y);wm.Position=UDim2.new(x,x==0 and 12 or x==1 and -12 or 0,y,y==0 and 8 or -12)
  wm.Scale.Scale=wmSize/100
  wm.Layout.Padding=UDim.new(0,({4,7,11})[Root.wmDensity])
  wm.Label.TextSize=13
  if Root.wmFit then Root.wmFit() end
 end
 function Root.wmFit()
  if not wm then return end
  local height=({26,29,33})[Root.wmDensity]
  local showAvatar=wmFields.Avatar and not Root.streamer.active
  local showLabel=wm.Label.Text~=""
  local textWidth=0
  if showLabel then
   local measured=game:GetService("TextService"):GetTextSize(wm.Label.Text,wm.Label.TextSize,wm.Label.Font,Vector2.new(10000,height))
   textWidth=math.ceil(measured.X)+4
  end
  local gap=showAvatar and showLabel and wm.Layout.Padding.Offset or 0
  local fixed=18+(showAvatar and 19 or 0)+gap
  local limit=math.max(0,math.floor((ScreenGui.AbsoluteSize.X-24)/math.max(.01,wmSize/100))-fixed)
  if ScreenGui.AbsoluteSize.X>0 then textWidth=math.min(textWidth,limit) end
  wm.Label.Size=UDim2.fromOffset(textWidth,height)
  wm.Label.Visible=showLabel;wm.Avatar.Visible=showAvatar
  wm.Size=UDim2.fromOffset(fixed+textWidth,height)
  wm.Visible=showLabel or showAvatar
 end
 function Root.wmRead()
  local result={}
  if wmFields.Logo then result[#result+1]="NL" end
  if wmFields.Nick then result[#result+1]=Root.streamerName(LocalPlayer,false) end
  if wmFields.Fps then result[#result+1]=Root.wmFps or "— FPS" end
  if wmFields.Ping then
   local ok,val=pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
   result[#result+1]=ok and type(val)=="number" and string.format("%d ms",math.floor(val+.5)) or "— ms"
  end
  if wmFields.Loss then
   local loss
   pcall(function()
    local items=Stats.Network.ServerStatsItem
    for _,name in ipairs({"Packet Loss","Packet Loss %","PacketLoss"}) do
     local item=items:FindFirstChild(name)
     if item then
      local str=item:GetValueString();local value=type(str)=="string" and tonumber(str:match("([%d%.]+)%s*%%"))
      if value and value>=0 and value<=100 then loss=value;break end
     end
    end
   end)
   result[#result+1]=loss and string.format("Loss %.1f%%",loss) or "Loss N/A"
  end
  if wmFields.Time then result[#result+1]=os.date("%H:%M:%S") end
  if wm then
   local value=table.concat(result,"   ·   ")
   if wm.Label.Text~=value then wm.Label.Text=value;Root.wmFit()
   elseif wm.Avatar.Visible~=(wmFields.Avatar and not Root.streamer.active) then Root.wmFit() end
   local image=Root.streamer.active and "" or string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150",LocalPlayer.UserId)
   if wm.Avatar.Image~=image then wm.Avatar.Image=image end
  end
 end
 Modules.Watermark={Enable=function()
  wm=Create("Frame",{Name="NLUIWatermark",Size=UDim2.fromOffset(40,29),BackgroundColor3=Root.hudColors.bg,BackgroundTransparency=Settings.WatermarkTransparency/100,BorderSizePixel=0,Parent=ScreenGui},{Corner(UDim.new(0,9))})
  wm:SetAttribute("LegacyFixedColor",true)
  Create("UIScale",{Name="Scale",Scale=1,Parent=wm})
  Create("UIPadding",{PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9),Parent=wm})
  Create("UIListLayout",{Name="Layout",FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=wm})
  local label=Create("TextLabel",{Name="Label",LayoutOrder=1,Size=UDim2.fromOffset(0,29),BackgroundTransparency=1,TextColor3=Root.hudColors.ink,Font=Enum.Font.GothamMedium,TextSize=13,Text="",TextTransparency=0,TextTruncate=Enum.TextTruncate.AtEnd,Parent=wm})
  Root.hudOverlayTextStyle(label)
  local avatar=Create("ImageLabel",{Name="Avatar",LayoutOrder=2,Size=UDim2.fromOffset(19,19),BackgroundTransparency=1,ImageTransparency=0,Parent=wm},{Corner(UDim.new(1,0))})
  avatar.Image=Root.streamer.active and "" or string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150",LocalPlayer.UserId)
  wmLayout();Root.wmRead();local count,total=0,0
  -- Real frame timing and independent HUD refresh, never the host's optional scheduler.
  wmConn=RealRunService.RenderStepped:Connect(function(dt)
   if type(dt)~="number" or dt<=0 then return end
   count=count+1;total=total+dt;if total<.5 then return end
   local measured=count/total;count,total=0,0
   Root.wmFps=string.format("%d FPS",math.floor(measured+.5))
   local started=os.clock();local ok,err=pcall(Root.wmRead)
   if options.scheduler and options.scheduler.DiagnosticMark then options.scheduler:DiagnosticMark("NLUI.hud.watermark",os.clock()-started,ok) end
   if not ok and not Root.wmError then Root.wmError=true;warn("[NLUI watermark] "..tostring(err)) elseif ok then Root.wmError=false end
  end)
 end,Disable=function() if wmConn then wmConn:Disconnect();wmConn=nil end;if wm then wm:Destroy();wm=nil end end}
 Root:Give(ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if wm then Root.wmFit() end end))

 -- Privacy is restricted to name displays; game state and player identity are not modified.
 do
  local st=Root.streamer
  local playerGui=LocalPlayer:FindFirstChildOfClass("PlayerGui")
  local function refreshDisplays()
   if r.streamerProfilePaint then pcall(r.streamerProfilePaint,st.active,st.alias) end
   if Root.wmRead then Root.wmRead() end
   Target.RefreshPrivacy()
  end
  local function replacement(value)
   if type(value)~="string" then return nil end
   local prefix=value:sub(1,1)=="@" and "@" or ""
   local bare=prefix=="@" and value:sub(2) or value
   local match,ambiguous
   for _,p in ipairs(Players:GetPlayers()) do
    if bare==p.Name then return prefix..Root.streamerName(p,true) end
    if bare==p.DisplayName then if match then ambiguous=true else match=p end end
   end
   return ambiguous and (prefix.."Player") or (match and (prefix..Root.streamerName(match,false)) or nil)
  end
  local function write(record,value)
   record.last=value;record.busy=true
   local ok=pcall(function() record.obj[record.prop]=value end)
   record.busy=false;return ok
  end
  local function update(record)
   if not st.active or record.busy then return end
   local obj=record.obj
   local ok,value=pcall(function() return obj[record.prop] end)
   if not ok then return end
   if value~=record.last then record.original=value end
   local desired=record.player and Root.streamerName(record.player,false) or replacement(record.original)
   if not desired and record.overhead and type(record.original)=="string" then
    local p=record.overhead;local source=record.original;local alias=Root.streamerName(p,false)
    local candidates={p.Name,p.DisplayName};table.sort(candidates,function(a,b) return #a>#b end)
    for _,name in ipairs(candidates) do
     if #name>0 then
      local escaped=name:gsub("([^%w])","%%%1")
      local changed,count=source:gsub("%f[%w_]"..escaped.."%f[^%w_]",function() return alias end)
      if count>0 then desired=changed;break end
     end
    end
   end
   if desired and desired~=value then write(record,desired)
   elseif not desired and value==record.last and record.original~=value then write(record,record.original) end
  end
  local function untrack(obj)
   local record=st.records and st.records[obj];if not record then return end
   st.records[obj]=nil
   if record.conn then record.conn:Disconnect() end
   if record.destroy then record.destroy:Disconnect() end
   pcall(function() if record.last~=nil and obj[record.prop]==record.last then obj[record.prop]=record.original end end)
  end
  local function track(obj,prop,player,overhead)
   if not st.active or st.records[obj] then return end
   local record={obj=obj,prop=prop,player=player,overhead=overhead,original=obj[prop]}
   st.records[obj]=record
   record.conn=obj:GetPropertyChangedSignal(prop):Connect(function() update(record) end)
   record.destroy=obj.Destroying:Connect(function() untrack(obj) end)
   update(record)
  end
  local function addLabel(obj)
   if obj:IsA("TextLabel") or obj:IsA("TextButton") then track(obj,"Text") end
  end
  local function attachList(list)
   if st.list==list then return end
   if st.listMaid then st.listMaid:Clean() end
   st.list=list;st.listMaid=Maid.new();local lm=st.listMaid
   lm:Give(list.DescendantAdded:Connect(addLabel))
   lm:Give(list.DescendantRemoving:Connect(untrack))
   for _,obj in ipairs(list:GetDescendants()) do addLabel(obj) end
  end
  local function attachPlayer(player)
   Root.streamerName(player,false)
   local pm=Maid.new();st.players[player]=pm
   local function character(char)
    if not st.active or not char then return end
    local hum=char:FindFirstChildOfClass("Humanoid")
    if hum then track(hum,"DisplayName",player) end
   end
   local function attach(char)
    if pm.char then pm.char:Clean() end
    local cm=Maid.new();pm.char=cm
    cm:Give(char.ChildAdded:Connect(function(child) if child:IsA("Humanoid") then track(child,"DisplayName",player) end end))
    cm:Give(char.ChildRemoved:Connect(function(child) if child:IsA("Humanoid") then untrack(child) end end))
    local function overheadLabel(obj)
     if not (obj:IsA("TextLabel") or obj:IsA("TextButton")) then return end
     if obj:FindFirstAncestorOfClass("BillboardGui") then track(obj,"Text",nil,player) end
    end
    cm:Give(char.DescendantAdded:Connect(overheadLabel))
    cm:Give(char.DescendantRemoving:Connect(function(obj) if st.records[obj] and st.records[obj].overhead==player then untrack(obj) end end))
    cm:Give(function() for obj,record in pairs(st.records) do if record.overhead==player then untrack(obj) end end end)
    for _,obj in ipairs(char:GetDescendants()) do overheadLabel(obj) end
    character(char)
   end
   pm:Give(function() if pm.char then pm.char:Clean() end end)
   pm:Give(player.CharacterAdded:Connect(attach))
   pm:Give(player.CharacterRemoving:Connect(function(char) local hum=char:FindFirstChildOfClass("Humanoid");if hum then untrack(hum) end;if pm.char then pm.char:Clean();pm.char=nil end end))
   if player.Character then attach(player.Character) end
  end
  function st.refresh()
   if st.active then for _,record in pairs(st.records) do update(record) end end
   refreshDisplays()
  end
  local function disable()
   st.active=false
   if st.maid then st.maid:Clean();st.maid=nil end
   if st.listMaid then st.listMaid:Clean();st.listMaid=nil end
   st.list=nil
   for _,pm in pairs(st.players or {}) do pm:Clean() end
   st.players={}
   local records=st.records or {};for obj in pairs(records) do untrack(obj) end
   st.records={};refreshDisplays()
  end
  Modules.Streamer={Enable=function()
   st.active=true;st.records={};st.players={};st.maid=Maid.new()
   for _,player in ipairs(Players:GetPlayers()) do attachPlayer(player) end
   st.maid:Give(Players.PlayerAdded:Connect(attachPlayer))
   st.maid:Give(Players.PlayerRemoving:Connect(function(player)
    if st.players[player] then st.players[player]:Clean();st.players[player]=nil end
    for obj,record in pairs(st.records) do if record.player==player or record.overhead==player then untrack(obj) end end
   end))
   if playerGui then
    st.maid:Give(playerGui.ChildAdded:Connect(function(obj) if obj.Name=="PlayerList" then attachList(obj) end end))
    st.maid:Give(playerGui.ChildRemoved:Connect(function(obj) if st.list==obj then if st.listMaid then st.listMaid:Clean();st.listMaid=nil end;st.list=nil;for target,record in pairs(st.records) do if not record.player and not record.overhead then untrack(target) end end end end))
    local list=playerGui:FindFirstChild("PlayerList");if list then attachList(list) end
   end
   st.refresh()
  end,Disable=disable}
  Root:Give(disable)
 end
 local function setTime(i) TimeCtl.Set(i) end
 -- Camera transforms are optional and exclusive: no combined CFrame modifiers.
 local cameraIds={"ScreenShake","Stretch","CameraBounce","CamPos","ForceThird","FPerson"}
 local rawSet=set
 set=function(id,on)
  if on and options.cameraProfile=="Overhead" and (id=="ForceThird" or id=="Crosshair" or id=="CrosshairBox" or id=="FPerson" or id=="CamPos" or id=="CameraBounce" or id=="ScreenShake" or id=="Stretch" or id=="Fov") then return false end
  if on and options.hiddenFeatures and options.hiddenFeatures[id] then return false end
  if on and id=="Potato" then
   if IsEnabled("LowGraphics") and not rawSet("LowGraphics",false) then return false end
  elseif on and id=="LowGraphics" then
   if IsEnabled("Potato") and not rawSet("Potato",false) then return false end
   Modules.Potato.Flush()
  end
  if on and id=="Nightmode" and IsEnabled("Fullbright") and not rawSet("Fullbright",false) then return false end
  if on and id=="Fullbright" and IsEnabled("Nightmode") and not rawSet("Nightmode",false) then return false end
  if on and id=="Fov" and IsEnabled("ForceThird") and not rawSet("ForceThird",false) then return false end
  if on and id=="ForceThird" and IsEnabled("Fov") and not rawSet("Fov",false) then return false end
  if on then for _,k in ipairs(cameraIds) do if k==id then
   for _,other in ipairs(cameraIds) do if other~=id and IsEnabled(other) and not rawSet(other,false) then return false end end
   break end end end
  return rawSet(id,on)
 end
 local function mk(class,props,p)
  props.Parent=p;local obj=Create(class,props)
  if options.onCreate then options.onCreate(obj,props,palette) end
  if obj:IsA("TextBox") and type(props.PlaceholderText)=="string" then obj:SetAttribute("NLUI_PlaceholderKey",props.PlaceholderText);obj.PlaceholderText=NLUI.Translate(r.locale or "ENG",props.PlaceholderText) end
  if palette.fontFamily and props.Font and (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then
   NLUI.ApplyTextStyle(obj,palette,props.Font==Enum.Font.Gotham and "body" or "setting")
  end
  if class=="TextButton" and props.Text~=nil and props.Name~="PickerInput" then NLUI.BindIconCaption(obj,mk) end
  return obj
 end
 local function text(p,x,y,w,h,str,size,color)
  return mk("TextLabel",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,Text=str,Font=Enum.Font.GothamMedium,TextSize=size or 12,TextColor3=color or palette.ink,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},p)
 end
 local function round(p,n) mk("UICorner",{CornerRadius=UDim.new(0,n)},p) end
 local function button(p,x,y,w,h,str,cb)
  local b=mk("TextButton",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=palette.field,BackgroundTransparency=.1,Text=str,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=palette.ink,BorderSizePixel=0,AutoButtonColor=true},p)
  b:SetAttribute("LegacyCustomControl",true)
  if str=="×" or str=="✕" then
   b.BackgroundTransparency=1;b.AutoButtonColor=false;b.BorderSizePixel=0
  else round(b,6) end
  b.Activated:Connect(cb);return b
 end
 -- Fixed category bar; independent scrolling pages; no per-frame UI updates.
 local categories={"Character","Inventory","World","Target","Effects","Screen","Camera"}
 local pages,categoryButtons={},{}
 local activeCategory="Character"
 local categoryTitle
 local popup,shield,dragState
 local advancedPopup,advancedShield,advancedRows
 local popupLayer=mk("Frame",{Name="VisualPopupLayer",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=100,Visible=false},popupHost)
 Root:Give(popupLayer)
 local ownedModal,backgroundScrollLock,advancedScrollLock
 local closePopup,closeAdvanced
 local function updateModal()
  local new=popup or advancedPopup
  if new and not backgroundScrollLock then backgroundScrollLock=NLUI.LockScrollFrames(r.menuScrollRoot or parent,options.navigationScroll) end
  if not new and backgroundScrollLock then backgroundScrollLock:Disconnect();backgroundScrollLock=nil end
  if popup and advancedPopup then
   if not advancedScrollLock then advancedScrollLock=NLUI.LockScrollFrames(advancedPopup) end
  elseif advancedScrollLock then advancedScrollLock:Disconnect();advancedScrollLock=nil end
  popupLayer.Visible=new~=nil
  if new or (ownedModal and r.uiModalRoot==ownedModal) then
   r.uiModalRoot=new
   r.uiModalClose=new and function() if popup then closePopup() else closeAdvanced() end end or nil
  end
  ownedModal=new
  if r.gamepadRefresh then r.gamepadRefresh() end
 end
 local function overlayButton(z,callback)
  local b=button(popupLayer,0,0,1,1,"",callback)
  b.Size=UDim2.fromScale(1,1);b.BackgroundTransparency=1;b.ZIndex=z;b.Selectable=false;b.AutoButtonColor=false
  return b
 end
 closeAdvanced=function()
  if not advancedPopup then return end
  -- The inspector belongs to this settings session. Preserve its results but
  -- never leave its window visible after the owning settings are closed.
  if Root.bundleInspectorOwner==advancedPopup then
   Root.bundleInspectorOwner=nil
   if Root.bundleInspectorPanel then Root.bundleInspectorPanel.Visible=false end
  end
  if popup then closePopup() end
  for _,entry in ipairs(advancedRows or {}) do
   for _,child in ipairs(entry.frame:GetDescendants()) do if child:IsA("TextBox") and child:IsFocused() then child:ReleaseFocus() end end
   entry.frame.Visible=false;entry.frame.Parent=entry.home;entry.frame.Position=entry.position
  end
  advancedRows=nil;if r.menuMotion then r.menuMotion.cancelPopup(advancedPopup) end;advancedPopup:Destroy();advancedPopup=nil
  if advancedShield then advancedShield:Destroy();advancedShield=nil end
  updateModal()
 end
 closePopup=function()
  if not popup and not shield then return end
  if popup then if r.menuMotion then r.menuMotion.cancelPopup(popup) end;popup:Destroy();popup=nil end
  if shield then shield:Destroy();shield=nil end
  updateModal()
 end
 local function cancelDrag()
  if dragState then local d=dragState;dragState=nil;d.cancel() end
 end
 local function selectCategory(name)
  closePopup();cancelDrag();closeAdvanced();activeCategory=name
  if name~="Inventory" and Root.bundleInspectorPanel then Root.bundleInspectorPanel.Visible=false;Root.bundleInspectorOwner=nil end
  for k,v in pairs(pages) do v.Visible=k==name end
  for k,b in pairs(categoryButtons) do
   b.BackgroundColor3=k==name and palette.selection or palette.card
   b.BackgroundTransparency=k==name and 0 or 1
   b.TextColor3=k==name and palette.ink or palette.muted
  end
  if categoryTitle then categoryTitle:SetAttribute("NLUI_TextKey",name);categoryTitle.Text=NLUI.Translate(r.locale or "ENG",name) end
  if onCategory then onCategory(name) end
 end
 for i,name in ipairs(categories) do
  local sc=mk("ScrollingFrame",{Name=name,Position=UDim2.fromOffset(0,40),Size=UDim2.fromOffset(804,580),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.fromOffset(0,0),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,ScrollBarImageColor3=palette.muted,Visible=false,ClipsDescendants=true},parent)
  pages[name]=sc
  Root:Give(sc:GetPropertyChangedSignal("CanvasPosition"):Connect(closePopup))
 end
 categoryTitle=text(parent,8,4,560,29,activeCategory,14,palette.ink)
 statusLabel=text(parent,12,620,780,17,"",10,palette.muted)
 local card,currentPage,currentGroup
 local groupsByPage={}
 local profileFields={}
 -- Navigation is presentation only. Preserve the pre-Inventory persistence namespace.
 function Root.profilePage() return currentPage.Name=="Inventory" and "Character" or currentPage.Name end
 function Root.profileLabel(label)
  if currentPage.Name=="Inventory" then
   label=label:gsub("^Inventory Changer · Skin", "Skin Changer")
   label=label:gsub("^Inventory Changer · Accessories", "Accessory Changer")
   label=label:gsub("^Inventory Changer · Clothing", "Clothing Changer")
  end
  return (label:gsub("^Chams", "Own equipment tint"))
 end
 local function remember(label,get,apply,isToggle)
  local key=Root.profilePage().."/"..Root.profileLabel(label)
  profileFields[#profileFields+1]={key=key,get=get,apply=apply,toggle=isToggle==true}
 end
 local function openAdvanced(g,anchor,rows,title)
  closePopup();cancelDrag();closeAdvanced()
  local scale=parent.AbsoluteSize.X/812;if scale<=0 then return end
  local h=math.min(44+#rows*36,540)
  popupLayer.Visible=true
  local skinSettings=title=="Inventory Changer · Skin settings"
  -- Close on a genuine outside click, not on unused space in either panel.
  advancedShield=overlayButton(1,function(input)
   if skinSettings and input and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then
    -- Compare in the same GUI coordinate system as the shield. The engine's
    -- AbsolutePosition excludes the top inset on normal ScreenGuis.
    local x,y=input.Position.X,input.Position.Y
    if not hostGui.IgnoreGuiInset then local inset=game:GetService("GuiService"):GetGuiInset();x=x-inset.X;y=y-inset.Y end
    if NLUI.PointInWindow(advancedPopup,x,y) or NLUI.PointInWindow(Root.bundleInspectorPanel,x,y) then return end
   end
   closePopup();cancelDrag();closeAdvanced()
  end)
  advancedPopup=mk("Frame",{Name="VisualOptions",Position=r.menuPopupPosition(anchor,popupLayer,392,h,scale,false),Size=UDim2.fromOffset(392,h),BackgroundColor3=palette.card,BorderSizePixel=0,ZIndex=2,Active=true},popupLayer)
  advancedPopup:SetAttribute("NLUI_SkinSettings",skinSettings)
  mk("UIScale",{Scale=scale},advancedPopup)
  round(advancedPopup,8);mk("UIStroke",{Color=palette.line,Thickness=1},advancedPopup)
  text(advancedPopup,12,0,330,36,title,14,palette.ink)
  local close=button(advancedPopup,354,7,28,24,"×",function() closePopup();cancelDrag();closeAdvanced() end);close.ZIndex=2
  local body=mk("ScrollingFrame",{Position=UDim2.fromOffset(4,38),Size=UDim2.fromOffset(384,h-44),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.fromOffset(0,#rows*36),Active=true,ScrollBarThickness=#rows*36>h-44 and 3 or 0,ScrollingDirection=Enum.ScrollingDirection.Y},advancedPopup)
  advancedRows={}
  for i,entry in ipairs(rows) do
   advancedRows[#advancedRows+1]={frame=entry.frame,home=g.surface,position=entry.frame.Position}
   entry.frame.Parent=body;entry.frame.Position=UDim2.fromOffset(0,(i-1)*36);entry.frame.Visible=true;entry.line.Visible=i>1
  end
  if r.menuMotion then r.menuMotion.enterPopup(advancedPopup) end
  updateModal()
 end
 local owners={
  ["Effect primary"]="Particle aura",["Effect secondary"]="Particle aura",
  ["Cape custom color"]="Cape",["Grade tint mode"]="Color grade",
  ["Weapon custom color"]="Chams",["Pickaxe custom color"]="Chams",["Other custom color"]="Chams",
  ["Crypto aura style"]="Orbital aura",["Aura coin theme"]="Orbital aura",["Crypto aura color"]="Orbital aura",["Aura coin size"]="Orbital aura",["Crypto radius"]="Orbital aura",["Crypto orbit speed"]="Orbital aura",
  ["Trail style"]="Torso trail",["Trail coin theme"]="Torso trail",["Trail connector"]="Torso trail",["Crypto trail color"]="Torso trail",["Trail coin size"]="Torso trail",["Coin spacing"]="Torso trail",
  ["Shared material"]="Chams",
  ["Material mode"]="Chams",
  ["Equipment color"]="Chams",
  ["Fill transparency (%)"]="Chams",
  ["Outline transparency (%)"]="Chams",
  ["Weapon color"]="Chams",
  ["Weapon material"]="Chams",
  ["Weapon textures"]="Chams",
  ["Weapon glow (%)"]="Chams",
  ["Weapon reflection (%)"]="Chams",
  ["Pickaxe color"]="Chams",
  ["Pickaxe material"]="Chams",
  ["Pickaxe textures"]="Chams",
  ["Pickaxe glow (%)"]="Chams",
  ["Pickaxe reflection (%)"]="Chams",
  ["Other color"]="Chams",
  ["Other material"]="Chams",
  ["Other textures"]="Chams",
  ["Other glow (%)"]="Chams",
  ["Other reflection (%)"]="Chams",
["Exposure amount"]="Exposure",["Bloom intensity"]="Bloom",["Vignette intensity"]="Vignette",["Contrast amount"]="Local contrast",["Depth blur"]="Depth of field",
  ["Snow density"]="Snow",["Rain density"]="Rain",["Firefly color"]="Fireflies",["Firefly size (%)"]="Fireflies",
  ["Fog color"]="Fog",["Fog power"]="Fog",["Firefly height"]="Fireflies",
  ["Nightmode tint"]="Nightmode",["Nightmode brightness"]="Nightmode",["Nightmode saturation"]="Nightmode",
  ["Fullbright tint"]="Fullbright",["Fullbright brightness"]="Fullbright",["Fullbright contrast"]="Fullbright",["Aura intensity"]="Particle aura",["Orbit count"]="Orbital aura",
  ["Hat size (%)"]="Glowing hat",["Hat height (0.1 stud)"]="Glowing hat",["Cape color"]="Cape",["Cape material"]="Cape",
  ["Wave interval (0.1 s)"]="Walk waves",["Wave range (studs)"]="Walk waves",
  ["Death sound type"]="Death sound",["Death volume (%)"]="Death sound",["Death sound"]="Death sound",
  ["Tint"]="Color grade",["Bloom power"]="Cinematic glow",["Speed blur"]="Cinematic glow",
  ["FOV"]="Custom FOV",["Bounce power"]="Camera bounce",["X (0.1 stud)"]="Camera offset",["Y (0.1 stud)"]="Camera offset",["Z (0.1 stud)"]="Camera offset",
  ["Stretch factor"]="Stretch resolution",["Third person distance"]="Third person",["Third person FOV"]="Third person",
  ["Crosshair size (%)"]="Crosshair",["Square size (%)"]="Crosshair square",["Square alpha (%)"]="Crosshair square"
 }
 local function reflow(page)
  local heights={0,0}
  for _,g in ipairs(groupsByPage[page] or {}) do
   local x=8+(g.col-1)*396;local top=heights[g.col]
   g.heading.Position=UDim2.fromOffset(x+8,top)
   local basics,byLabel,assignments={},{},{}
   for _,entry in ipairs(g.rows) do if not entry.advanced then basics[#basics+1]=entry;byLabel[entry.label]=entry end end
   for _,entry in ipairs(g.rows) do
    if entry.advanced and #basics>0 then
     local owner=byLabel[owners[entry.label]] or basics[1]
     assignments[owner]=assignments[owner] or {};table.insert(assignments[owner],entry);entry.owner=owner
    end
   end
   if byLabel["Torso trail"] and byLabel["Feet trail"] then assignments[byLabel["Feet trail"]]=assignments[byLabel["Torso trail"]] end
   local y=4
   for _,entry in ipairs(g.rows) do
    local show=not entry.advanced or #basics==0
    entry.frame.Visible=show
    if show then
     entry.frame.Position=UDim2.fromOffset(0,y);entry.line.Visible=y>4;y=y+36
     local list=assignments[entry]
     if list and not entry.options then
      local opts=list;local label=entry.label
      if g.heading:GetAttribute("NLUI_TextKey")=="TRAILS" or g.heading.Text=="TRAILS" then label="Trails" end
      entry.advancedRows=opts;entry.optionsTitle=label.." settings"
      entry.options=button(entry.frame,entry.kind=="toggle" and 300 or 193,4,28,28,"...",function() openAdvanced(g,entry.options,opts,label.." settings") end)
      entry.options.BackgroundTransparency=1;entry.options.TextSize=13;entry.options.ZIndex=3
     end
    end
   end
   g.surface.Position=UDim2.fromOffset(x,top+23);g.surface.Size=UDim2.fromOffset(384,y+5)
   heights[g.col]=top+23+y+5+13
  end
  local h=math.max(heights[1],heights[2]);page.CanvasSize=UDim2.fromOffset(0,h)
  page.ScrollingEnabled=h>580;page.ScrollBarThickness=h>580 and 3 or 0
 end
 local function category(name) currentPage=pages[name];groupsByPage[currentPage]={} end
 local function group(name,c)
  local p=currentPage
  local g={col=c,rows={},expanded=false}
  g.surface=mk("Frame",{Size=UDim2.fromOffset(384,8),BackgroundColor3=palette.card,BackgroundTransparency=0,BorderSizePixel=0,ClipsDescendants=true},p)
  round(g.surface,8)
  g.heading=text(p,0,0,310,20,string.upper(name),11, palette.section or palette.muted)
  mk("UIStroke",{Color=palette.line,Thickness=1,Transparency=.55},g.surface)
  groupsByPage[p][#groupsByPage[p]+1]=g;currentGroup=g
 end
 function Root.itemDisplayLabel(label)
  if type(label)=="string" and label:match("^Other ") then return (label:gsub("^Other ","Item ")) end
  return label
 end
 local function row(label,advanced)
  local g=currentGroup
  card=mk("Frame",{Size=UDim2.fromOffset(384,36),BackgroundTransparency=1,BorderSizePixel=0},g.surface)
  local line=mk("Frame",{Position=UDim2.fromOffset(11,0),Size=UDim2.fromOffset(362,1),BackgroundColor3=palette.line,BackgroundTransparency=.5,BorderSizePixel=0},card)
  local caption=text(card,12,0,171,36,Root.itemDisplayLabel(label),13,palette.ink);NLUI.ApplyTextStyle(caption,palette,"setting")
  g.rows[#g.rows+1]={frame=card,line=line,advanced=advanced==true,caption=caption,label=label}
  return 3
 end
 local function finish() end
 local function endCategory() reflow(currentPage) end
 Root.hotkeys={};Root.hotkeyButtons={};Root.hotkeyCapture=nil
 Root.hotkeyActions={};Root.hotkeyValues={};Root.hotkeyModes={};Root.hotkeyVisible={};Root.hotkeyLabels={};Root.hotkeyHeld={};Root.hotkeyDown={};Root.hotkeyWidgetEnabled=false;Root.hotkeyActivated={};Root.hotkeyCascade=nil
 -- Hold is available for independent cosmetic effects and the runtime Start/Stop state. Persisted value settings and cycle/one-shot actions remain Toggle.
 Root.holdAllowed={Aura=true,OrbitAura=true,GlowHat=true,Cape=true,FootTrails=true,WalkWaves=true,Snow=true,Rain=true,Fireflies=true,Exposure=true,Bloom=true,Vignette=true,LocalContrast=true,DepthBlur=true,Watermark=true,ToolTint=true}
 function Root.hotkeyAllowed(key,restoring)
  if (not restoring and r.menuKeyReserved and r.menuKeyReserved(key)) or key==Enum.KeyCode.Unknown or key==Enum.KeyCode.RightShift or key==Enum.KeyCode.Insert or key==Enum.KeyCode.Escape or key==Enum.KeyCode.Tab then return false end
  return key.Name:match("^F%d+$")~=nil or key.Name:match("^[A-Z]$")~=nil or key.Name:match("^Keypad")~=nil or key.Name=="LeftAlt" or key.Name=="RightAlt" or key.Name=="LeftControl" or key.Name=="RightControl" or key.Name=="LeftShift" or ({Zero=true,One=true,Two=true,Three=true,Four=true,Five=true,Six=true,Seven=true,Eight=true,Nine=true})[key.Name]==true
 end
 function Root.hotkeyCanHold(id)
  local a=Root.hotkeyActions[id]
  return a and (a.holdSafe==true and (a.state~=nil or a.get~=nil)) or (not a and Root.holdAllowed[id]==true)
 end
 function Root.hotkeyState(id)
  local a=Root.hotkeyActions[id]
  if a then
   if a.state then local ok,v=pcall(a.state);return ok and v==true end
   if a.get then local ok,v=pcall(a.get);return ok and v==Root.hotkeyValues[id] end
   return false
  end
  return IsEnabled(id)==true
 end
 function Root.hotkeyModeName(id)
  return Root.hotkeyModes[id]==2 and Root.hotkeyCanHold(id) and "Hold" or "Toggle"
 end
 function Root.hotkeyActive(id)
  local mark=Root.hotkeyActivated[id];if not mark then return false end
  if mark.untilTime then
   if os.clock()<mark.untilTime then return true end
  elseif Root.hotkeyState(id) then return true end
  Root.hotkeyActivated[id]=nil;return false
 end
 function Root.hotkeyEntries(visibleOnly)
  local rows={}
  for id,key in pairs(Root.hotkeys) do
   if not visibleOnly or (Root.hotkeyActive(id) and Root.hotkeyVisible[id]~=false) then rows[#rows+1]={id=id,key=key,label=Root.hotkeyLabels[id] or id,mode=Root.hotkeyModeName(id)} end
  end
  table.sort(rows,function(a,b) return a.label<b.label end);return rows
 end
 function Root.hotkeyRelease(id)
  local held=Root.hotkeyHeld[id];if not held then return end
  Root.hotkeyHeld[id]=nil;Root.hotkeyActivated[id]=nil
  local a=Root.hotkeyActions[id]
  if a then
   if a.state then local ok,v=pcall(a.state);if ok and v==true and held.previous==false then pcall(a.invoke) end
   elseif a.get then local ok,v=pcall(a.get);if ok and v==held.applied and v~=held.previous then pcall(a.invoke,held.previous) end end
  elseif IsEnabled(id)==true and held.previous==false then set(id,false) end
  if Root.hotkeyWidgetPaint then Root.hotkeyWidgetPaint() end
 end
 function Root.hotkeyReleaseAll()
  local ids={};for id in pairs(Root.hotkeyHeld) do ids[#ids+1]=id end
  for _,id in ipairs(ids) do Root.hotkeyRelease(id) end
  table.clear(Root.hotkeyDown)
 end
 function Root.hotkeyPaint()
  for id,btn in pairs(Root.hotkeyButtons) do
   local key=Root.hotkeys[id];if btn and btn.Parent then btn:SetAttribute("HotkeyName",key and key.Name or "") end
  end
  if Root.hotkeyWidgetPaint then Root.hotkeyWidgetPaint() end
 end
 function Root.hotkeyClear(id)
  Root.hotkeyRelease(id);Root.hotkeys[id]=nil;Root.hotkeyActivated[id]=nil;Root.hotkeyPaint()
 end
 function Root.hotkeyPopup(anchor,width,height)
  closePopup();cancelDrag()
  if not anchor or not anchor.Parent then return nil end
  local scale=parent.AbsoluteSize.X/812
  if anchor.Size.X.Scale==0 and anchor.Size.X.Offset>0 and anchor.AbsoluteSize.X>0 then
   scale=anchor.AbsoluteSize.X/anchor.Size.X.Offset
  end
  if scale<=0 then scale=1 end
  popupLayer.Visible=true
  -- The shield closes only on a new outside press, not on a release over the popup.
  shield=mk("Frame",{Name="HotkeyOutsideInput",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3,Active=true},popupLayer)
  shield.InputBegan:Connect(function(input)
   local kind=input.UserInputType
   if kind~=Enum.UserInputType.MouseButton1 and kind~=Enum.UserInputType.MouseButton2 and kind~=Enum.UserInputType.Touch then return end
   if popup then
    local p,a=popup.AbsolutePosition,popup.AbsoluteSize;local at=input.Position
    if at.X>=p.X and at.X<=p.X+a.X and at.Y>=p.Y and at.Y<=p.Y+a.Y then return end
    local child=Root.hotkeyCascade
    if child and child.Parent then local q,z=child.AbsolutePosition,child.AbsoluteSize;if at.X>=q.X and at.X<=q.X+z.X and at.Y>=q.Y and at.Y<=q.Y+z.Y then return end end
   end
   closePopup()
  end)
  popup=mk("Frame",{Position=r.menuPopupPosition(anchor,popupLayer,width,height,scale,false),Size=UDim2.fromOffset(width,height),BackgroundColor3=palette.card,BackgroundTransparency=.04,BorderSizePixel=0,ZIndex=4,Active=true},popupLayer)
  mk("UIScale",{Scale=scale},popup);round(popup,10);mk("UIStroke",{Color=palette.line,Transparency=.80},popup);popup.ClipsDescendants=false;Root.hotkeyCascade=nil;updateModal()
  return popup
 end
 function Root.hotkeyFont(obj,weight)
  obj.TextStrokeTransparency=1
  obj.TextScaled=false
  NLUI.ApplyTextStyle(obj,palette,weight and "setting" or "body")
  return obj
 end
 function Root.hotkeyIcon(p,x,y,kind,color,z,size)
  local asset=NLUI._popupIconAsset(kind)
  local n=size or 16
  local icon=mk("ImageLabel",{Name="BindIcon",Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(n,n),BackgroundTransparency=1,BorderSizePixel=0,Active=false,ZIndex=z,Image=asset or "",ImageColor3=color,ScaleType=Enum.ScaleType.Fit},p)
  return icon
 end
 function Root.hotkeyItem(p,y,caption,fn,w)
  local b;b=button(p,6,y,w-12,27,caption,function() fn(b) end);Root.hotkeyFont(b,true);b.TextSize=14;b.TextTruncate=Enum.TextTruncate.AtEnd;b.ZIndex=21;b.BackgroundTransparency=1;b.TextXAlignment=Enum.TextXAlignment.Left
  mk("UIPadding",{PaddingLeft=UDim.new(0,9)},b);return b
 end
 function Root.hotkeyBegin(anchor,id,label)
  local p=Root.hotkeyPopup(anchor,252,146);if not p then report("Cannot open key capture");return end
  local title=Root.hotkeyFont(text(p,12,7,228,26,label,14,palette.ink),true);title.ZIndex=21
  local prompt=Root.hotkeyFont(text(p,12,34,228,29,"Press a key",16,palette.ink),true);prompt.ZIndex=21
  local feedback=Root.hotkeyFont(text(p,12,66,228,35,"Esc cancels · waiting for input",13,palette.muted));feedback.ZIndex=21;feedback.TextWrapped=true;feedback.TextTruncate=Enum.TextTruncate.None
  local capture={id=id,popup=p,prompt=prompt,feedback=feedback,anchor=anchor,label=label}
  capture.done=Root.hotkeyItem(p,110,"Cancel",function() closePopup() end,252)
  p.Destroying:Connect(function() if Root.hotkeyCapture==capture then Root.hotkeyCapture=nil end end)
  local focused=UserInputService:GetFocusedTextBox();if focused then focused:ReleaseFocus() end
  Root.hotkeyCapture=capture
  report("Press a key: "..label)
 end
 function Root.hotkeyCascadePanel(base,w,h)
  if not base or not base.Parent then return nil end
  if Root.hotkeyCascade and Root.hotkeyCascade.Parent then Root.hotkeyCascade:Destroy() end
  local scale=base:FindFirstChildOfClass("UIScale").Scale
  local bw=base.Size.X.Offset;local host=popupLayer.AbsoluteSize
  local pos=base.AbsolutePosition-popupLayer.AbsolutePosition
  local gap=6
  if host.X<(bw+w+gap)*scale+8 or host.Y<h*scale+8 then return nil end
  local right=pos.X+(bw+gap+w)*scale<=host.X-4
  if not right and pos.X-(w+gap)*scale<4 then
   pos=Vector2.new(math.max(4,host.X-(bw+gap+w)*scale-4),pos.Y);right=true
  end
  local y=math.clamp(pos.Y,4,math.max(4,host.Y-math.max(h,base.Size.Y.Offset)*scale-4))
  base.Position=UDim2.fromOffset(pos.X,y)
  local panel=mk("Frame",{Name="HotkeyDetails",Position=UDim2.fromOffset(right and bw+gap or -w-gap,0),Size=UDim2.fromOffset(w,h),BackgroundColor3=palette.card,BackgroundTransparency=.04,BorderSizePixel=0,ZIndex=5,Active=true},base)
  round(panel,10);mk("UIStroke",{Color=palette.line,Transparency=.80},panel);Root.hotkeyCascade=panel
  return panel
 end
 function Root.hotkeyDecorRow(p,y,w,glyph,caption,fn,right,danger,arrow)
  local b=button(p,5,y,w-10,27,"",fn);b.ZIndex=21;b.BackgroundColor3=palette.selection;b.BackgroundTransparency=1;b.AutoButtonColor=false
  local ink=danger and palette.danger or palette.muted
  Root.hotkeyIcon(b,8,6,glyph,ink,22,15)
  local title=Root.hotkeyFont(text(b,30,0,w-42-(right and 76 or arrow and 18 or 0),27,caption,13,danger and palette.danger or palette.ink));title.ZIndex=22
  local val
  if right then
   val=Root.hotkeyFont(text(b,w-86,3,70,21,right,12,palette.ink));val.ZIndex=22;val.TextXAlignment=Enum.TextXAlignment.Center
   val.BackgroundColor3=palette.field;val.BackgroundTransparency=.20;round(val,5)
  elseif arrow then Root.hotkeyIcon(b,w-30,7,"chevron",palette.muted,22,12) end
  b.MouseEnter:Connect(function() b.BackgroundTransparency=.25 end);b.MouseLeave:Connect(function() b.BackgroundTransparency=1 end)
  return b,val,title
 end
 function Root.hotkeyDetail(anchor,id,label,base)
  local w=224;local action=Root.hotkeyActions[id];local hasValue=action and action.get;local h=hasValue and 184 or 155
  local p=base and Root.hotkeyCascadePanel(base,w,h) or nil
  local cascade=p~=nil
  if not p then p=Root.hotkeyPopup(anchor,w,h+28) end
  if not p then return end
  local key=Root.hotkeys[id]
  Root.hotkeyDecorRow(p,5,w,"keyboard","Key",function() Root.hotkeyBegin(anchor,id,label) end,key and key.Name or "Unbound")
  local modeLabel
  local _,mode=Root.hotkeyDecorRow(p,34,w,"mode","Mode",function()
   if not Root.hotkeyCanHold(id) then report("Toggle only: action is not reversible");return end
   Root.hotkeyRelease(id);Root.hotkeyModes[id]=Root.hotkeyModes[id]==2 and 1 or 2;modeLabel.Text=Root.hotkeyModeName(id);local caption=Root.hotkeyModeCaption;if cascade and caption and caption.Parent and key then caption.Text=Root.hotkeyModeName(id)..' "'..key.Name..'"' end;Root.hotkeyPaint()
  end,Root.hotkeyModeName(id))
  modeLabel=mode;mode.TextColor3=palette.ink
  local title=Root.hotkeyFont(text(p,35,63,w-47,26,label,13,palette.muted));title.ZIndex=22
  Root.hotkeyIcon(p,13,69,"link",palette.muted,22,15)
  local y=90
  if hasValue then
   local valueLabel
   local _,v=Root.hotkeyDecorRow(p,y,w,"list","Value",function()
    local ok,value=pcall(action.get);if not ok or action.valid and not action.valid(value) then report("Current value unavailable");return end
    Root.hotkeyValues[id]=value;Root.hotkeyActivated[id]=nil;valueLabel.Text=tostring(value);Root.hotkeyPaint()
   end,tostring(Root.hotkeyValues[id]));valueLabel=v;y=y+29
  end
  local track,knob
  local function paintVisible()
   local on=Root.hotkeyVisible[id]~=false
   track.BackgroundColor3=on and palette.trackOn or palette.trackOff
   knob.BackgroundColor3=on and palette.knobOn or palette.knobOff
   knob.Position=UDim2.fromOffset(on and 20 or 2,2)
  end
  local visibleRow=Root.hotkeyDecorRow(p,y,w,"eye","Visible",function()
   Root.hotkeyVisible[id]=Root.hotkeyVisible[id]==false;paintVisible();Root.hotkeyPaint()
  end)
  track=mk("Frame",{Position=UDim2.new(1,-49,0.5,-9),Size=UDim2.fromOffset(36,18),BorderSizePixel=0,ZIndex=22,Active=false},visibleRow);round(track,9)
  knob=mk("Frame",{Size=UDim2.fromOffset(14,14),BorderSizePixel=0,ZIndex=23,Active=false},track);round(knob,7);paintVisible()
  mk("Frame",{Position=UDim2.fromOffset(15,y+29),Size=UDim2.fromOffset(w-30,1),BackgroundColor3=palette.line,BackgroundTransparency=.5,BorderSizePixel=0,ZIndex=22},p)
  Root.hotkeyDecorRow(p,y+32,w,"trash","Delete",function() closePopup();Root.hotkeyClear(id) end,nil,true)
  if not cascade then Root.hotkeyItem(p,y+59,"Back",function() Root.hotkeyMenu(anchor,id,label) end,w) end
 end
 function Root.hotkeyList(anchor)
  local w=250;local entries=Root.hotkeyEntries(false);local h=math.min(8,#entries)*30+48
  local p=Root.hotkeyPopup(anchor,w,math.max(84,h));if not p then return end
  local heading=Root.hotkeyFont(text(p,14,4,w-28,26,"All hotkeys",15,palette.ink),true);heading.ZIndex=21
  local sc=mk("ScrollingFrame",{Position=UDim2.fromOffset(6,35),Size=UDim2.fromOffset(w-12,math.max(36,h-40)),CanvasSize=UDim2.fromOffset(0,#entries*30),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,ZIndex=20},p)
  if #entries==0 then local msg=Root.hotkeyFont(text(sc,8,0,w-30,32,"Right-click a control to bind it.",13,palette.muted));msg.ZIndex=21 end
  for i,entry in ipairs(entries) do
   local id,label=entry.id,entry.label
   Root.hotkeyItem(sc,(i-1)*30,label.."  ·  "..entry.key.Name.."  ›",function() Root.hotkeyDetail(anchor,id,label) end,w-12)
  end
 end
 function Root.hotkeyMenu(anchor,id,label)
  local key=Root.hotkeys[id];local w=170;local p=Root.hotkeyPopup(anchor,w,key and 124 or 95);if not p then return end
  local y=5
  if key then local _,_,caption=Root.hotkeyDecorRow(p,y,w,"press",Root.hotkeyModeName(id)..' "'..key.Name..'"',function() Root.hotkeyDetail(anchor,id,label,p) end,nil,false,true);Root.hotkeyModeCaption=caption;y=y+29 else Root.hotkeyModeCaption=nil end
  Root.hotkeyDecorRow(p,y,w,"list","All Hotkeys",function() Root.hotkeyList(anchor) end,nil,false,true);y=y+29
  Root.hotkeyDecorRow(p,y,w,"plus",key and "Rebind Hotkey" or "New Hotkey",function() Root.hotkeyBegin(anchor,id,label) end);y=y+29
  Root.hotkeyDecorRow(p,y,w,"reset","Reset",function() closePopup();Root.hotkeyClear(id);Root.hotkeyModes[id]=1;Root.hotkeyVisible[id]=true;Root.hotkeyPaint() end,nil,true)
 end
 Root:Give(UserInputService.InputBegan:Connect(function(input,processed)
  if closed or input.UserInputType~=Enum.UserInputType.Keyboard or r.menuKeyCapture then return end
  local key=input.KeyCode;local capture=Root.hotkeyCapture
  if capture then
   if not capture.popup.Parent then Root.hotkeyCapture=nil;return end
   if key==Enum.KeyCode.Escape then closePopup();report("Hotkey cancelled");return end
   local function reject(message)
    capture.feedback.Text=message;capture.feedback.TextColor3=palette.danger;report(message)
   end
   if not Root.hotkeyAllowed(key) then reject("Key unavailable. Try another key.");return end
   for other,code in pairs(Root.hotkeys) do
    if other~=capture.id and code==key then reject("Already bound: "..(Root.hotkeyLabels[other] or other));return end
   end
   local action=Root.hotkeyActions[capture.id];local value
   if action and action.get then
    local ok,result=pcall(action.get)
    if not ok or (action.valid and not action.valid(result)) then reject("Current value unavailable");return end
    value=result
   end
   Root.hotkeyRelease(capture.id);Root.hotkeyActivated[capture.id]=nil;Root.hotkeys[capture.id]=key
   if action and action.get then Root.hotkeyValues[capture.id]=value end
   Root.hotkeyDown[key]=true;Root.hotkeyCapture=nil
   capture.prompt.Text="Assigned: "..key.Name;capture.feedback.Text="Assigned · save preset to keep it";capture.feedback.TextColor3=palette.ink
   capture.done.Text="Done"
   Root.hotkeyPaint();report("Hotkey: "..key.Name);return
  end
  if UserInputService:GetFocusedTextBox() then return end
  if processed or Root.hotkeyDown[key] or (r.menuKeyReserved and r.menuKeyReserved(key)) then return end
  for id,code in pairs(Root.hotkeys) do if key==code then
   Root.hotkeyDown[key]=true
   local action=Root.hotkeyActions[id]
   local hold=Root.hotkeyModeName(id)=="Hold"
   local ok,result=pcall(function()
    if action then
     if hold and action.state then
      local previous=action.state();Root.hotkeyHeld[id]={previous=previous,key=key};if not previous then action.invoke() end
     elseif hold and action.get then
      local previous=action.get();local applied=Root.hotkeyValues[id]
      Root.hotkeyHeld[id]={previous=previous,applied=applied,key=key};action.invoke(applied)
     else return action.invoke(Root.hotkeyValues[id])~=false end
     return true
    elseif hold then
     local previous=IsEnabled(id);Root.hotkeyHeld[id]={previous=previous,key=key};return set(id,true)
    else local done=set(id,not IsEnabled(id));if done and id=="TargetRigs" then targetRestart() end;return done end
   end)
   if not ok or result==false then Root.hotkeyRelease(id);Root.hotkeyActivated[id]=nil;report("Hotkey unavailable: "..tostring(result))
   elseif action and not action.state and not action.get then
    local mark={untilTime=os.clock()+1.5};Root.hotkeyActivated[id]=mark
    task.delay(1.5,function() if not closed and Root.hotkeyActivated[id]==mark then Root.hotkeyActivated[id]=nil;Root.hotkeyPaint() end end)
   elseif Root.hotkeyState(id) then Root.hotkeyActivated[id]={}
   else Root.hotkeyActivated[id]=nil end
   Root.hotkeyPaint();break
  end end
 end))
 Root:Give(UserInputService.InputEnded:Connect(function(input)
  local key=input.KeyCode;Root.hotkeyDown[key]=nil
  for id,held in pairs(Root.hotkeyHeld) do if held.key==key then Root.hotkeyRelease(id) end end
 end))
 Root:Give(UserInputService.WindowFocusReleased:Connect(function() if Root.hotkeyCapture then closePopup() end;Root.hotkeyReleaseAll() end))
 -- Register a value or button using the same key capture, visibility and profile storage.
 function Root.registerAction(anchor,id,label,get,invoke,valid,profileKey,state)
  if Root.hotkeyActions[id] then return end
  Root.hotkeyActions[id]={get=get,invoke=invoke,valid=valid,state=state,holdSafe=state~=nil};Root.hotkeyButtons[id]=anchor;Root.hotkeyLabels[id]=Root.itemDisplayLabel(label)
  if get then Root.hotkeyValues[id]=get() end
  local function field(suffix,read,write)
   if profileKey then profileFields[#profileFields+1]={key=profileKey..suffix,get=read,apply=write,toggle=false}
   else remember(label..suffix,read,write) end
  end
  field(" hotkey",function() return Root.hotkeys[id] and Root.hotkeys[id].Value or 0 end,function(v)
   if v==0 then Root.hotkeyClear(id);return end
   for _,code in ipairs(Enum.KeyCode:GetEnumItems()) do if code.Value==v and Root.hotkeyAllowed(code,true) then Root.hotkeys[id]=code;Root.hotkeyPaint();return end end
   error("Invalid hotkey: "..label)
  end)
  field(" hotkey mode",function() return Root.hotkeyModes[id] or 1 end,function(v) assert(v==1 or v==2 and Root.hotkeyCanHold(id),"Invalid mode");Root.hotkeyRelease(id);Root.hotkeyModes[id]=v;Root.hotkeyPaint() end)
  field(" hotkey visible",function() return Root.hotkeyVisible[id]~=false end,function(v) assert(type(v)=="boolean");Root.hotkeyVisible[id]=v;Root.hotkeyPaint() end)
  if get then field(" hotkey value",function() return Root.hotkeyValues[id] end,function(v) assert(valid and valid(v),"Invalid bound value");Root.hotkeyValues[id]=v end) end
  if not profileKey then anchor.MouseButton2Click:Connect(function() Root.hotkeyMenu(anchor,id,Root.itemDisplayLabel(label)) end) end
 end
 local function toggle(label,id)
  if options.hiddenFeatures and options.hiddenFeatures[id] then return end
  local yy=row(label);currentGroup.rows[#currentGroup.rows].kind="toggle";currentGroup.rows[#currentGroup.rows].caption.Size=UDim2.fromOffset(280,36);local b
  b=button(card,336,9,36,18,"",function() Root.hotkeyRelease(id);set(id,not IsEnabled(id));if id=="TargetRigs" then targetRestart() end end)
  if id~="Potato" then
  Root.hotkeyButtons[id]=b;Root.hotkeyLabels[id]=label
  b.MouseButton2Click:Connect(function() Root.hotkeyMenu(b,id,label) end)
  remember(label.." hotkey",function() return Root.hotkeys[id] and Root.hotkeys[id].Value or 0 end,function(value)
   if value==0 then Root.hotkeyClear(id);return end
   for _,code in ipairs(Enum.KeyCode:GetEnumItems()) do if code.Value==value and Root.hotkeyAllowed(code,true) then Root.hotkeys[id]=code;Root.hotkeyPaint();return end end
   error("Invalid hotkey: "..label)
  end)
  remember(label.." hotkey mode",function() return Root.hotkeyModes[id] or 1 end,function(v) if v~=1 and (v~=2 or not Root.holdAllowed[id]) then error("Invalid hotkey mode") end;Root.hotkeyRelease(id);Root.hotkeyModes[id]=v;Root.hotkeyPaint() end)
  remember(label.." hotkey visible",function() return Root.hotkeyVisible[id]~=false end,function(v) if type(v)~="boolean" then error("Invalid visibility") end;Root.hotkeyVisible[id]=v;Root.hotkeyPaint() end)
  end -- Potato has no persisted hotkey or setting.
  local knob=mk("Frame",{Size=UDim2.fromOffset(14,14),Position=UDim2.fromOffset(2,2),BackgroundColor3=palette.ink,BorderSizePixel=0},b);round(knob,7);b:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(1,0)
  b.AutoButtonColor=false;b.BackgroundTransparency=0
  local previous,previousColor,previousKnob
  local function paint()
   local on=IsEnabled(id)
   local color=on and palette.trackOn or palette.trackOff;local pos=UDim2.fromOffset(on and 20 or 2,2)
   local knobColor=on and palette.knobOn or palette.knobOff
   if previous==on and previousColor==color and previousKnob==knobColor then return end
   local themeOnly=previous==on
   b:SetAttribute("NLUI_BackgroundRole",on and "trackOn" or "trackOff")
   knob:SetAttribute("NLUI_BackgroundRole",on and "knobOn" or "knobOff")
   knob.BackgroundColor3=knobColor
   if r.menuMotion then
    r.menuMotion.to(b,.14,{BackgroundColor3=color},previous==nil or themeOnly)
    r.menuMotion.to(knob,.14,{Position=pos},previous==nil)
   else b.BackgroundColor3=color;knob.Position=pos end
   previous=on;previousColor=color;previousKnob=knobColor
  end
  refreshers[#refreshers+1]=paint;paint()
  Root.themeTogglePaints=Root.themeTogglePaints or {};Root.themeTogglePaints[#Root.themeTogglePaints+1]=paint
  if id=="Potato" then return end
  remember(label,function() local held=Root.hotkeyHeld[id];if held then return held.previous end;return IsEnabled(id) end,function(v)
   if type(v)~="boolean" then error("Invalid toggle: "..label) end
   if v~=IsEnabled(id) then
    if not set(id,v) then error("Toggle unavailable: "..label) end
    if id=="TargetRigs" then targetRestart() end
   end
  end,true)
 end
 local function cycle(label,options,get,apply)
  local primary=label=="Time of day" or label=="Fog" or label=="Color grade" or label=="Weather mode" or label=="Density" or label=="Watermark X" or label=="Watermark Y" or label=="Watermark scale"
  local yy=row(label,not primary);local b
  local valueLabel
  local function paint() local value=tostring(options[get()] or options[1]);valueLabel:SetAttribute("NLUI_TextKey",value);valueLabel.Text=NLUI.Translate(r.locale or "ENG",value) end
  b=button(card,222,yy+4,150,22,"",function()
   local wasOpen=popup and popup:GetAttribute("Owner")==label
   closePopup();cancelDrag();if wasOpen then return end
   local scale=parent.AbsoluteSize.X/812
   if scale<=0 then return end
   local h=math.min(#options,5)*26+8
   popupLayer.Visible=true
   shield=overlayButton(3,closePopup)
   popup=mk("ScrollingFrame",{Position=r.menuPopupPosition(b,popupLayer,165,h,scale,true),Size=UDim2.fromOffset(165,h),CanvasSize=UDim2.fromOffset(0,#options*26+8),ScrollBarThickness=#options>5 and 3 or 0,ScrollingEnabled=#options>5,ScrollingDirection=Enum.ScrollingDirection.Y,BackgroundColor3=palette.card,BorderSizePixel=0,ZIndex=4,ClipsDescendants=true},popupLayer)
   mk("UIScale",{Scale=scale},popup)
   updateModal()
   popup:SetAttribute("Owner",label);round(popup,7);mk("UIStroke",{Color=palette.line,Transparency=.55,Thickness=1},popup)
   if r.menuMotion then r.menuMotion.enterPopup(popup) end
   for i,v in ipairs(options) do local index=i
    local opt=button(popup,5,4+(i-1)*26,152,24,tostring(v),function()
     closePopup();local ok=pcall(apply,index,true);if not ok then report("Setting unavailable: "..label) end;paint()
    end)
    opt.ZIndex=21;opt.BackgroundColor3=i==get() and palette.selection or palette.card;opt.BackgroundTransparency=i==get() and 0 or 1
   end
  end)
  valueLabel=text(b,7,0,119,22,"",11,palette.ink);valueLabel.TextXAlignment=Enum.TextXAlignment.Left
  local caret=NLUI.IconImage(mk,b,"chevron",palette.muted,.90,.5,12,90)
  refreshers[#refreshers+1]=paint;paint()
  remember(label,get,function(v)
   if type(v)~="number" or v~=math.floor(v) or options[v]==nil then error("Invalid option: "..label) end
   apply(v,false);paint()
  end)
  Root.registerAction(b,"Value/"..Root.profilePage().."/"..label,label,get,function(v) apply(v,true);paint() end,function(v) return type(v)=="number" and options[v]~=nil end)
  return paint
 end
 local function names(t) local o={} for _,v in ipairs(t) do o[#o+1]=v.Name end return o end
 local function choice(label,key,options,apply)
  return cycle(label,options,function() return Settings[key] end,function(i)
   local previous=Settings[key];Settings[key]=i
   if apply then
    local ok,err=pcall(apply,i)
    if not ok then Settings[key]=previous;pcall(apply,previous);error(err,0) end
   end
  end)
 end
 local function watermarkItemsRow()
  local yy=row("Items");local b,valueLabel
  local fields={{"Logo","Logo"},{"Nick","Username"},{"Avatar","Avatar"},{"Fps","Framerate"},{"Ping","Delay"},{"Loss","Packet Loss"},{"Time","Time"}}
  local views={}
  local function paint()
   local count=0
   for _,field in ipairs(fields) do
    local key=field[1];local checked=wmFields[key]==true
    if checked then count=count+1 end
    local view=views[key]
    if view and view.button.Parent then
     view.check.Visible=checked
     view.button.BackgroundTransparency=view.hover and .20 or checked and .55 or 1
    end
   end
   if valueLabel then valueLabel.Text=tostring(count).." selected" end
  end
  b=button(card,222,yy+4,150,22,"",function()
   local wasOpen=popup and popup:GetAttribute("Owner")=="WatermarkItems"
   closePopup();cancelDrag();if wasOpen then return end
   local scale=parent.AbsoluteSize.X/812;if scale<=0 then return end
   local h=#fields*26+8;popupLayer.Visible=true;shield=overlayButton(3,closePopup)
   popup=mk("Frame",{Position=r.menuPopupPosition(b,popupLayer,185,h,scale,true),Size=UDim2.fromOffset(185,h),BackgroundColor3=palette.card,BorderSizePixel=0,ZIndex=4,Active=true},popupLayer)
   popup:SetAttribute("Owner","WatermarkItems");mk("UIScale",{Scale=scale},popup);round(popup,7);mk("UIStroke",{Color=palette.line,Transparency=.55},popup);updateModal()
   local openViews={};views=openViews
   popup.Destroying:Connect(function() if views==openViews then views={} end end)
   for i,field in ipairs(fields) do
    local key,name=field[1],field[2]
    local opt=button(popup,5,4+(i-1)*26,175,24,"",function() wmFields[key]=not wmFields[key];paint();Root.wmRead() end)
    opt.ZIndex=21;opt.AutoButtonColor=false;opt.BackgroundColor3=palette.selection
    local caption=text(opt,28,0,138,24,name,12,palette.ink);caption.ZIndex=22
    local check=NLUI.IconImage(mk,opt,"check",palette.blue,0,.5,14)
    check.Position=UDim2.fromOffset(14,12);check.ZIndex=22
    local view={button=opt,check=check,hover=false};openViews[key]=view
    opt.MouseEnter:Connect(function() view.hover=true;paint() end)
    opt.MouseLeave:Connect(function() view.hover=false;paint() end)
   end
   paint()
   if r.menuMotion then r.menuMotion.enterPopup(popup) end
  end)
  valueLabel=text(b,7,0,119,22,"",11,palette.ink);valueLabel.TextXAlignment=Enum.TextXAlignment.Center
  NLUI.IconImage(mk,b,"chevron",palette.muted,.90,.5,12,90)
  refreshers[#refreshers+1]=paint;paint()
  -- Retain old per-item preset keys and their 1/2 values.
  for _,field in ipairs(fields) do local key=field[1];remember(key,function() return wmFields[key] and 2 or 1 end,function(i) if i~=1 and i~=2 then error("Invalid watermark item") end;wmFields[key]=i==2;paint();Root.wmRead() end) end
 end
 local function hotkeysWindowRow()
  local yy=row("Hotkeys");local b,knob
  local widget=mk("Frame",{Name="HotkeysWindow",Position=UDim2.new(0,18,.5,-70),Size=UDim2.fromOffset(218,30),BackgroundColor3=Root.hudColors.bg,BackgroundTransparency=Settings.HotkeysTransparency/100,BorderSizePixel=0,Visible=false,ZIndex=30},ScreenGui)
  widget:SetAttribute("LegacyFixedColor",true)
  round(widget,9);mk("UIStroke",{Color=Root.hudColors.muted,Transparency=Root.hudColors.widgetStrokeTransparency},widget)
  local heading=text(widget,12,0,194,30,"Hotkeys",13,Root.hudColors.ink);heading.ZIndex=31;Root.hudOverlayTextStyle(heading)
  local divider=mk("Frame",{Position=UDim2.fromOffset(10,29),Size=UDim2.fromOffset(198,1),BackgroundColor3=Root.hudColors.muted,BackgroundTransparency=.75,BorderSizePixel=0,ZIndex=31,Visible=false},widget)
  local lines={};local lastSignature;local density=2
  local px,py=.02,.40
  local held,offset
  local function moveWidget()
   local available=ScreenGui.AbsoluteSize-widget.AbsoluteSize
   widget.Position=UDim2.fromOffset(math.max(0,available.X)*px,math.max(0,available.Y)*py)
  end
  heading.Active=true
  Root:Give(heading.InputBegan:Connect(function(input)
   if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
    held=input;offset=Vector2.new(input.Position.X,input.Position.Y)-widget.AbsolutePosition
   end
  end))
  Root:Give(UserInputService.InputChanged:Connect(function(input)
   if not held or not widget.Visible then return end
   if input==held or held.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement then
    local available=ScreenGui.AbsoluteSize-widget.AbsoluteSize
    local pos=Vector2.new(input.Position.X,input.Position.Y)-offset-ScreenGui.AbsolutePosition
    px=math.clamp(pos.X/math.max(1,available.X),0,1);py=math.clamp(pos.Y/math.max(1,available.Y),0,1);moveWidget()
   end
  end))
  Root:Give(UserInputService.InputEnded:Connect(function(input) if held and (input==held or input.UserInputType==held.UserInputType and held.UserInputType==Enum.UserInputType.MouseButton1) then held=nil end end))
  Root:Give(UserInputService.WindowFocusReleased:Connect(function() held=nil end))
  Root:Give(ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(moveWidget))
  remember("Hotkeys position X",function() return px end,function(v) assert(type(v)=="number" and v>=0 and v<=1);px=v;moveWidget() end)
  remember("Hotkeys position Y",function() return py end,function(v) assert(type(v)=="number" and v>=0 and v<=1);py=v;moveWidget() end)
  function Root.hotkeyWidgetBackground()
   widget.BackgroundTransparency=Settings.HotkeysTransparency/100
  end
  function Root.hotkeyWidgetPaint()
   widget.Visible=Root.hotkeyWidgetEnabled
   Root.hotkeyWidgetBackground()
   if b and knob then
    local on=Root.hotkeyWidgetEnabled
    local color=on and palette.trackOn or palette.trackOff
    if b.BackgroundColor3~=color then b.BackgroundColor3=color end
    color=on and palette.knobOn or palette.knobOff
    if knob.BackgroundColor3~=color then knob.BackgroundColor3=color end
    local pos=UDim2.fromOffset(on and 20 or 2,2)
    if knob.Position~=pos then knob.Position=pos end
   end
   if not widget.Visible then return end
   local entries=Root.hotkeyEntries(true);local signature={}
   for _,e in ipairs(entries) do signature[#signature+1]=e.id..":"..e.key.Name..":"..e.mode..":"..tostring(Root.hotkeyState(e.id)) end
   local key=tostring(density).."|"..table.concat(signature,"|");if key==lastSignature then return end;lastSignature=key
   for _,line in ipairs(lines) do line:Destroy() end;table.clear(lines)
   local rowHeight=({18,24,30})[density]
   divider.Visible=#entries>0
   for i,e in ipairs(entries) do if i>12 then break end
    local label=text(widget,12,33+(i-1)*rowHeight,126,rowHeight,e.label,12,Root.hudColors.ink);label.ZIndex=31;Root.hudOverlayTextStyle(label)
    local value=text(widget,142,33+(i-1)*rowHeight,64,rowHeight,e.key.Name,12,Root.hudColors.accent);value.TextXAlignment=Enum.TextXAlignment.Right;value.ZIndex=31;Root.hudOverlayTextStyle(value)
    label:SetAttribute("HUDColorRole","ink")
    value:SetAttribute("HUDColorRole","accent")
    lines[#lines+1]=label;lines[#lines+1]=value
   end
   widget.Size=UDim2.fromOffset(218,30+math.min(#entries,12)*rowHeight+(#entries>0 and 7 or 0));moveWidget()
  end
  b=button(card,336,9,36,18,"",function()
   Root.hotkeyWidgetEnabled=not Root.hotkeyWidgetEnabled;Root.hotkeyWidgetPaint()
  end)
  b.AutoButtonColor=false;b.BackgroundTransparency=0
  b:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(1,0)
  knob=mk("Frame",{Size=UDim2.fromOffset(14,14),Position=UDim2.fromOffset(2,2),BackgroundColor3=palette.knobOff,BorderSizePixel=0,Active=false},b);round(knob,7)
  local dots
  dots=button(card,300,4,28,28,"...",function()
   local p=Root.hotkeyPopup(dots,210,66);if not p then return end
   p:SetAttribute("Owner","HotkeysWindow")
   local val
   local densityButton=button(p,5,4,200,27,"",function()
    density=density%3+1;if val then val.Text=({"Compact","Default","Wide"})[density] end;Root.hotkeyWidgetPaint()
   end)
   densityButton.ZIndex=21;densityButton.BackgroundTransparency=1;densityButton.AutoButtonColor=false
   local title=text(densityButton,9,0,91,27,"Density",12,palette.ink);title.ZIndex=22
   val=text(densityButton,105,3,86,21,({"Compact","Default","Wide"})[density],11,palette.ink);val.ZIndex=22;val.TextXAlignment=Enum.TextXAlignment.Center;val.BackgroundColor3=palette.field;val.BackgroundTransparency=.1;round(val,5)
   local all=button(p,5,34,200,27,"",function() Root.hotkeyList(dots) end)
   all.ZIndex=21;all.BackgroundTransparency=1;all.AutoButtonColor=false
   local allLabel=text(all,9,0,166,27,"All hotkeys",12,palette.ink);allLabel.ZIndex=22
   NLUI.IconImage(mk,all,"chevron",palette.muted,.94,.5,12)
   for _,item in ipairs({densityButton,all}) do
    item.BackgroundColor3=palette.selection
    item.MouseEnter:Connect(function() item.BackgroundTransparency=.25 end)
    item.MouseLeave:Connect(function() item.BackgroundTransparency=1 end)
   end
  end)
  dots.BackgroundTransparency=1;dots.ZIndex=3
  function Root.hotkeyWidgetTheme()
   widget.BackgroundColor3=Root.hudColors.bg
   local stroke=widget:FindFirstChildOfClass("UIStroke")
   if stroke then stroke.Color=Root.hudColors.muted;stroke.Transparency=Root.hudColors.widgetStrokeTransparency end
   heading.TextColor3=Root.hudColors.ink;Root.hudOverlayTextStyle(heading);divider.BackgroundColor3=Root.hudColors.muted
   Root.hotkeyWidgetPaint()
   for _,line in ipairs(lines) do
    line.TextColor3=Root.hudColors[line:GetAttribute("HUDColorRole")] or Root.hudColors.ink
    Root.hudOverlayTextStyle(line)
   end
  end
  refreshers[#refreshers+1]=Root.hotkeyWidgetPaint;Root.hotkeyWidgetPaint()
  remember("Hotkeys density",function() return density end,function(v) assert(v==1 or v==2 or v==3,"Invalid density");density=v;Root.hotkeyWidgetPaint() end)
  remember("Hotkeys window",function() return Root.hotkeyWidgetEnabled end,function(v) if type(v)~="boolean" then error("Invalid hotkeys window") end;Root.hotkeyWidgetEnabled=v;Root.hotkeyWidgetPaint() end)
 end
 local function streamerAliasRow()
  local label="Streamer alias";local yy=row(label)
  local box=mk("TextBox",{Position=UDim2.fromOffset(186,yy+4),Size=UDim2.fromOffset(185,24),Text=Root.streamer.alias,BackgroundColor3=palette.field,BorderSizePixel=0,ClearTextOnFocus=false,Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=palette.ink},card)
  box:SetAttribute("LegacyCustomControl",true);round(box,5)
  local function apply(v)
   if type(v)~="string" or #v>48 or not utf8.len(v) or v:find("[%c<>&]") or not v:find("%S") then error("Alias must be 1–48 bytes of plain text") end
   Root.streamer.alias=v;box.Text=v;Root.streamer.refresh()
  end
  box.FocusLost:Connect(function() local ok=pcall(apply,box.Text);if not ok then box.Text=Root.streamer.alias;report("Invalid streamer alias") end end)
  remember(label,function() return Root.streamer.alias end,apply)
 end
 local function number(label,key,lo,hi,apply,basic)
  local yy=row(label,not basic);local track=button(card,224,yy+4,81,22,"",function() end);track.BackgroundTransparency=1;track.AutoButtonColor=false
  local paintSlider=sliderVisuals(mk,track,palette,6/81,75/81)
  local box=mk("TextBox",{Position=UDim2.fromOffset(313,yy+4),Size=UDim2.fromOffset(59,22),Text="",BackgroundColor3=palette.field,BorderSizePixel=0,ClearTextOnFocus=false,Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=palette.ink},card);round(box,5);box:SetAttribute("LegacyCustomControl",true)
  local function normalized(n) return math.clamp(n,lo,hi) end
  local function paint(n)
   local t=(normalized(n)-lo)/(hi-lo);paintSlider(t);box.Text=tostring(n)
  end
  local function commit(n,userEdit)
   if userEdit==nil then userEdit=true end
   if not n or n~=n or math.abs(n)==math.huge then paint(Settings[key]);return false end
   local previous=Settings[key];Settings[key]=normalized(n)
   if apply then
    local ok,err=pcall(apply,userEdit)
    if not ok then Settings[key]=previous;pcall(apply,false);paint(previous);report("Setting unavailable: "..label);warn(tostring(err));return false end
   end
   paint(Settings[key]);return true
  end
  local function fromX(x)
   local scale=track.AbsoluteSize.X/81;if scale<=0 then return Settings[key] end
   local t=math.clamp(((x-track.AbsolutePosition.X)/scale-6)/69,0,1)
   local n=lo+(hi-lo)*t;return hi-lo<=2 and math.floor(n*100+.5)/100 or math.floor(n+.5)
  end
  track.InputBegan:Connect(function(input)
   if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
   cancelDrag();closePopup()
   local initial=Settings[key]
   local n=fromX(input.Position.X)
   local function preview(value)
    n=value
    if normalized(n)~=Settings[key] then commit(n) else paint(Settings[key]) end
   end
   preview(n)
   dragState={input=input,move=function(x) preview(fromX(x)) end,
    finish=function() preview(n) end,cancel=function() if Settings[key]~=initial then commit(initial,false) else paint(initial) end end}
  end)
  local sliderRow=card
  NLUI.BindSliderWheel(track,{Min=lo,Max=hi,Step=hi-lo<=2 and .01 or 1,Gate=track,
   Get=function() return Settings[key] end,Set=commit,IsDragging=function() return dragState~=nil end,
   IsEnabled=function() return not popup and (not advancedPopup or sliderRow:IsDescendantOf(advancedPopup)) end,
   Priority=function() return advancedPopup and sliderRow:IsDescendantOf(advancedPopup) and 10 or 0 end})
  box.FocusLost:Connect(function() commit(tonumber(box.Text)) end)
  remember(label,function() return Settings[key] end,function(v)
   if type(v)~="number" or v<lo or v>hi or not commit(v,false) then error("Invalid setting: "..label) end
  end)
  paint(Settings[key])
  local bindId="Value/"..Root.profilePage().."/"..label
  Root.registerAction(track,bindId,label,function() return Settings[key] end,function(v) assert(commit(v)) end,function(v) return type(v)=="number" and v>=lo and v<=hi end)
  box.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton2 then Root.hotkeyMenu(track,bindId,label) end end)
 end
 Root:Give(UserInputService.InputChanged:Connect(function(input)
  local d=dragState;if not d then return end
  if input==d.input or (d.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement) then d.move(input.Position.X) end
 end))
 Root:Give(UserInputService.InputEnded:Connect(function(input)
  local d=dragState;if d and (input==d.input or (d.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1)) then d.move(input.Position.X);dragState=nil;d.finish() end
 end))
 Root:Give(UserInputService.WindowFocusReleased:Connect(function()
  local d=dragState;if d then dragState=nil;d.finish() end
 end))
 Root:Give(parent:GetPropertyChangedSignal("Visible"):Connect(function() if not parent.Visible then closePopup();cancelDrag();closeAdvanced();if Root.bundleInspectorPanel then Root.bundleInspectorPanel.Visible=false end end end))
 Root:Give(popupHost:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() closePopup();cancelDrag();closeAdvanced();if Root.bundleInspectorPanel then Root.bundleInspectorPanel.Visible=false end end))
 local function action(label,caption,fn) local yy=row(label,true);local b=button(card,222,yy+4,150,22,caption,function() local ok=pcall(fn);if not ok then report("Action unavailable: "..label) end end);Root.registerAction(b,"Action/"..Root.profilePage().."/"..label.."/"..caption,label.." · "..caption,nil,fn,nil) end
 local function tintRow(label,key,apply,legacyIndex)
  local original=Settings[key];local rawColor=original;local opacity=1;local yy=row(label,true);local b
  local function packed(c) return math.round(c.R*255)*65536+math.round(c.G*255)*256+math.round(c.B*255) end
  local function valid(v) return finite(v) and v%1==0 and v>=0 and v<=16777215 end
  local function paint() b.BackgroundColor3=Settings[key];b.Text="#"..Settings[key]:ToHex():upper();b.TextColor3=Settings[key].R*.299+Settings[key].G*.587+Settings[key].B*.114>.55 and Color3.new(0,0,0) or Color3.new(1,1,1) end
  local function setTint(v,userEdit,alpha)
   assert(valid(v),"Invalid RGB color");local previous,oldRaw,oldAlpha=Settings[key],rawColor,opacity
   rawColor=Color3.fromRGB(math.floor(v/65536),math.floor(v/256)%256,v%256);opacity=alpha==nil and 1 or alpha
   local mixed=packed(original:Lerp(rawColor,opacity));Settings[key]=Color3.fromRGB(math.floor(mixed/65536),math.floor(mixed/256)%256,mixed%256)
   local ok,err=pcall(function() if apply then apply(userEdit) end end);if not ok then Settings[key],rawColor,opacity=previous,oldRaw,oldAlpha;pcall(function() if apply then apply(false) end end);error(err,0) end;paint()
  end
  b=button(card,222,yy+4,150,22,"",function()
   closePopup();cancelDrag();local pickerHeight=NLUI.ColorEditorHeight(true,true);local scale=math.min(parent.AbsoluteSize.X/812,(popupLayer.AbsoluteSize.Y-8)/pickerHeight,(popupLayer.AbsoluteSize.X-8)/278);if scale<=0 then return end
   popupLayer.Visible=true;shield=overlayButton(3,closePopup)
   popup=mk("Frame",{Position=r.menuPopupPosition(b,popupLayer,278,pickerHeight,scale,true),Size=UDim2.fromOffset(278,pickerHeight),BackgroundColor3=palette.card,BorderSizePixel=0,ZIndex=4,Active=true},popupLayer)
   mk("UIScale",{Scale=scale},popup);round(popup,7);mk("UIStroke",{Color=palette.line,Transparency=.55,Thickness=1},popup);updateModal()
   text(popup,14,4,220,32,Root.itemDisplayLabel(label),13,palette.ink)
   local close=button(popup,242,7,26,24,"×",closePopup);close.ZIndex=24
   mk("Frame",{Position=UDim2.fromOffset(10,37),Size=UDim2.fromOffset(258,1),BackgroundColor3=palette.line,BorderSizePixel=0,ZIndex=24},popup)
   NLUI.BuildColorEditor(popup,mk,palette,rawColor,{AllowAlpha=true,Alpha=opacity,Live=true,OnChange=function(c,a) setTint(packed(c),true,math.round(a*255)/255);return true end,OnClose=closePopup})
  end)
  b:SetAttribute("LegacyFixedColor",true);b.BackgroundTransparency=0;paint()
  if legacyIndex then
   local function index() if packed(Settings[key])==packed(original) then return 1 end;for i,v in ipairs(Palette.Schemes) do if packed(Settings[key])==packed(v.A) then return i+1 end end;return 1 end
   local function setIndex(i,userEdit) assert(type(i)=="number" and i%1==0 and i>=1 and i<=#Palette.Schemes+1,"Invalid color index");setTint(packed(i==1 and original or Palette.Schemes[i-1].A),userEdit) end
   remember(label,index,setIndex);remember(label.." RGB",function() return packed(Settings[key]) end,setTint)
   -- Preserve old binding IDs and value domain.
   Root.registerAction(b,"Value/"..Root.profilePage().."/"..label,label,index,function(v) setIndex(v,true) end,function(v) return type(v)=="number" and v%1==0 and v>=1 and v<=#Palette.Schemes+1 end)
  else
   remember(label,function() return packed(Settings[key]) end,setTint)
   Root.registerAction(b,"Value/"..Root.profilePage().."/"..label,label,function() return packed(Settings[key]) end,setTint,valid)
  end
  remember(label.." RGBA",function() return packed(rawColor)*256+math.round(opacity*255) end,function(v)
   assert(finite(v) and v%1==0 and v>=0 and v<=4294967295,"Invalid RGBA color");setTint(math.floor(v/256),false,(v%256)/255)
  end)
 end
 local function color(label,key,apply) return tintRow(label,key,apply,true) end
 -- Only interactive edits select Custom. Profile restoration retains its saved mode.
 function Root.applyCustomColor(userEdit,getMode,setMode,customMode,refresh,repaint)
  local previous=getMode()
  if userEdit then setMode(customMode) end
  local ok,err=pcall(refresh)
  if not ok then setMode(previous);pcall(refresh);if repaint then repaint() end;error(err,0) end
  if repaint then repaint() end
 end
 local function offAll()
  if IsEnabled("Potato") then pcall(set,"Potato",false) end
  Modules.Potato.Flush()
  for id,on in pairs(table.clone(Features)) do if on then pcall(set,id,false) end end
  pcall(DeathFx.CancelFades);pcall(Modules.Atmosphere.Destroy);pcall(Modules.ScreenShake.Stop);pcall(Target.Destroy);pcall(Env.Destroy);pcall(setTime,1);Settings.Fog=1;Settings.Grade=1;FxFolder:ClearAllChildren();AudioFolder:ClearAllChildren()
  for _,f in ipairs(refreshers) do f() end
 end
 -- Disable-all remains an internal cleanup routine only.
 category("Character");group("Trails",1)
 toggle("Torso trail","TrailTorso");toggle("Feet trail","TrailFeet")
 choice("Trail style","CryptoTrailStyle",{"Original","Crypto"},function() rebuild("TrailTorso");rebuild("TrailFeet") end)
 choice("Trail coin theme","CryptoTrailTheme",Root.crypto.Themes,function() if Settings.CryptoTrailStyle==2 then rebuild("TrailTorso");rebuild("TrailFeet") end end)
 choice("Trail connector","CryptoConnector",{"None","Chain","Lightning","Dollars"},function() if Settings.CryptoTrailStyle==2 then rebuild("TrailTorso");rebuild("TrailFeet") end end)
 tintRow("Crypto trail color","CryptoTrailColor",nil,false)
 number("Trail coin size","CryptoTrailSize",5,30);number("Coin spacing","CryptoSpacing",10,60)
 number("Trail length (studs)","TrailLength",1,80,function() Modules.TrailTorso.Refresh();Modules.TrailFeet.Refresh() end)
 number("Trail life (0.1 s)","TrailLife",1,30,function() Modules.TrailTorso.Refresh();Modules.TrailFeet.Refresh() end)
 number("Trail width (0.1 stud)","TrailWidth",2,60,function() Modules.TrailTorso.Refresh();Modules.TrailFeet.Refresh() end)
 finish();group("Auras",2)
 toggle("Particle aura","Aura");toggle("Orbital aura","OrbitAura")
 do
  local modes=names(Palette.Schemes);modes[#modes+1]="Custom"
  local function setMode(i) Palette.Index=i end
  local paintMode=cycle("Effect color",modes,function() return Palette.Index end,function(i) setMode(i);Palette.Changed:Fire() end)
  local function refresh()
   Palette.Custom.A=Settings.EffectColorA;Palette.Custom.B=Settings.EffectColorB
   if Palette.Index==Palette.CustomIndex then Palette.Changed:Fire() end
  end
  for _,entry in ipairs({{"Effect primary","EffectColorA"},{"Effect secondary","EffectColorB"}}) do
   tintRow(entry[1],entry[2],function(userEdit)
    Root.applyCustomColor(userEdit,function() return Palette.Index end,setMode,Palette.CustomIndex,refresh,paintMode)
   end,false)
  end
 end
 choice("Aura intensity","AuraLevel",names(AURA_LEVELS),function() rebuild("Aura") end)
 number("Orbit count","OrbitCount",2,16,function() Settings.OrbitCount=math.floor(Settings.OrbitCount);rebuild("OrbitAura") end)
 choice("Crypto aura style","CryptoAuraStyle",{"Original","Crypto"},function() rebuild("OrbitAura") end)
 choice("Aura coin theme","CryptoAuraTheme",Root.crypto.Themes,function() if Settings.CryptoAuraStyle==2 then rebuild("OrbitAura") end end)
 tintRow("Crypto aura color","CryptoAuraColor",nil,false)
 number("Aura coin size","CryptoAuraSize",5,30);number("Crypto radius","CryptoRadius",15,80);number("Crypto orbit speed","CryptoOrbitSpeed",2,50)
 finish();group("Accessories",2)
 toggle("Glowing hat","GlowHat");toggle("Cape","Cape")
 number("Hat size (%)","HatSize",50,200,Modules.GlowHat.Refresh)
 number("Hat height (0.1 stud)","HatHeight",-10,40,Modules.GlowHat.Refresh)
 do
  local modes=names(GEAR_COLORS);modes[#modes+1]="Custom"
  local paintMode=choice("Cape color","GearColor",modes,Modules.Cape.Refresh)
  tintRow("Cape custom color","CapeCustomColor",function(userEdit)
   Root.applyCustomColor(userEdit,function() return Settings.GearColor end,function(i) Settings.GearColor=i end,#modes,Modules.Cape.Refresh,paintMode)
  end,false)
 end
 choice("Cape material","CapeMaterial",names(CAPE_MATERIALS),Modules.Cape.Refresh);finish();group("Chams",1);toggle("Chams","ToolTint");tintRow("Equipment color","ToolTint",Modules.ToolTint.Refresh,true);number("Fill transparency (%)","HeldFillTransparency",0,100,Modules.ToolTint.Refresh);number("Outline transparency (%)","HeldOutlineTransparency",0,100,Modules.ToolTint.Refresh);choice("Material mode","HeldMaterialMode",{"Per item","Shared (all items)"},Modules.ToolTint.Refresh);choice("Shared material","SharedLookMaterial",Root.heldMaterials,Modules.ToolTint.Refresh)
 for _,kind in ipairs({"Other"}) do
  local paintMode=choice(kind.." color",kind.."LookColor",Root.heldColors,Modules.ToolTint.Refresh)
  tintRow(kind.." custom color",kind.."CustomColor",function(userEdit)
   Root.applyCustomColor(userEdit,function() return Settings[kind.."LookColor"] end,function(i) Settings[kind.."LookColor"]=i end,Root.heldCustomIndex,Modules.ToolTint.Refresh,paintMode)
  end,false)
  choice(kind.." material",kind.."LookMaterial",Root.heldMaterialOptions,Modules.ToolTint.Refresh)
  choice(kind.." textures",kind.."LookTexture",{"Original","Flat textures"},Modules.ToolTint.Refresh)
  number(kind.." glow (%)",kind.."LookGlow",0,100,Modules.ToolTint.Refresh)
  number(kind.." reflection (%)",kind.."LookReflectance",0,100,Modules.ToolTint.Refresh)
 end
 finish()
 endCategory()
 category("Inventory")
 -- Independent local avatar controls; use the existing Neverlose-style advanced rows.
 function Root.avatar.buildUI()
  local A=Root.avatar
  local function assetRow(label,key)
   local yy=row(label,true)
   local box=mk("TextBox",{Position=UDim2.fromOffset(186,yy+4),Size=UDim2.fromOffset(185,24),Text="",PlaceholderText=key=="Bundle" and "Bundle ID or link" or key:sub(-9)=="Accessory" and "IDs or 0 = hide" or A.clothingKeys[key] and "Empty = original; 0 = hide" or "Asset ID (empty = original)",BackgroundColor3=palette.field,BorderSizePixel=0,ClearTextOnFocus=false,Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=palette.ink},card)
   box:SetAttribute("LegacyCustomControl",true);round(box,5)
   local function paint()
    local display=A.InputValue(key)
    if box.Text~=display and not box:IsFocused() then box.Text=display end
    if key=="Head" or key=="Face" or key=="Torso" or key=="LeftArm" or key=="RightArm" or key=="LeftLeg" or key=="RightLeg" then
     local info=A.bundleInfo;local derived=info and info.id==A.values.Bundle and info.parts[key]
     local keyText=key=="Face" and "Asset ID (empty = original)" or (A.values.Bundle>0 and "Empty = bundle; 0 = hide" or "Empty = original; 0 = hide")
     box:SetAttribute("NLUI_PlaceholderKey",not derived and keyText or nil)
     box.PlaceholderText=derived and (NLUI.Translate(r.locale or "ENG","Auto: ")..string.format("%.0f",derived)) or NLUI.Translate(r.locale or "ENG",keyText)
    end
   end
   local function apply(v) A.SetValue(key,v);paint() end
   box.FocusLost:Connect(function()
    local ok,err=pcall(function()
     if key=="Bundle" then
      local n=A.ParseBundleId(box.Text)
      if n>0 and n~=A.values.Bundle then A.SelectFullBundle(n) else apply(n) end
     else A.SetInput(key,box.Text) end
    end);paint()
    if not ok then report(tostring(err)) end
   end)
   if type(A.values[key])=="string" then A.profileStrings[Root.profilePage().."/"..label]=true end
   remember(label,function() return A.values[key] end,apply)
   if key:sub(-9)=="Accessory" then
    local hideKey=key:sub(1,-10).."Hidden"
    remember(label.." hidden",function() return A.values[hideKey] end,function(v) A.SetValue(hideKey,v);paint() end)
   end
   refreshers[#refreshers+1]=paint;paint()
  end
  -- Dedicated catalog inspector owned by the active Skin Changer settings.
  -- Keep the panel as a sibling for layout/input, not as a clipped child row.
  local function bundleInspector(anchor)
   local owner=Root.inventorySelected and Root.inventorySelected.surface
   if activeCategory~="Inventory" or not owner or not owner:GetAttribute("NLUI_SkinSettings") or not anchor or not anchor.Parent or not anchor:IsDescendantOf(owner) then return end
   Root.bundleInspectorOwner=owner
   local function place(p)
    local v=popupHost.AbsoluteSize
    local scale=math.min(math.max(.1,parent.AbsoluteSize.X/812),math.max(.1,(v.X-8)/390),math.max(.1,(v.Y-8)/420))
    p:FindFirstChildOfClass("UIScale").Scale=scale
    p.Position=r.menuPopupPosition(owner,popupHost,390,420,scale,false)
   end
   local existing=Root.bundleInspectorPanel
   if existing and existing.Parent then existing.Visible=true;place(existing);return end
   local p=mk("Frame",{Name="BundleInspector",Size=UDim2.fromOffset(390,420),BackgroundColor3=palette.card,BorderSizePixel=0,Active=true,ClipsDescendants=true,ZIndex=101},popupHost)
   Root.bundleInspectorPanel=p;mk("UIScale",{Scale=1},p);round(p,8);mk("UIStroke",{Color=palette.line,Thickness=1},p);place(p)
   Root.bundleInspectorClose=function()
    if Root.bundleInspectorPanel==p then Root.bundleInspectorPanel=nil;Root.bundleInspectorOwner=nil;Root.bundleInspectorClose=nil end
    p:Destroy()
   end
   p:SetAttribute("Owner","BundleInspector")
   local heading=text(p,12,4,328,28,"Bundle contents",14,palette.ink);heading.ZIndex=21
   local close=button(p,350,5,28,24,"×",function()
    if Root.bundleInspectorPanel==p then p.Visible=false;Root.bundleInspectorOwner=nil end
   end);close.ZIndex=22
   local input=mk("TextBox",{Position=UDim2.fromOffset(10,36),Size=UDim2.fromOffset(268,26),Text=A.values.Bundle>0 and string.format("%.0f",A.values.Bundle) or "",PlaceholderText="Bundle ID or Marketplace link",BackgroundColor3=palette.field,BorderSizePixel=0,ClearTextOnFocus=false,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=palette.ink,ZIndex=22},p)
   input:SetAttribute("LegacyCustomControl",true);round(input,5)
   local status=text(p,12,67,366,42,"Enter a bundle and press Search.",11,palette.muted);status.ZIndex=21;status.TextWrapped=true
   local list=mk("ScrollingFrame",{Position=UDim2.fromOffset(8,112),Size=UDim2.fromOffset(374,266),CanvasSize=UDim2.fromOffset(0,0),BackgroundTransparency=1,BorderSizePixel=0,ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,ScrollBarImageColor3=palette.muted,ClipsDescendants=true,ZIndex=21},p)
   local rows,info,busy={},nil,false
   local function clear()
    for _,f in ipairs(rows) do f:Destroy() end;table.clear(rows);list.CanvasSize=UDim2.fromOffset(0,0);list.CanvasPosition=Vector2.new(0,0)
   end
   local function copy(value,field)
    if type(setclipboard)=="function" then local ok=pcall(setclipboard,value);if ok then status.Text=field and ("Copied: "..value) or "Copied bundle list";return end end
    if field and field.Parent then field:CaptureFocus();field.CursorPosition=#value+1;field.SelectionStart=1;status.Text="Select / Ctrl+C to copy the ID" else status.Text="Clipboard unavailable; copy individual IDs from the list" end
   end
   local function paint(result)
    info=result;clear()
    status.Text=result.name.." · "..#result.items.." entries"..(result.note and (" | "..result.note) or "")
    for i,item in ipairs(result.items) do
     local frame=mk("Frame",{Position=UDim2.fromOffset(0,(i-1)*54),Size=UDim2.fromOffset(364,52),BackgroundColor3=palette.field,BackgroundTransparency=.45,BorderSizePixel=0,ZIndex=22},list);round(frame,5);rows[#rows+1]=frame
     local name=text(frame,8,2,348,20,item.name,12,palette.ink);name.ZIndex=23
     local kind=(item.slot or item.assetType or item.kind)..(item.source=="Outfit" and " (outfit)" or "")
     local label=text(frame,8,25,144,22,kind,11,palette.muted);label.ZIndex=23
     local value=string.format("%.0f",item.id)
     local field=mk("TextBox",{Position=UDim2.fromOffset(153,25),Size=UDim2.fromOffset(143,22),Text=value,TextEditable=false,ClearTextOnFocus=false,Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=palette.ink,BackgroundColor3=palette.card,BorderSizePixel=0,ZIndex=23},frame);field:SetAttribute("LegacyCustomControl",true);round(field,4)
     local b=button(frame,301,25,56,22,"Copy",function() copy(value,field) end);b.ZIndex=23
    end
    list.CanvasSize=UDim2.fromOffset(0,#rows*54)
   end
   local search
   local function lookup()
    if busy or not p.Parent or not p.Visible or Root.bundleInspectorOwner~=owner then return end
    local ok,n=A.LookupBundle(input.Text,function(success,result)
     if not p.Parent then return end
     busy=false;input.TextEditable=true;search:SetAttribute("NLUI_TextKey","Search");search.Text=NLUI.Translate(r.locale or "ENG","Search")
     if success then input.Text=string.format("%.0f",result.id);paint(result) else status.Text="Lookup failed: "..tostring(result) end
    end)
    if not ok then status.Text=tostring(n);return end
    busy=true;input.TextEditable=false;info=nil;clear();search:SetAttribute("NLUI_TextKey","Loading...");search.Text=NLUI.Translate(r.locale or "ENG","Loading...");status.Text=NLUI.Translate(r.locale or "ENG","Loading bundle contents...")
   end
   search=button(p,284,36,94,26,"Search",lookup);search.ZIndex=22
   input.FocusLost:Connect(function(enter) if enter then lookup() end end)
   local all=button(p,10,386,112,25,"Copy all IDs",function()
    if not info then return end
    local lines={};for _,item in ipairs(info.items) do lines[#lines+1]=item.name.." ["..(item.assetType or item.kind).."]: "..string.format("%.0f",item.id) end
    copy(table.concat(lines,"\n"))
   end);all.ZIndex=22
   local use=button(p,128,386,250,25,"Use bundle in Inventory Changer",function()
    if not info or not p.Visible or Root.bundleInspectorOwner~=owner then return end
    local valid,selected=pcall(A.ParseBundleId,input.Text);if not valid or selected~=info.id then status.Text=NLUI.Translate(r.locale or "ENG","Search the current Bundle ID first");return end
    if not info.supported or next(info.parts)==nil then status.Text=NLUI.Translate(r.locale or "ENG","No supported body parts to use");return end
    A.SelectFullBundle(info.id,info)
    status.Text=NLUI.Translate(r.locale or "ENG","Full bundle selected; manual body IDs cleared. Apply skin when ready.")
   end);use.ZIndex=22
   if A.values.Bundle>0 then lookup() end
  end
  local statusFields={}
  local function statusRow(kind)
   local yy=row("Status",true)
   local box=mk("TextBox",{Position=UDim2.fromOffset(186,yy+1),Size=UDim2.fromOffset(185,32),Text=A.status[kind],TextEditable=false,ClearTextOnFocus=false,TextWrapped=true,TextSize=10,Font=Enum.Font.GothamMedium,TextColor3=palette.ink,BackgroundColor3=palette.field,BorderSizePixel=0},card)
   box:SetAttribute("LegacyCustomControl",true);round(box,5);statusFields[kind]=box
  end
  A.PaintStatus=function(kind,detail) local box=statusFields[kind];if box then box.Text=detail end end
  local function apply(kind,id) if IsEnabled(id) then A.Refresh(kind) else set(id,true) end end
  local function reset(kind,id)
   set(id,false);A.Reset(kind);for _,f in ipairs(refreshers) do pcall(f) end;report(kind..": original restored")
  end
  local function autoRow(kind)
   local yy=row("Catalog IDs or links",true)
   local box=mk("TextBox",{Position=UDim2.fromOffset(186,yy+4),Size=UDim2.fromOffset(185,24),Text="",PlaceholderText="IDs separated by comma",BackgroundColor3=palette.field,BorderSizePixel=0,ClearTextOnFocus=false,Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=palette.ink},card)
   box:SetAttribute("LegacyCustomControl",true);round(box,5)
   local pending="";box:GetPropertyChangedSignal("Text"):Connect(function() pending=box.Text end)
   action("Detect asset types","Detect & fill",function()
    local function result(ok,msg)
     local detail=ok and ("Detected "..tostring(msg).." assets; press Apply") or tostring(msg)
     A.status[kind]=detail;A.PaintStatus(kind,detail);report(detail)
     if ok then pending="";if box.Parent then box.Text="" end;for _,f in ipairs(refreshers) do pcall(f) end end
    end
    local ok,err=A.ImportAssets(kind,pending,result);if not ok then result(false,err) else A.status[kind]="Looking up catalog assets...";A.PaintStatus(kind,A.status[kind]) end
   end)
  end
  group("Inventory Changer · Skin",1);toggle("Inventory Changer · Skin","SkinChanger")
  autoRow("Skin")
  assetRow("Bundle ID","Bundle")
  do local yy=row("Bundle contents",true);local b;b=button(card,222,yy+4,150,22,"Search contents",function() bundleInspector(b) end) end
  assetRow("Skin user ID","SkinUser");assetRow("Outfit ID","Outfit")
  for _,entry in ipairs({{"Head asset ID","Head"},{"Face asset ID","Face"},{"Torso asset ID","Torso"},{"Left arm asset ID","LeftArm"},{"Right arm asset ID","RightArm"},{"Left leg asset ID","LeftLeg"},{"Right leg asset ID","RightLeg"}}) do assetRow(entry[1],entry[2]) end
  A.PaintBundle=function() for _,f in ipairs(refreshers) do pcall(f) end end
  statusRow("Skin")
  do
   row("Rotation diagnostic",true)
   local diag=text(card,175,0,196,36,"--",10,palette.muted);diag.TextWrapped=true
   A.PaintRotation=function(d)
    local value=d and string.format("Root %.0f° | Mesh %.1f° | Auto %s | Move %.2f",d.turn,d.meshError,d.autoRotate and "ON" or "OFF",d.move) or "--"
    if diag.Text~=value then diag.Text=value end
   end
  end
  action("Bundle overrides","Use full bundle",function()
   local ok,err=pcall(A.SelectFullBundle,A.values.Bundle)
   if not ok then A.status.Skin=tostring(err);A.PaintStatus("Skin",A.status.Skin) end
  end)
  action("Apply skin","Apply",function() apply("Skin","SkinChanger") end)
  action("Reset skin","Restore default",function() reset("Skin","SkinChanger") end);finish()
  group("Inventory Changer · Accessories",2);toggle("Inventory Changer · Accessories","AccessoryChanger")
  autoRow("Accessories")
  assetRow("Accessory user ID","AccessoryUser")
  for _,slot in ipairs({"Hat","Hair","Face","Neck","Shoulders","Front","Back","Waist"}) do assetRow(slot.." accessory IDs",slot.."Accessory") end
  cycle("Original accessories",{"Keep","Hide"},function() return A.values.HideAccessories and 2 or 1 end,function(v) A.SetValue("HideAccessories",v==2) end)
  -- This row uses the standard advanced-options ownership mechanism.
  currentGroup.rows[#currentGroup.rows].advanced=true
  for _,entry in ipairs({{"Accessory effects","All"},{"Accessory particles","Particles"},{"Accessory lighting","Lighting"},{"Accessory beams and trails","Links"},{"Effects in Potato mode","Potato"}}) do
   local key=entry[2]
   cycle(entry[1],{"Off","On"},function() return A.effectOptions[key] and 2 or 1 end,function(v) A.SetEffectOption(key,v==2) end)
  end
  statusRow("Accessories");action("Apply accessories","Apply",function() apply("Accessories","AccessoryChanger") end)
  action("Reset accessories","Restore default",function() reset("Accessories","AccessoryChanger") end);finish()
  group("Inventory Changer · Clothing",1);toggle("Inventory Changer · Clothing","ClothingChanger")
  autoRow("Clothing")
  for _,entry in ipairs({{"Classic shirt ID","ClassicShirt"},{"Classic pants ID","ClassicPants"},{"Classic T-shirt ID","ClassicTShirt"},{"3D T-shirt ID","LayerTShirt"},{"3D shirt ID","LayerShirt"},{"3D pants ID","LayerPants"},{"Jacket ID","LayerJacket"},{"Sweater ID","LayerSweater"},{"Shorts ID","LayerShorts"},{"Left shoe ID","LayerLeftShoe"},{"Right shoe ID","LayerRightShoe"},{"Dress or skirt ID","LayerDressSkirt"}}) do assetRow(entry[1],entry[2]) end
  statusRow("Clothing");action("Apply clothing","Apply",function() apply("Clothing","ClothingChanger") end)
  action("Reset clothing","Restore default",function() reset("Clothing","ClothingChanger") end);finish()
  -- One fixed left selector and one independent right settings scroller.
  -- Original rows, callbacks, profile keys and hotkey IDs are retained.
  local page=currentPage
  local list=groupsByPage[page]
  local left=mk("Frame",{Name="InventorySelector",Position=UDim2.fromOffset(8,23),Size=UDim2.fromOffset(384,#list*36+9),BackgroundColor3=palette.card,BorderSizePixel=0,ClipsDescendants=true},page)
  round(left,6);mk("UIStroke",{Color=palette.line,Thickness=1,Transparency=.55},left)
  text(page,16,0,310,20,"INVENTORY CHANGER",10,palette.section or palette.muted)
  local right=mk("ScrollingFrame",{Name="InventorySettings",Position=UDim2.fromOffset(404,23),Size=UDim2.fromOffset(392,550),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.fromOffset(0,0),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=3,ScrollBarImageColor3=palette.muted,ClipsDescendants=true},page)
  Root.inventoryScroll=right
  Root:Give(right:GetPropertyChangedSignal("CanvasPosition"):Connect(closePopup))
  local names={"Skin","Accessories","Clothing"}
  function Root.inventorySelect(chosen)
   closePopup();cancelDrag();closeAdvanced()
   if Root.inventorySelected~=chosen then
    if Root.bundleInspectorPanel then Root.bundleInspectorPanel.Visible=false;Root.bundleInspectorOwner=nil end
    right.CanvasPosition=Vector2.new(0,0)
   end
   Root.inventorySelected=chosen
   for _,g in ipairs(list) do
    local selected=g==chosen
    g.surface.Visible=selected;g.heading.Visible=selected
    g.inventoryMarker.Visible=selected
   end
   right.CanvasSize=UDim2.fromOffset(0,chosen.inventoryHeight)
   right.ScrollingEnabled=chosen.inventoryHeight>550
   right.ScrollBarThickness=chosen.inventoryHeight>550 and 3 or 0
   if r.gamepadRefresh then r.gamepadRefresh() end
  end
  for i,g in ipairs(list) do
   local primary=g.rows[1]
   primary.frame.Parent=left;primary.frame.Position=UDim2.fromOffset(0,4+(i-1)*36)
   primary.frame.Visible=true;primary.line.Visible=i>1
   primary.caption:SetAttribute("NLUI_TextKey",names[i]);primary.caption.Text=NLUI.Translate(r.locale or "ENG",names[i])
   primary.caption.Size=UDim2.fromOffset(270,36)
   g.inventoryMarker=mk("Frame",{Position=UDim2.fromOffset(3,8),Size=UDim2.fromOffset(3,20),BackgroundColor3=palette.blue,BorderSizePixel=0,Visible=false},primary.frame);round(g.inventoryMarker,2)
   local selectButton=button(primary.frame,8,2,310,32,"",function() Root.inventorySelect(g) end)
   selectButton.BackgroundTransparency=1;selectButton.AutoButtonColor=false
   text(primary.frame,292,0,22,36,"›",17,palette.muted)
   g.heading.Position=UDim2.fromOffset(412,0)
   local title=string.upper(names[i]);g.heading:SetAttribute("NLUI_TextKey",title);g.heading.Text=NLUI.Translate(r.locale or "ENG",title)
   g.surface.Parent=right;g.surface.Position=UDim2.fromOffset(0,0)
   g.surface:SetAttribute("NLUI_SkinSettings",i==1)
   local y=4
   for j=2,#g.rows do
    local entry=g.rows[j]
    entry.frame.Position=UDim2.fromOffset(0,y);entry.frame.Visible=true;entry.line.Visible=y>4
    y=y+36
   end
   g.inventoryHeight=y+5;g.surface.Size=UDim2.fromOffset(384,g.inventoryHeight)
  end
  page.CanvasSize=UDim2.fromOffset(0,580);page.ScrollingEnabled=false;page.ScrollBarThickness=0
  Root.inventorySelect(list[1])
 end
 Root.avatar.buildUI();Root.avatar.buildUI=nil
 category("World");group("Weather",1)
 toggle("Snow","Snow");choice("Snow density","SnowLevel",names(SNOW_LEVELS),Modules.Snow.Refresh);toggle("Rain","Rain");choice("Rain density","RainLevel",names(CONFIG.RainLevels),Modules.Rain.Refresh);choice("Weather mode","WeatherMode",{"Outdoor only","Everywhere"});toggle("Fireflies","Fireflies");color("Firefly color","FireflyColor",Modules.Fireflies.Refresh);number("Firefly size (%)","FireflySize",10,150,Modules.Fireflies.Refresh);number("Firefly height","FireflyHeight",-3,10)
 finish();group("Lighting",2)
 choice("Time of day","Time",names(TIME_PRESETS),setTime);choice("Fog","Fog",names(FOG_MODES),Env.SetFog);color("Fog color","FogColor",Env.LiveFog);number("Fog power","FogStrength",1,100,Env.LiveFog)
 finish();group("Ground effects",1)
 toggle("Footprints","FootTrails");toggle("Walk waves","WalkWaves");number("Wave interval (0.1 s)","WaveInterval",1,15);number("Wave range (studs)","WaveRange",3,25);finish();group("Performance",2);toggle("Low graphics (shadows)","LowGraphics");toggle("Potato mode","Potato");finish();endCategory()
 category("Target");group("Aura",1)
 toggle("Target aura","TargetAura");toggle("NPC / rig visuals","TargetRigs");toggle("Merge styles","TargetMerge")
 choice("Aura style","TargetStyle",TARGET_STYLES,Target.Refresh);choice("Second style","TargetStyle2",TARGET_STYLES,Target.Refresh);number("Target range","TargetRange",10,300);number("Target zone (%)","TargetFov",2,100);finish();group("Target card",2);toggle("Target info","TargetInfo");number("Card X (0–200)","TargetInfoX",0,200,Target.LayoutInfo);number("Card Y (0–200)","TargetInfoY",0,200,Target.LayoutInfo);number("Card scale (%)","TargetInfoScale",50,160,Target.LayoutInfo);action("Target card","Preview",Target.PreviewInfo);finish();endCategory()
 category("Effects");group("Death effects",1)
 toggle("Death lightning","DeathFX");toggle("Death particles","DeathDecay");choice("Death targets","DeathTargets",DEATH_TARGETS);toggle("Death sound","DeathSound");choice("Death sound type","DeathSound",names(DEATH_SOUNDS));number("Death volume (%)","DeathVolume",0,100);action("Death sound","Preview",function() PlayAsset(DEATH_SOUNDS[Settings.DeathSound].Id,Settings.DeathVolume/100,4) end);action("Lightning test","Preview",DeathFx.TestLightning);action("Decay test","Preview",function() DeathFx.CancelFades();DeathFx.TestDecay() end);finish();group("Hit feedback",2)
 toggle("Hit marker","HitMarker");action("Hit marker","Preview",Modules.HitMarker.Preview);toggle("Hit sound","HitSound");choice("Hit sound type","HitSound",names(HIT_SOUNDS));number("Hit volume (%)","HitVolume",0,100);action("Hit sound","Preview",function() PlayAsset(HIT_SOUNDS[Settings.HitSound].Id,Settings.HitVolume/100,4) end);finish();endCategory()
 category("Screen");group("Post-processing",1)
 choice("Color grade","Grade",names(GRADES),Env.SetGrade)
 do
  local paintMode=choice("Grade tint mode","GradeTintMode",{"Preset","Custom"},function() if Settings.Grade~=1 then Env.SetGrade(Settings.Grade) end end)
  tintRow("Tint","GradeTint",function(userEdit)
   Root.applyCustomColor(userEdit,function() return Settings.GradeTintMode end,function(i) Settings.GradeTintMode=i end,2,Env.LiveGrade,paintMode)
  end,true)
 end
 toggle("Cinematic glow","Atmosphere");number("Bloom power","GlowPower",0,100,Modules.Atmosphere.Refresh);number("Speed blur","BlurPower",0,100);finish();group("Effects",1);toggle("Nightmode","Nightmode");tintRow("Nightmode tint","NightTint",Modules.Nightmode.Refresh);number("Nightmode brightness","NightBrightness",-100,100,Modules.Nightmode.Refresh);number("Nightmode saturation","NightSaturation",-100,100,Modules.Nightmode.Refresh);toggle("Fullbright","Fullbright");tintRow("Fullbright tint","FullbrightTint",Modules.Fullbright.Refresh);number("Fullbright brightness","FullbrightBrightness",-100,100,Modules.Fullbright.Refresh);number("Fullbright contrast","FullbrightContrast",-100,100,Modules.Fullbright.Refresh);toggle("Exposure","Exposure");number("Exposure amount","Exposure",0,100,Modules.Exposure.Refresh);toggle("Bloom","Bloom");number("Bloom intensity","Bloom",0,100,Modules.Bloom.Refresh);toggle("Vignette","Vignette");number("Vignette intensity","Vignette",0,100,Modules.Vignette.Refresh);toggle("Local contrast","LocalContrast");number("Contrast amount","LocalContrast",0,100,Modules.LocalContrast.Refresh);toggle("Depth of field","DepthBlur");number("Depth blur","DepthBlur",0,100,Modules.DepthBlur.Refresh);finish();group("Watermark",2);toggle("Watermark","Watermark")
 watermarkItemsRow()
 cycle("Density",{"Compact","Default","Wide"},function() return Root.wmDensity end,function(i) Root.wmDensity=i;wmLayout() end)
 cycle("Watermark X",{"Left","Center","Right"},function() return wmPos end,function(i) wmPos=i;wmLayout() end);cycle("Watermark Y",{"Top","Bottom"},function() return wmVertical end,function(i) wmVertical=i;wmLayout() end);cycle("Watermark scale",{"75%","100%","125%"},function() return wmSize==75 and 1 or wmSize==100 and 2 or 3 end,function(i) wmSize=({75,100,125})[i];wmLayout() end);number("Watermark transparency","WatermarkTransparency",0,100,Root.wmBackground,true);finish();group("Windows",2);hotkeysWindowRow();number("Hotkeys transparency","HotkeysTransparency",0,100,Root.hotkeyWidgetBackground,true);finish();group("Privacy",2);toggle("Streamer mode","Streamer");streamerAliasRow();finish();endCategory()
 category("Camera");if options.cameraProfile~="Overhead" then group("Camera motion",1)
 toggle("Custom FOV","Fov");number("FOV","Fov",40,120);toggle("Camera shake","ScreenShake");toggle("Camera bounce","CameraBounce");number("Bounce power","CamBounce",0,100);toggle("Camera offset","CamPos");number("X (0.1 stud)","CamX",-100,100);number("Y (0.1 stud)","CamY",-50,150);number("Z (0.1 stud)","CamZ",-100,100);finish();group("View",2);toggle("Stretch resolution","Stretch");number("Stretch factor","StretchRes",.5,1);toggle("First person body","FPerson");finish();end;endCategory()
 for _,entry in ipairs(menuBindings or {}) do
  Root.registerAction(entry.anchor,entry.id,entry.label,entry.get,entry.invoke,entry.valid,"Controls/"..entry.id,entry.state)
 end
 selectCategory("Character")
 local height=637
 parent.CanvasSize=UDim2.fromOffset(0,height)
 local function cleanup()
  if closed then return end
  pcall(Root.hotkeyReleaseAll);pcall(closePopup);pcall(cancelDrag);pcall(closeAdvanced);if Root.bundleInspectorClose then pcall(Root.bundleInspectorClose) end;pcall(offAll)
  closed=true;Root:Clean()
 end
 local function snapshot()
  local out={}
  for _,entry in ipairs(profileFields) do
   local ok,v=pcall(entry.get)
   if not ok or (type(v)~="boolean" and type(v)~="number" and not ((entry.key=="Screen/Streamer alias" or Root.avatar.profileStrings[entry.key]) and type(v)=="string")) or (type(v)=="number" and (v~=v or math.abs(v)==math.huge)) then error("Cannot snapshot "..entry.key) end
   out[entry.key]=v
  end
  return out
 end
 local function restoreProfile(profile)
  if type(profile)~="table" then return false,"Invalid visual profile" end
  if profile["Screen/Color grade"]~=nil and profile["Screen/Grade tint mode"]==nil then
   profile=table.clone(profile);profile["Screen/Grade tint mode"]=1
  end
  -- Universal item appearance: retain Other settings, migrate older partial profiles.
  for _,suffix in ipairs({"color","custom color","custom color RGBA","material","textures","glow (%)","reflection (%)"}) do
   local key="Character/Other "..suffix
   if profile[key]==nil then
    local legacy=profile["Character/Weapon "..suffix]
    if legacy==nil then legacy=profile["Character/Pickaxe "..suffix] end
    if legacy~=nil then profile=table.clone(profile);profile[key]=legacy end
   end
  end
  Root.hotkeyReleaseAll();table.clear(Root.hotkeyActivated);Root.hotkeyPaint()
  local before=snapshot()
  local function applyProfile(values)
   -- Disable unwanted modules before changing options; then enable requested modules.
   for _,phase in ipairs({1,2,3}) do
    for _,entry in ipairs(profileFields) do
     local value=values[entry.key]
     if value~=nil and ((phase==1 and entry.toggle and value==false) or (phase==2 and not entry.toggle) or (phase==3 and entry.toggle and value~=false)) then
      local ok,err=pcall(entry.apply,value)
      if not ok then return false,entry.key..": "..tostring(err) end
     end
    end
   end
   local used={}
   for id,code in pairs(Root.hotkeys) do if used[code] then return false,"Duplicate hotkey: "..code.Name end;used[code]=id end
   for _,entry in ipairs(profileFields) do
    local want=values[entry.key]
    if want~=nil then
     local ok,actual=pcall(entry.get)
     if not ok or actual~=want then return false,entry.key..": value not applied (conflict or invalid value)" end
    end
   end
   return true
  end
  Root.avatar.BeginProfileRestore()
  local safe,ok,why=pcall(applyProfile,profile)
  if not safe or not ok then
   why=tostring(safe and why or ok)
   local rollbackSafe,restored,rollbackWhy=pcall(function()
    offAll()
    return applyProfile(before)
   end)
   if not rollbackSafe or not restored then
    pcall(offAll);why=why.."; rollback failed: "..tostring(rollbackSafe and rollbackWhy or restored)
   end
   Root.avatar.EndProfileRestore()
   report("Profile not applied: "..tostring(why));return false,why
  end
  Root.avatar.EndProfileRestore()
  return true
 end
 local function reveal(categoryName,label)
  local sc=pages[categoryName];if not sc then return end
  selectCategory(categoryName)
  for _,g in ipairs(groupsByPage[sc] or {}) do
   for _,entry in ipairs(g.rows) do
    if entry.label==label then
     if categoryName=="Inventory" and Root.inventorySelect then
      Root.inventorySelect(g)
      if entry~=g.rows[1] then Root.inventoryScroll.CanvasPosition=Vector2.new(0,math.max(0,entry.frame.Position.Y.Offset-10)) end
      return
     end
     local row=entry.owner or entry
     sc.CanvasPosition=Vector2.new(0,math.max(0,g.surface.Position.Y.Offset+row.frame.Position.Y.Offset-10))
     task.defer(function()
      if closed or not parent.Visible or activeCategory~=categoryName then return end
      if entry.owner and row.options then openAdvanced(g,row.options,row.advancedRows,row.optionsTitle) end
     end)
     return
    end
   end
  end
 end
 local function applyHudTheme()
  if closed then return end
  Root.hudColors=Root.hudPalette()
  THEME.Text=palette.ink;THEME.Error=palette.danger;THEME.SwitchOn=palette.blue
  THEME.Background=palette.base;THEME.Stroke=palette.line;THEME.Panel=palette.card
  THEME.AccentSoft=palette.blue;THEME.Muted=palette.muted
  for _,paint in ipairs(Root.themeTogglePaints or {}) do paint() end
  Root.wmTheme()
  if Root.hotkeyWidgetTheme then Root.hotkeyWidgetTheme() end
  Target.ApplyInfoTheme()
 end
  local function search(query)
   query=string.lower(tostring(query or ""));local matches={}
   for _,categoryName in ipairs(categories) do for _,g in ipairs(groupsByPage[pages[categoryName]] or {}) do
    for _,entry in ipairs(g.rows) do if query=="" or string.find(string.lower(entry.label),query,1,true) then matches[#matches+1]={category=categoryName,label=entry.label} end end
   end end
   return matches
  end
  local function unregisterBinding(id)
   if closed or not Root.hotkeyActions[id] then return end
   Root.hotkeyClear(id);Root.hotkeyActions[id]=nil;Root.hotkeyButtons[id]=nil;Root.hotkeyLabels[id]=nil;Root.hotkeyValues[id]=nil;Root.hotkeyModes[id]=nil;Root.hotkeyVisible[id]=nil
   local prefix="Controls/"..id.." ";for i=#profileFields,1,-1 do if profileFields[i].key:sub(1,#prefix)==prefix then table.remove(profileFields,i) end end
  end
  local function registerBinding(anchor,id,label,get,invoke,valid,state)
   Root.registerAction(anchor,id,label,get,invoke,valid,"Controls/"..id,state)
   anchor.MouseButton2Click:Connect(function() if not closed then Root.hotkeyMenu(anchor,id,label) end end)
   anchor.Destroying:Connect(function() if not closed then unregisterBinding(id) end end)
  end
  -- Hotkey expiry/visibility is a UI service, not a host-budget job.
  local function hotkeyTick()
   if closed then return end
   if Root.hotkeyWidgetEnabled then Root.hotkeyWidgetPaint() else for id in pairs(Root.hotkeyActivated) do Root.hotkeyActive(id) end end
  end
  local nextHotkeyUpdate=0
  Root:Give(RealRunService.Heartbeat:Connect(function()
   if closed then return end
   if not Root.hotkeyWidgetEnabled and next(Root.hotkeyActivated)==nil then return end
   local now=os.clock();if now<nextHotkeyUpdate then return end;nextHotkeyUpdate=now+.25
   local ok,err=pcall(hotkeyTick)
   if options.scheduler and options.scheduler.DiagnosticMark then options.scheduler:DiagnosticMark("NLUI.hud.hotkeys",os.clock()-now,ok) end
   if not ok and not Root.hotkeyTickError then Root.hotkeyTickError=true;warn("[NLUI hotkeys] "..tostring(err)) elseif ok then Root.hotkeyTickError=false end
  end))
  return {isKeyBound=function(key) for _,code in pairs(Root.hotkeys) do if code==key then return true end end;return false end,search=search,registerBinding=registerBinding,unregisterBinding=unregisterBinding,observe=function(model,hp,maxHp,dead) if r.visualMobObservation then r.visualMobObservation({max=maxHp},model,dead,hp) end end,confirmedHit=function() if not closed and Root.confirmedHit then Root.confirmedHit() end end,applyHudTheme=applyHudTheme,hotkeyTick=hotkeyTick,hotkeyMenu=function(anchor,id,label) Root.hotkeyMenu(anchor,id,label) end,height=height,cleanup=cleanup,hide=function() Root.hotkeyCapture=nil;closePopup();cancelDrag();closeAdvanced();if Root.bundleInspectorPanel then Root.bundleInspectorPanel.Visible=false end end,snapshot=snapshot,restoreProfile=restoreProfile,reveal=reveal,select=selectCategory}
end


NLUI.popupPosition=popupPosition
NLUI.attachVisuals=attachVisuals
NLUI.CoreHost=CoreHost
-- Low-level components: UI factory and palette are supplied by the application.
function NLUI.CreateChrome(ui,panel,Theme,palette)
    local contentBackdrop=ui("Frame",{Name="ContentBackdrop",Position=UDim2.fromOffset(240,0),Size=UDim2.fromOffset(828,760),BackgroundColor3=Theme.Content,BackgroundTransparency=.04,BorderSizePixel=0,ZIndex=1},panel)
    -- Both inner edges retain their original rounded surfaces.
    ui("UICorner",{CornerRadius=UDim.new(0,10)},contentBackdrop)
    local contentClip=ui("Frame",{Name="ContentClip",Position=UDim2.fromOffset(240,0),Size=UDim2.fromOffset(828,760),BackgroundTransparency=1,ClipsDescendants=true,BorderSizePixel=0,ZIndex=1},panel)
    contentBackdrop.Parent=contentClip;contentBackdrop.Position=UDim2.fromOffset(0,0);contentBackdrop.Size=UDim2.fromOffset(828,760)
    local navSurface=ui("Frame",{Name="NavSurface",Position=UDim2.fromOffset(0,0),
        Size=UDim2.fromOffset(240,760),BackgroundColor3=palette.rail,BackgroundTransparency=Theme.SidebarSeeThrough,
        BorderSizePixel=0,ZIndex=1},panel);
    ui("UICorner",{CornerRadius=UDim.new(0,11)},navSurface);
    local navEdgeCover=ui("Frame",{Name="NavEdge",Position=UDim2.fromOffset(223,0),
        Size=UDim2.fromOffset(23,760),BackgroundColor3=palette.rail,BackgroundTransparency=1,Visible=false,BorderSizePixel=0},panel);
    local accent=ui("Frame",{Position=UDim2.fromOffset(12,3),Size=UDim2.fromOffset(566,3),
        BorderSizePixel=0,BackgroundTransparency=1,BackgroundColor3=Color3.fromRGB(0,0,0)},panel);
    ui("UICorner",{CornerRadius=UDim.new(1,0)},accent);
    local navDivider=ui("Frame",{Name="NavDivider",Visible=false,Size=UDim2.fromOffset(0,0),BackgroundTransparency=1},panel);
    local navClip=ui("Frame",{Name="NavClip",Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(240,760),BackgroundTransparency=1,ClipsDescendants=true,BorderSizePixel=0,ZIndex=1},panel)
    navSurface.Parent=navClip;navSurface.Size=UDim2.fromOffset(240,760)
    return contentBackdrop,contentClip,navSurface,navEdgeCover,accent,navDivider,navClip
end

function NLUI.CreateControl(ui,palette,class,text,x,y,w,h,parent,textColor)
        local obj=ui(class,{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
            Font=class=="TextBox" and Enum.Font.Gotham or Enum.Font.GothamBold,
            TextSize=13,TextColor3=textColor or palette.ink,BorderSizePixel=0,ZIndex=2,
            TextXAlignment=class=="TextLabel" and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
            BackgroundTransparency=class=="TextLabel" and 1 or .14,
            BackgroundColor3=palette.field},parent);
        NLUI.ApplyTextStyle(obj,palette,class=="TextBox" and "value" or "setting")
        if class=="TextButton" or class=="TextBox" then
            ui("UICorner",{CornerRadius=UDim.new(0,7)},obj);
        end;
        -- Custom-layout consumers use this factory too; use the same more icon.
        if class=="TextButton" and (text=="×" or text=="✕") then
            obj.BackgroundTransparency=1;obj.AutoButtonColor=false
            obj:SetAttribute("LegacyCustomControl",true)
            NLUI.BindIconCaption(obj,ui)
        elseif class=="TextButton" and (text=="..." or text=="…") then NLUI.BindIconCaption(obj,ui) end
        return obj;
    end;

-- A read-only status and its adjacent action can share identical field styling.
-- Does not change class, input handling or text.
function NLUI.StyleField(ui,palette,obj)
    NLUI.ApplyTextStyle(obj,palette,"value")
    obj.TextSize=12
    obj.TextXAlignment=Enum.TextXAlignment.Center
    obj.TextYAlignment=Enum.TextYAlignment.Center
    obj.TextColor3=palette.ink
    obj.BackgroundColor3=palette.field
    obj.BackgroundTransparency=.1
    obj.BorderSizePixel=0
    local corner=obj:FindFirstChildOfClass("UICorner") or ui("UICorner",{},obj)
    corner.CornerRadius=UDim.new(0,7)
    obj:SetAttribute("LegacyCustomControl",true)
    return obj
end

function NLUI.CreateSectionSurface(ui,palette,parent,x,y,w,h)
        local card=ui("Frame",{Name="SectionSurface",Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
            BackgroundColor3=palette.card,BackgroundTransparency=0,BorderSizePixel=0,Active=false,ZIndex=1},parent)
        ui("UICorner",{CornerRadius=UDim.new(0,8)},card)
        ui("UIStroke",{Color=palette.line,Thickness=1,Transparency=.55},card)
        return card
    end

-- Generic custom-layout page factory; callers own layout and data.
function NLUI.NavigationLayout(tabCount,categoryCount,expanded)
    local out={tabs={},categories={}}
    for i=1,tabCount do out.tabs[i]=29+(i-1)*43 end
    out.header=tabCount>0 and 43+tabCount*43 or 5
    out.visuals=out.header+25
    for i=1,categoryCount do out.categories[i]=out.visuals+42+(i-1)*30 end
    out.misc=out.visuals+43+(expanded and categoryCount*30+7 or 0)
    out.canvas=math.max(594,out.misc+46)
    return out
end
function NLUI.CreatePage(ui,parent,props)
    return ui("ScrollingFrame",props,parent)
end
-- Shared navigation button factory, supports both custom and standard layouts.
function NLUI.CreateNavigationTab(ui,parent,theme,options)
    local button=options.makeButton(parent,options.x,options.y,options.activate)
    button.AutoButtonColor=false
    local corner=button:FindFirstChildOfClass("UICorner")
    if corner then corner.CornerRadius=UDim.new(0,10) end
    local parts=options.makeIcon(button,options.id,options.icon)
    local props={Name="Caption",Position=UDim2.fromOffset(49,0),Size=UDim2.fromOffset(154,38),
        BackgroundTransparency=1,Text=options.caption,Font=Enum.Font.GothamBold,TextSize=16,
        TextColor3=theme.NavText,TextXAlignment=Enum.TextXAlignment.Left,Active=false}
    if options.labelZIndex then props.ZIndex=options.labelZIndex end
    props.TextTruncate=Enum.TextTruncate.AtEnd
    local caption=ui("TextLabel",props,button)
    return button,parts,caption
end

-- Display-only sorting; storage and activation are supplied by the application.
function NLUI.SortPresets(entries,mode)
    local list=table.clone(entries)
    table.sort(list,function(a,b)
        local an,bn=a.name:lower(),b.name:lower()
        local at,bt=tonumber(a.updated) or 0,tonumber(b.updated) or 0
        if mode=="recent" or mode=="old" then
            if at~=bt then if at==0 then return false elseif bt==0 then return true end;return mode=="recent" and at>bt or mode=="old" and at<bt end
        end
        if an==bn then return a.name<b.name end
        if mode=="za" then return an>bn end
        return an<bn
    end)
    return list
end
function NLUI.OpenPresets(ui,control,palette,optionUI,profileButton,api,profileCaption,visualSnapshot,popupItem,refreshNavigation,loadNow,translate)
            translate=translate or function(v) return v end
            optionUI.open(profileButton,"Presets",380,nil,function(p)
                local width=368
                local query=control("TextBox","",12,44,182,30,p)
                query:SetAttribute("NLUI_PlaceholderKey","Search presets");query.PlaceholderText=translate("Search presets");query.ClearTextOnFocus=false
                local sortButton=control("TextButton","Sort  ›",202,44,62,30,p)
                local create=control("TextButton","",272,44,84,30,p)
                local newCaption=control("TextLabel","New",20,0,62,30,create);newCaption.TextXAlignment=Enum.TextXAlignment.Center;newCaption.TextYAlignment=Enum.TextYAlignment.Center;newCaption.FontFace=create.FontFace;newCaption.Active=false
                local newGlyph=NLUI.IconImage(ui,create,"plus",create.TextColor3,0,.5,12)
                newGlyph.Position=UDim2.new(0,14,.5,0)
                create:GetPropertyChangedSignal("TextColor3"):Connect(function() newGlyph.ImageColor3=create.TextColor3;newCaption.TextColor3=create.TextColor3 end)
                local autoSave=control("TextButton","",298,7,26,24,p)
                autoSave:SetAttribute("LegacyCustomControl",true);autoSave.BackgroundTransparency=1;autoSave.AutoButtonColor=false
                local uri=NLUI._popupIconAsset("autosave_glyph_v107")
                local haloUri=uri and NLUI._popupIconAsset("autosave_halo_v107")
                autoSave:SetAttribute("LegacyFixedColor",true)
                local saveHalo=ui("ImageLabel",{Name="AutoSaveHalo",Position=UDim2.fromOffset(1,0),Size=UDim2.fromOffset(24,24),BackgroundTransparency=1,Image=haloUri or "",ImageColor3=palette.blue,Visible=false,Active=false,ZIndex=autoSave.ZIndex+1},autoSave)
                local saveIcon=ui("ImageLabel",{Name="AutoSaveIcon",Position=UDim2.fromOffset(2,1),Size=UDim2.fromOffset(22,22),BackgroundTransparency=1,Image=uri or "",ImageColor3=palette.muted,Active=false,ZIndex=autoSave.ZIndex+2},autoSave)
                local function paintSave()
                    local enabled=api.autoSaveEnabled()
                    autoSave.Text=uri and "" or (enabled and "ON" or "OFF")
                    autoSave.TextSize=10
                    autoSave:SetAttribute("AutoSaveEnabled",enabled)
                    paintAutoSaveIcon(autoSave,palette)
                end
                paintSave()
                local function saveFeedback()
                    return "Automatic Save: "..(api.autoSaveEnabled() and "On" or "Off").." · "..tostring(api.lastAutoSaveError() or api.autoSaveStatus())
                end
                local feedback=control("TextLabel",saveFeedback(),12,334,344,34,p)
                feedback.TextSize=11;feedback.TextWrapped=true
                local sc=ui("ScrollingFrame",{Name="Profiles",Position=UDim2.fromOffset(10,82),Size=UDim2.fromOffset(348,244),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=3,ScrollingDirection=Enum.ScrollingDirection.Y},p)
                local refill
                local function message(ok,msg)
                    feedback.Text=tostring(msg or "")
                    feedback.TextColor3=ok and palette.ink or palette.danger
                    profileCaption()
                end
                autoSave.MouseEnter:Connect(function() feedback.Text="Automatic Save · "..(api.autoSaveEnabled() and "On" or "Off") end)
                autoSave.MouseLeave:Connect(function() feedback.Text=saveFeedback() end)
                autoSave.Activated:Connect(function()
                    local ok,msg=api.setAutoSave(not api.autoSaveEnabled())
                    paintSave()
                    message(ok,ok and saveFeedback() or msg)
                end)
                local function nameDialog(anchor,heading,initial,action,closeParent)
                    optionUI.open(anchor,heading,130,nil,function(dlg)
                        local input=control("TextBox",initial or "",12,44,236,30,dlg)
                        input:SetAttribute("NLUI_PlaceholderKey","Profile name");input.PlaceholderText=translate("Profile name");input.ClearTextOnFocus=false
                        local done=control("TextButton","Confirm",12,84,236,30,dlg)
                        done.Activated:Connect(function()
                            local ok,msg=action(input.Text:match("^%s*(.-)%s*$"))
                            message(ok,msg)
                            if ok then optionUI.back();if closeParent then optionUI.back() end;refill() end
                        end)
                    end,{width=260})
                end
                create.Activated:Connect(function()
                    nameDialog(create,"New preset","",function(name) return api.save(name,visualSnapshot(),false) end)
                end)
                sortButton.Activated:Connect(function()
                    optionUI.open(sortButton,"Sort By",180,nil,function(m)
                        for i,entry in ipairs({{"A to Z","az"},{"Z to A","za"},{"Recently saved","recent"},{"Oldest saved","old"}}) do
                            local mode=entry[2]
                            popupItem(m,entry[1]..((api._sortMode or "az")==mode and "  •" or ""),44+(i-1)*32,function()
                                if api.setSort then local ok,why=api.setSort(mode);if not ok then message(false,why or "Sort not saved");return end else api._sortMode=mode end;optionUI.back();refill()
                            end,214)
                        end
                    end,{width=214})
                end)
                refill=function()
                    if not sc.Parent then return end
                    sc:ClearAllChildren()
                    local needle=query.Text:lower()
                    local n=0
                    for _,entry in ipairs(NLUI.SortPresets(api.list(),api._sortMode)) do
                        if needle=="" or entry.name:lower():find(needle,1,true) then
                            local name=entry.name
                            local row=ui("Frame",{Position=UDim2.fromOffset(0,n*34),Size=UDim2.fromOffset(338,32),BackgroundColor3=entry.active and palette.selection or palette.field,BackgroundTransparency=entry.active and 0 or .35,BorderSizePixel=0},sc)
                            ui("UICorner",{CornerRadius=UDim.new(0,5)},row)
                            -- Clicking the name edits it in place; the header already identifies the active preset.
                            local displayName=name..(entry.pending and "  • queued" or "")
                            local lbl=control("TextButton",displayName,9,0,289,32,row)
                            lbl.BackgroundTransparency=1;lbl.AutoButtonColor=false
                            NLUI.ApplyTextStyle(lbl,palette,"body");lbl.TextXAlignment=Enum.TextXAlignment.Left
                            lbl.TextTruncate=Enum.TextTruncate.AtEnd
                            local editor
                            lbl.Activated:Connect(function()
                                if editor then return end
                                lbl.Visible=false
                                local input=control("TextBox",name,6,3,292,26,row)
                                input.ClearTextOnFocus=false;input.TextXAlignment=Enum.TextXAlignment.Left
                                editor=input
                                local finished=false
                                local function finish(commit)
                                    if finished then return end;finished=true
                                    if not input.Parent or not row.Parent or not sc.Parent then return end
                                    local new=input.Text:match("^%s*(.-)%s*$")
                                    editor=nil;input:Destroy();lbl.Visible=true
                                    if not commit or new==name then return end
                                    local safe,ok,msg=pcall(api.rename,name,new,false)
                                    if not safe then message(false,tostring(ok));return end
                                    message(ok,msg)
                                    if ok then refill() end
                                end
                                input.FocusLost:Connect(function(enterPressed) finish(enterPressed) end)
                                task.defer(function()
                                    if input.Parent and row.Parent and not finished then
                                        input:CaptureFocus();input.CursorPosition=#name+1;input.SelectionStart=1
                                    end
                                end)
                            end)
                            local dots=control("TextButton","...",304,3,30,26,row)
                            dots.BackgroundTransparency=1
                            dots.Activated:Connect(function()
                                optionUI.open(dots,name,loadNow and 278 or 246,nil,function(m)
                                    local function act(ok,msg)
                                        message(ok,msg)
                                        if ok then optionUI.back();refill() end
                                    end
                                    popupItem(m,"Load on next launch",44,function() act(api.load(name)) end,260)
                                    if loadNow then popupItem(m,"Load now (session)",236,function() act(loadNow(name)) end,260) end
                                    popupItem(m,"Save current",76,function() act(api.save(name,visualSnapshot(),true)) end,260)
                                    popupItem(m,"Rename  ›",108,function(b)
                                        nameDialog(b,"Rename preset",name,function(new)
                                            return api.rename(name,new,false)
                                        end,true)
                                    end,260)
                                    popupItem(m,"Duplicate  ›",140,function(b)
                                        nameDialog(b,"Duplicate preset",name.." copy",function(new)
                                            return api.rename(name,new,true)
                                        end,true)
                                    end,260)
                                    popupItem(m,"Delete  ›",172,function(b)
                                        optionUI.open(b,"Delete preset?",102,nil,function(dlg)
                                            popupItem(dlg,"Confirm delete",48,function()
                                                local ok,msg=api.delete(name);message(ok,msg)
                                                if ok then optionUI.back();optionUI.back();refill() end
                                            end,230)
                                        end,{width=230})
                                    end,260)
                                    popupItem(m,"Cancel queued load",204,function() act(api.cancel()) end,260)
                                end,{width=260})
                            end)
                            n=n+1
                        end
                    end
                    sc.CanvasSize=UDim2.fromOffset(0,n*34)
                    if n==0 then
                        local msg=control("TextLabel","No matching presets",10,4,315,32,sc);msg.TextColor3=palette.muted
                    end
                    if refreshNavigation then refreshNavigation() end
                end
                local searchRevision=0
                query:GetPropertyChangedSignal("Text"):Connect(function() searchRevision+=1;local revision=searchRevision;task.delay(.08,function() if revision==searchRevision and sc.Parent then refill() end end) end);refill()
            end,{width=368,below=true})
end

-- Public extension hooks for custom-layout applications.
NLUI.ThemeFor=themeFor
NLUI.PaletteFor=paletteFor
NLUI.CreateScheduler=makeScheduler
NLUI.PopupPosition=popupPosition
NLUI.BranchAbovePosition=branchAbovePosition
NLUI.AttachVisuals=attachVisuals
NLUI.PaintAutoSaveIcon=paintAutoSaveIcon

local function emptyVisuals()
 local noop=function() end
 return {search=function() return {} end,registerBinding=noop,unregisterBinding=noop,observe=noop,confirmedHit=noop,applyHudTheme=noop,hotkeyTick=noop,hotkeyMenu=noop,cleanup=noop,hide=noop,snapshot=function() return {} end,restoreProfile=function() return true end,reveal=noop,select=noop}
end
-- New controls are opt-in; the original Grid and Custom layouts remain unchanged.
local function installWidgets(owner,tab,ctx)
 local ui,palette,label,btn,round=ctx.ui,ctx.palette,ctx.label,ctx.btn,ctx.round
 local columns,groups={},{};local page=tab.frame
 local function ensureGroups()
  if columns[1] then return end
  assert(ctx.layout~="Custom","Custom page: use low-level component factories")
  for _,child in ipairs(page:GetChildren()) do assert(not child:IsA("GuiObject"),"Create groups before adding Grid controls") end
  local grid=page:FindFirstChildOfClass("UIGridLayout");if grid then grid:Destroy() end
  for i=1,2 do
   local c=ui("Frame",{Name="Column"..i,Position=UDim2.fromOffset((i-1)*396,0),Size=UDim2.fromOffset(384,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1},page)
   ui("UIListLayout",{Padding=UDim.new(0,12),SortOrder=Enum.SortOrder.LayoutOrder},c);columns[i]=c
  end
  if ctx.oneColumn then
   columns[2].Position=UDim2.fromOffset(0,columns[1].AbsoluteSize.Y)
   columns[1]:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() columns[2].Position=UDim2.fromOffset(0,math.ceil(columns[1].AbsoluteSize.Y/math.max(.01,ctx.scale.Scale))+12) end)
  end
 end
 local function textBox(parent,initial,x,y,w,h)
  local b=ui("TextBox",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Text=tostring(initial or ""),BackgroundColor3=palette.field,TextColor3=palette.ink,BorderSizePixel=0,ClearTextOnFocus=false,Font=Enum.Font.Gotham,TextSize=13},parent);round(b,6);return b
 end
 local function choiceItems(items)
  assert(type(items)=="table" and #items>0 and #items<=200,"Expected 1–200 choices")
  local out,seen={},{};for _,v in ipairs(items) do assert(type(v)=="string" and not seen[v],"Choices must be unique strings");seen[v]=true;out[#out+1]=v end;return out
 end
 local function getDefault(o,fallback) if o.Default~=nil then return o.Default elseif o.CurrentValue~=nil then return o.CurrentValue else return fallback end end
 local function ident(o) local id=o.Id or o.Flag;assert(type(id)=="string" and id~="" and not ctx.registered[id],"Unique Id required");return id end
 function tab:CreateGroup(o)
  o=type(o)=="table" and o or {Name=o};assert(o.Column==nil or o.Column==1 or o.Column==2,"Column must be 1 or 2");ensureGroups()
  local c=columns[o.Column or 1]
  local shell=ui("Frame",{Size=UDim2.fromOffset(384,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1},c)
  ui("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},shell)
  local heading=label(shell,string.upper(tostring(o.Name or "General")),8,0,368,20,11,palette.section);heading.LayoutOrder=0
  local surface=ui("Frame",{Size=UDim2.fromOffset(384,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=palette.card,BorderSizePixel=0,LayoutOrder=1},shell);round(surface,8);owner:BindThemeRole(surface,"BackgroundColor3","card")
  ui("UIStroke",{Color=palette.line,Thickness=1,Transparency=.55},surface);ui("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder},surface)
  local g={Instance=shell,Controls={}};groups[#groups+1]=g
  local rowSerial,groupRows=0,{}
  local function paintDividers()
   local first=true
   for _,entry in ipairs(groupRows) do
    if entry.frame.Parent==surface and entry.frame.Visible then
     entry.line.Visible=not first;first=false
    end
   end
  end
  local function row(o,h)
   assert(owner.alive and shell.Parent,"Destroyed group")
   rowSerial+=1
   local f=ui("Frame",{Name="Control",LayoutOrder=rowSerial,Size=UDim2.fromOffset(384,h or 36),BackgroundTransparency=1},surface)
   local title=label(f,tostring(o.Name or o.Id or ""),12,0,208,36,13,palette.ink);NLUI.ApplyTextStyle(title,palette,"setting");title.TextTruncate=Enum.TextTruncate.AtEnd;owner:BindThemeRole(title,"TextColor3","ink")
   local line=ui("Frame",{Position=UDim2.fromOffset(11,0),Size=UDim2.new(1,-22,0,1),BackgroundColor3=palette.line,BackgroundTransparency=.55,BorderSizePixel=0,Active=false},f)
   local entry={frame=f,line=line};groupRows[#groupRows+1]=entry
   f:GetPropertyChangedSignal("Visible"):Connect(paintDividers)
   f.Destroying:Connect(function() local i=table.find(groupRows,entry);if i then table.remove(groupRows,i) end;paintDividers() end)
   paintDividers()
   ctx.searchable[#ctx.searchable+1]={tab=tab.Id,caption=title.Text,row=f,page=page,reveal=ctx.reveal}
   f.Destroying:Connect(function() for i=#ctx.searchable,1,-1 do if ctx.searchable[i].row==f then table.remove(ctx.searchable,i) end end end)
   return f,title,line
  end
  local function handle(o,f,title,valid,initial,paint,interactive,id)
   local h={Instance=f,Id=id,enabled=true,alive=true};local events={};local rec
   if id then
    ctx.register(id,cloneData(initial),valid,o.Callback,paint);rec=ctx.registered[id];rec.owner=tab.Id;rec.row=f;rec.listeners=events
   end
   local function enabled(flag)
    for _,obj in ipairs(f:GetDescendants()) do
     if obj:IsA("GuiButton") or obj:IsA("TextBox") then obj.Active=flag;obj.Selectable=flag;if obj:IsA("TextBox") then obj.TextEditable=flag end end
    end
   end
   function h:Set(value) if not self.alive or not id then return false end;return owner:set(id,value) end
   function h:Get() if id then return cloneData(owner:get(id)) end end
   function h:SetTitle(value) if not self.alive then return false end;title.Text=tostring(value);for _,e in ipairs(ctx.searchable) do if e.row==f then e.caption=title.Text end end;return true end
   function h:SetVisible(value) if not self.alive then return false end;f.Visible=value==true;return true end
   function h:SetTooltip(text)
    if not self.alive then return false end;self.Tooltip=tostring(text or "");return true
   end
   local tip,tipConnections=nil,{}
   local function clearTip()
    for _,conn in ipairs(tipConnections) do conn:Disconnect() end;table.clear(tipConnections)
    if tip then tip:Destroy();tip=nil end
   end
   f.MouseEnter:Connect(function()
    if not h.Tooltip or h.Tooltip=="" or tip or not ctx.bounds or not ctx.popup.canUse(f) then return end
    local host=ctx.bounds;local w=math.min(300,host.AbsoluteSize.X-8);if w<80 then return end
    local size=game:GetService("TextService"):GetTextSize(h.Tooltip,12,Enum.Font.Gotham,Vector2.new(w-16,1000))
    local ht=math.min(math.max(30,math.ceil(size.Y)+14),host.AbsoluteSize.Y-8);if ht<20 then return end
    tip=label(host,h.Tooltip,0,0,w,ht,12,palette.ink);tip.ZIndex=94;tip.BackgroundColor3=palette.card;tip.BackgroundTransparency=0;tip.TextWrapped=true;tip.TextTruncate=Enum.TextTruncate.AtEnd;round(tip,5)
    ui("UIPadding",{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)},tip);ui("UIStroke",{Color=palette.line,Transparency=.4},tip)
    tip.Position=popupPosition(f,host,w,ht,1,false)
    local function watch(obj,property) if obj then tipConnections[#tipConnections+1]=obj:GetPropertyChangedSignal(property):Connect(clearTip) end end
    watch(f,"Visible");watch(f,"AbsolutePosition");watch(host,"AbsoluteSize");watch(ctx.panel,"Visible");watch(page,"Visible")
   end)
   f.MouseLeave:Connect(clearTip);f.Destroying:Connect(clearTip)
   if o.Tooltip then h:SetTooltip(o.Tooltip) end
   function h:OpenPopup(heading,height,builder,width)
    if not self.alive or not self.enabled or type(builder)~="function" or not finite(height) then return false end
    ctx.popup.open(f,tostring(heading),math.clamp(height,72,520),nil,function(p) builder(p) end,{width=math.clamp(tonumber(width) or 260,180,420)});return true
   end
   function h:SetEnabled(value) if not self.alive then return false end;self.enabled=value==true;enabled(self.enabled);title.TextTransparency=self.enabled and 0 or .4;return true end
   function h:OnChanged(fn) assert(type(fn)=="function");local token={Connected=true};events[token]=fn;function token:Disconnect() self.Connected=false;events[self]=nil end;return token end
   f.Destroying:Connect(function() h.alive=false;for token in pairs(events) do token.Connected=false end;table.clear(events);if id then ctx.unregister(id) end;local at=table.find(g.Controls,h);if at then table.remove(g.Controls,at) end end)
   function h:Destroy() if self.alive then f:Destroy() end end
   g.Controls[#g.Controls+1]=h;return h
  end
  local function state(o,default,valid,h,build)
   local id=ident(o);local initial=getDefault(o,default);assert(valid(initial),"Invalid initial value for "..id)
   local f,title=row(o,h);local obj
   local function change(v) if obj and obj.alive and obj.enabled then return owner:set(id,v) end;return false end
   local ok,paint,extra=pcall(build,f,change,id)
   if not ok then f:Destroy();error(paint) end
   local good,result=pcall(handle,o,f,title,valid,initial,paint,true,id)
   if not good then f:Destroy();error(result) end
   obj=result
   if extra then local success,why=pcall(extra,obj);if not success then obj:Destroy();error(why) end end;return obj
  end
  function g:CreateToggle(o)
   return state(o,false,function(v) return type(v)=="boolean" end,36,function(f,change,id)
    local track=btn(f,"",336,9,36,18,function() change(not owner:get(id)) end);track:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(0,9);track.AutoButtonColor=false
    local knob=ui("Frame",{Size=UDim2.fromOffset(14,14),Position=UDim2.fromOffset(2,2),BackgroundColor3=palette.knobOff,BorderSizePixel=0},track);round(knob,7)
    return function(v) track.BackgroundColor3=v and palette.trackOn or palette.trackOff;knob.Position=UDim2.fromOffset(v and 20 or 2,2);knob.BackgroundColor3=v and palette.knobOn or palette.knobOff end
   end)
  end
  function g:CreateSlider(o)
   local min,max,step=o.Min or 0,o.Max or 100,o.Step or o.Increment or 1;assert(finite(min) and finite(max) and finite(step) and max>min and step>0,"Invalid slider range")
   local function valid(v) return finite(v) and v>=min and v<=max and (math.abs(v-max)<1e-8 or math.abs((v-min)/step-math.floor((v-min)/step+.5))<1e-6) end
   return state(o,min,valid,36,function(f,change,id)
    local value=label(f,"",322,7,50,22,11,palette.ink);value.TextXAlignment=Enum.TextXAlignment.Center;value.BackgroundColor3=palette.field;value.BackgroundTransparency=.1;round(value,5)
    owner:BindThemeRole(value,"BackgroundColor3","field");owner:BindThemeRole(value,"TextColor3","ink")
    local rail=btn(f,"",220,7,96,22,function() end);rail.BackgroundTransparency=1;rail.AutoButtonColor=false
    local paintSlider,base,fill,knob=sliderVisuals(ui,rail,palette,0,1)
    owner:BindThemeRole(base,"BackgroundColor3","sliderTrack")
    owner:BindThemeRole(fill,"BackgroundColor3","sliderFill")
    owner:BindThemeRole(knob,"BackgroundColor3","sliderKnob")
    local held;local UIS=ctx.UIS
    local function move(input) local w=rail.AbsoluteSize.X;if w<=0 then return end;local ratio=math.clamp((input.Position.X-rail.AbsolutePosition.X)/w,0,1);local v=ratio>=1 and max or math.clamp(min+math.floor((max-min)*ratio/step+.5)*step,min,max);change(v) end
    rail.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then held=i;move(i) end end)
    local c1=UIS.InputChanged:Connect(function(i) if held and (i==held or held.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then move(i) end end)
    local c2=UIS.InputEnded:Connect(function(i) if held and (i==held or held.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseButton1) then held=nil end end)
    local c3=UIS.WindowFocusReleased:Connect(function() held=nil end)
    f.Destroying:Connect(function() held=nil;c1:Disconnect();c2:Disconnect();c3:Disconnect() end)
    return function(v) local r=(v-min)/(max-min);value.Text=string.format("%.6g",v);paintSlider(r) end,function(h)
     NLUI.BindSliderWheel(f,{Min=min,Max=max,Step=step,MouseWheel=o.MouseWheel,Gate=rail,
      Get=function() return owner:get(id) end,Set=change,IsEnabled=function() return h.alive and h.enabled and ctx.popup.canUse(f) and not ctx.isVisualModal() end,
      IsDragging=function() return held~=nil end})
    end
   end)
  end
  local function dropdown(o,multi)
   local items=choiceItems(o.Options or o.Items)
   local function valid(v)
    if not multi then return table.find(items,v)~=nil end
    if type(v)~="table" then return false end;local seen,n={},0
    for k,x in pairs(v) do if type(k)~="number" or k%1~=0 or k<1 or k>#v or seen[x] or not table.find(items,x) then return false end;seen[x]=true;n+=1 end;return n==#v
   end
   return state(o,multi and {} or items[1],valid,36,function(f,change,id)
    local b;local function open()
     if not b.Active then return end
     local listHeight=math.min(#items,7)*26
     ctx.popup.open(b,o.Name or "Select",listHeight+8,nil,function(p)
      local sc=ui("ScrollingFrame",{Position=UDim2.fromOffset(4,4),Size=UDim2.fromOffset(144,listHeight),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.fromOffset(0,#items*26),ScrollBarThickness=#items>7 and 3 or 0,ScrollingDirection=Enum.ScrollingDirection.Y,ScrollingEnabled=#items>7},p)
      for i,item in ipairs(items) do
       local selected=multi and table.find(owner:get(id),item)~=nil or owner:get(id)==item
       local choice=ctx.control("TextButton",item..(selected and "  ✓" or ""),0,(i-1)*26,138,24,sc);choice.TextTruncate=Enum.TextTruncate.AtEnd;choice.TextSize=12;choice.BackgroundTransparency=selected and .1 or 1
       choice.Activated:Connect(function()
        if multi then local next=cloneData(owner:get(id));local k=table.find(next,item);if k then table.remove(next,k) else next[#next+1]=item end;if change(next) then choice.Text=item..(k and "" or "  ✓");choice.BackgroundTransparency=k and 1 or .1 end
        elseif change(item) then ctx.popup.back() end
       end)
      end
     end,{width=152,below=true,compact=true})
    end
    b=btn(f,"",220,7,152,22,open);b.TextTruncate=Enum.TextTruncate.AtEnd;b.TextSize=12
    return function(v) b.Text=(multi and tostring(#v).." selected" or v).."   ▾" end,function(h)
     function h:SetOptions(nextItems) if not self.alive then return false end;local next=choiceItems(nextItems);ctx.popup.close();local previous=items;items=next;local current=h:Get();if valid(current) then return true end;local fallback=multi and {} or items[1];if not h:Set(fallback) then items=previous;return false end;return true end
    end
   end)
  end
  function g:CreateDropdown(o) return dropdown(o,false) end
  function g:CreateMultiDropdown(o) return dropdown(o,true) end
  function g:CreateInput(o)
   return state(o,"",function(v) return type(v)=="string" and #v<=(o.MaxLength or 256) end,36,function(f,change,id)
    local b=textBox(f,"",220,7,152,22);b.PlaceholderText=o.Placeholder or "";b.FocusLost:Connect(function() change(b.Text);b.Text=owner:get(id) end);return function(v) b.Text=v end
   end)
  end
  function g:CreateColorPicker(o)
   local function valid(v) return type(v)=="string" and (v:match("^%x%x%x%x%x%x$") or v:match("^%x%x%x%x%x%x%x%x$"))~=nil end
   return state(o,"94A7FFFF",valid,36,function(f,change,id)
    local sw;local function open()
     ctx.popup.open(sw,o.Name or "Color",NLUI.ColorEditorHeight(true,o.Live),nil,function(p)
      local v=owner:get(id);local alpha=(tonumber(v:sub(7,8),16) or 255)/255
      NLUI.BuildColorEditor(p,ctx.ui,ctx.palette,Color3.fromRGB(tonumber(v:sub(1,2),16),tonumber(v:sub(3,4),16),tonumber(v:sub(5,6),16)),{AllowAlpha=true,Alpha=alpha,Live=o.Live~=false,OnChange=function(_,a,key) if #v==6 and a==1 then key=key:sub(1,6) end;return change(key) end,OnClose=ctx.popup.back})
     end,{width=278})
    end
    sw=btn(f,"",344,7,28,22,open);sw:SetAttribute("LegacyFixedColor",true);return function(v) sw.BackgroundColor3=Color3.fromRGB(tonumber(v:sub(1,2),16),tonumber(v:sub(3,4),16),tonumber(v:sub(5,6),16));sw.BackgroundTransparency=1-(tonumber(v:sub(7,8),16) or 255)/255 end
   end)
  end
  function g:CreateKeybind(o)
   local function valid(v) return type(v)=="string" and (v=="None" or pcall(function() assert(Enum.KeyCode[v]~=nil and v~="Unknown") end)) end
   return state(o,"None",valid,36,function(f,change,id)
    local capture=false;local b;b=btn(f,"",220,7,152,22,function() if b.Active then capture=true;b.Text="Press a key…" end end)
    local c=ctx.UIS.InputBegan:Connect(function(i,processed)
     if capture then if not b.Active then capture=false;b.Text=owner:get(id);return end;if i.UserInputType==Enum.UserInputType.Keyboard then capture=false;change(i.KeyCode==Enum.KeyCode.Escape and "None" or i.KeyCode.Name);b.Text=owner:get(id) end
     elseif not processed and b.Active and owner.alive and not ctx.UIS:GetFocusedTextBox() and i.KeyCode.Name==owner:get(id) and o.OnPressed then pcall(o.OnPressed) end
    end)
    local lost=ctx.UIS.WindowFocusReleased:Connect(function() capture=false;if f.Parent then b.Text=owner:get(id) end end);f.Destroying:Connect(function() c:Disconnect();lost:Disconnect() end);return function(v) b.Text=v end
   end)
  end
  function g:CreateButton(o) local f,title=row(o);local h;btn(f,o.Text or "Run",282,7,90,22,function() if h and h.enabled and o.Callback then pcall(o.Callback) end end);h=handle(o,f,title);return h end
  function g:CreateParagraph(o) local f,title=row(o,o.Height or 74);local l=label(f,o.Text or "",12,30,358,(o.Height or 74)-34,12,palette.muted);l.TextWrapped=true;local h=handle(o,f,title);function h:SetText(v) l.Text=tostring(v) end;return h end
  function g:CreateDivider(o) local f,title=row(o or {Name=""},18);title.Size=UDim2.fromOffset(208,18);title.TextSize=11;return handle(o or {},f,title) end
  function g:CreateProgressBar(o)
   local max=o.Max or 100;assert(finite(max) and max>0);local f,title=row(o,54);local rail=ui("Frame",{Position=UDim2.fromOffset(12,36),Size=UDim2.fromOffset(358,7),BackgroundColor3=palette.field,BorderSizePixel=0},f);round(rail,4);local fill=ui("Frame",{Size=UDim2.fromScale(0,1),BackgroundColor3=palette.blue,BorderSizePixel=0},rail);round(fill,4);local txt=label(f,"",240,0,130,36,12,palette.muted);txt.TextXAlignment=Enum.TextXAlignment.Right;local h=handle(o,f,title);local value=0
   function h:Set(v) if not self.alive or not finite(v) then return false end;value=math.clamp(v,0,max);fill.Size=UDim2.fromScale(value/max,1);txt.Text=string.format("%.6g / %.6g",value,max);return true end;function h:Get() return value end;h:Set(o.Default or 0);return h
  end
  function g:CreateStatCard(o) local f,title=row(o,76);local l=label(f,tostring(o.Value or "—"),12,30,358,38,26,palette.ink);local h=handle(o,f,title);function h:Set(v) if not self.alive then return false end;l.Text=tostring(v);return true end;return h end
  local function chart(o,bars)
   local f,title=row(o,142);local plot=ui("Frame",{Position=UDim2.fromOffset(12,34),Size=UDim2.fromOffset(358,96),BackgroundColor3=palette.field,BorderSizePixel=0,ClipsDescendants=true},f);round(plot,5);local h=handle(o,f,title);local values={};local nodes={}
   function h:SetData(data)
    if not self.alive or type(data)~="table" or #data>128 then return false end
    local lo,hi=math.huge,-math.huge;for _,v in ipairs(data) do if not finite(v) then return false end;lo=math.min(lo,v);hi=math.max(hi,v) end;if bars then lo=math.min(lo,0);hi=math.max(hi,0) end;if hi==lo then hi=lo+1 end
    values=table.clone(data);local n=bars and #data or math.max(0,#data-1)
    for i=1,n do
     local node=nodes[i];if not node then node=ui("Frame",{AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=palette.blue,BorderSizePixel=0},plot);nodes[i]=node end;node.Visible=true
     if bars then local baseline=96*(1-(0-lo)/(hi-lo));local y=96*(1-(data[i]-lo)/(hi-lo));node.Position=UDim2.fromOffset((i-.5)*358/#data,(baseline+y)/2);node.Size=UDim2.fromOffset(math.max(1,358/#data-3),math.max(1,math.abs(baseline-y)));node.Rotation=0
     else local x1,x2=(i-1)*356/(#data-1)+1,i*356/(#data-1)+1;local y1,y2=94*(1-(data[i]-lo)/(hi-lo))+1,94*(1-(data[i+1]-lo)/(hi-lo))+1;local dx,dy=x2-x1,y2-y1;node.Position=UDim2.fromOffset((x1+x2)/2,(y1+y2)/2);node.Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy)+1,2);node.Rotation=math.deg(math.atan2(dy,dx)) end
    end;for i=n+1,#nodes do nodes[i].Visible=false end;return true
   end
   function h:GetData() return table.clone(values) end;h:SetData(o.Data or {});return h
  end
  function g:CreatePerformancePanel(o)
   o=o or {};local h=g:CreateParagraph({Name=o.Name or "Performance",Text="Profiling disabled",Height=104});local base=h.SetText
   function h:Refresh() local p=owner:GetPerformanceStats();base(self,string.format("Scheduler avg %.3f ms  |  P99 %.3f ms\nPeak %.3f ms  |  Render peak %.3f ms\nJobs %d  |  Render jobs %d  |  Skipped %d\nErrors %d  |  Overruns %d",p.average*1000,p.p99*1000,p.peak*1000,p.renderPeak*1000,p.jobs,p.renderJobs,p.skipped,p.errors,p.overruns));return p end
   return h
  end
  function g:CreateLineChart(o) return chart(o,false) end
  function g:CreateBarChart(o) return chart(o,true) end
  function g:CreateConsole(o)
   local f,title=row(o,150);local sc=ui("ScrollingFrame",{Position=UDim2.fromOffset(12,34),Size=UDim2.fromOffset(358,104),BackgroundColor3=palette.field,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=3},f);local h=handle(o,f,title);local lines={};local cap=math.clamp(tonumber(o.MaxLines) or 100,1,500)
   local l=label(sc,"",5,2,342,0,12,palette.ink);l.AutomaticSize=Enum.AutomaticSize.Y;l.TextWrapped=true;l.TextYAlignment=Enum.TextYAlignment.Top;sc.AutomaticCanvasSize=Enum.AutomaticSize.Y
   function h:Append(v) if not self.alive then return false end;lines[#lines+1]=tostring(v):sub(1,1024);if #lines>cap then table.remove(lines,1) end;l.Text=table.concat(lines,"\n");return true end
   function h:Clear() if self.alive then table.clear(lines);l.Text="" end end;return h
  end
  function g:CreateTable(o) local h=g:CreateConsole(o);function h:SetRows(rows) if type(rows)~="table" or #rows>500 then return false end;self:Clear();for _,r in ipairs(rows) do if type(r)=="table" then local cells={};for _,v in ipairs(r) do cells[#cells+1]=tostring(v) end;self:Append(table.concat(cells,"   |   ")) else self:Append(r) end end;return true end;h:SetRows(o.Rows or {});return h end
  function g:CreateViewportCard(o)
   local f,title=row(o,184);local vp=ui("ViewportFrame",{Position=UDim2.fromOffset(12,34),Size=UDim2.fromOffset(358,138),BackgroundColor3=palette.field,BorderSizePixel=0},f);round(vp,6);local camera=ui("Camera",{},vp);vp.CurrentCamera=camera;local world=ui("WorldModel",{},vp);local h=handle(o,f,title)
   function h:SetModel(model) if not self.alive or typeof(model)~="Instance" or not (model:IsA("Model") or model:IsA("BasePart")) then return false end;local ok,copy=pcall(function() return model:Clone() end);if not ok or not copy then return false end;for _,d in ipairs(copy:GetDescendants()) do if d:IsA("LuaSourceContainer") then d:Destroy() end end;world:ClearAllChildren();copy.Parent=world;local cf,size;if copy:IsA("Model") then cf,size=copy:GetBoundingBox() else cf,size=copy.CFrame,copy.Size end;local radius=math.max(size.X,size.Y,size.Z,1);camera.CFrame=CFrame.lookAt(cf.Position+Vector3.new(radius*1.7,radius*.9,radius*1.7),cf.Position);return true end
   if o.Model then h:SetModel(o.Model) end;return h
  end
  shell.Destroying:Connect(function() local at=table.find(groups,g);if at then table.remove(groups,at) end end)
  function g:Destroy() if shell.Parent then shell:Destroy() end;table.clear(self.Controls) end
  function g:SetTitle(v) heading.Text=string.upper(tostring(v)) end
  function g:SetVisible(v) shell.Visible=v==true end
  return g
 end
 tab.CreateSection=tab.CreateGroup
 if not ctx.nested then
  local subTabs,subOrder,active={}, {},nil;local strip,host
  local function initSubTabs()
   if strip then return end
   assert(ctx.layout~="Custom" and not columns[1],"Use SubTabs on an empty page")
   for _,child in ipairs(page:GetChildren()) do assert(not child:IsA("GuiObject"),"Create subtabs before adding controls") end
   local grid=page:FindFirstChildOfClass("UIGridLayout");if grid then grid:Destroy() end
   page.AutomaticCanvasSize=Enum.AutomaticSize.None;page.CanvasSize=UDim2.new();page.ScrollingEnabled=false
   strip=ui("ScrollingFrame",{Size=UDim2.fromOffset(792,36),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=2,ScrollingDirection=Enum.ScrollingDirection.X},page)
   host=ui("Frame",{Position=UDim2.fromOffset(0,42),Size=UDim2.fromOffset(792,583),BackgroundTransparency=1},page)
  end
  function tab:SelectSubTab(id)
   if not subTabs[id] then return false end;active=id;for k,sub in pairs(subTabs) do sub.frame.Visible=k==id;sub.Button.BackgroundColor3=k==id and palette.selection or palette.field end;return true
  end
  function tab:CreateSubTab(o)
   o=type(o)=="table" and o or {Name=o};local id=o.Id or o.Name;assert(type(id)=="string" and id~="" and not subTabs[id],"Invalid or duplicate subtab")
   initSubTabs();local subPage=ui("ScrollingFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BorderSizePixel=0,Visible=false},host)
   local sub={Id=tab.Id,SubId=id,Name=o.Name or id,frame=subPage};subOrder[#subOrder+1]=id;subTabs[id]=sub
   sub.Button=btn(strip,sub.Name,(#subOrder-1)*126,0,120,30,function() tab:SelectSubTab(id) end);strip.CanvasSize=UDim2.fromOffset(#subOrder*126,0)
   local nested=table.clone(ctx);nested.layout="Groups";nested.nested=true;nested.reveal=function() tab:SelectSubTab(id) end;installWidgets(owner,sub,nested)
   function sub:Select() return tab:SelectSubTab(id) end
   function sub:GetPage() return subPage end
   if not active then tab:SelectSubTab(id) end;return sub
  end
  function tab:GetSubTab(id) return subTabs[id] end
  function tab:ListSubTabs() return table.clone(subOrder) end
 end
end

-- Shared, event-driven notification layout for all NLUI hosts.
NLUI.Design = {Row=36,Inset=12,ColumnGap=12,ToggleWidth=36,ToggleHeight=18,PopupRadius=7}
local noticePositions={["Top right"]=true,["Top left"]=true,["Bottom right"]=true,["Bottom left"]=true}
function NLUI.NoticePreferences(position,duration)
 return noticePositions[position] and position or "Top right",finite(duration) and math.clamp(duration,1,60) or 8
end
function NLUI.PopupScale(host,width,height,requested)
 local v=host.AbsoluteSize
 return math.max(0,math.min(requested,(v.X-8)/width,(v.Y-8)/height))
end
function NLUI.ArrangeNotices(owner,bounds)
 local pos=NLUI.NoticePreferences(owner.style.noticePosition,owner.style.noticeDuration)
 local top=pos:find("Top",1,true)~=nil;local left=pos:find("left",1,true)~=nil
 local v=bounds.AbsoluteSize;local factor=math.min(1,math.max(0,(v.X-24)/300));local total=0
 for _,f in ipairs(owner.notices) do total=total+f.Size.Y.Offset+6 end
 if total>0 then factor=math.min(factor,math.max(0,(v.Y-24)/total)) end
 local y=12
 for i=#owner.notices,1,-1 do
  local f=owner.notices[i];local sc=f:FindFirstChildOfClass("UIScale");if sc then sc.Scale=math.max(.01,factor) end
  f.AnchorPoint=Vector2.new(left and 0 or 1,top and 0 or 1)
  f.Position=UDim2.new(left and 0 or 1,left and 12 or -12,top and 0 or 1,top and y or -y)
  y=y+(f.Size.Y.Offset+6)*factor
 end
end
-- Use the existing artwork family; optional dedicated notice PNGs take priority.
function NLUI.NotificationIcon(kind,requested)
    local choices={}
    if type(requested)=="string" and requested~="" then choices[#choices+1]=requested end
    local variants={success={"notice_success","check"},error={"notice_error","close"},warning={"notice_warning","info"},arena={"notice_arena","nav_Combat"},info={"notice_info","info","list"}}
    for _,name in ipairs(variants[kind] or variants.info) do choices[#choices+1]=name end
    for _,name in ipairs(choices) do
        local asset=NLUI.GetIconAsset(name)
        if asset then return asset end
    end
    return nil
end
function NLUI.ShowNotification(ctx,value)
 local self,ui,palette,bounds,arrange=ctx.owner,ctx.ui,ctx.palette,ctx.bounds,ctx.arrange
 if not self.alive or not bounds.Parent then return end
 local o=type(value)=="table" and value or {Body=tostring(value)}
 local _,defaultDuration=NLUI.NoticePreferences(self.style.noticePosition,self.style.noticeDuration)
 local duration;if not o.Persistent then duration=finite(o.Duration) and math.clamp(o.Duration,.1,3600) or defaultDuration end
 local list=self.notices;if #list>=4 then table.remove(list,1):Destroy() end
 local function rect(p,x,y,w,h,c) return ui("Frame",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=c,BorderSizePixel=0,ZIndex=91},p) end
 local function round(p,n) ui("UICorner",{CornerRadius=UDim.new(0,n)},p) end
 local function label(p,t,x,y,w,h,sz,c)
  return ui("TextLabel",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Text=t,TextSize=sz,TextColor3=c,BackgroundTransparency=1,TextStrokeTransparency=1,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,ZIndex=91},p)
 end
 local function measure(t,size,w,maxH)
  if t=="" then return 0 end
  local ok,v=pcall(function() return game:GetService("TextService"):GetTextSize(t,size,Enum.Font.Gotham,Vector2.new(w,1000)) end)
  return math.clamp(ok and math.ceil(v.Y)+4 or size+8,size+4,maxH)
 end
 local titleText=tostring(o.Title or "NLUI");local subtitleText=tostring(o.Subtitle or "");local bodyText=tostring(o.Body or o.Text or "");local codeText=tostring(o.Code or "")
 local f=ui("Frame",{Name="NLUI_Notice",Size=UDim2.fromOffset(300,56),BackgroundColor3=palette.card,BackgroundTransparency=.04,BorderSizePixel=0,ZIndex=90},bounds);round(f,7)
 ui("UIStroke",{Color=palette.line,Thickness=1,Transparency=.35},f);ui("UIScale",{Scale=1},f)
 local color=o.Kind=="error" and palette.danger or palette.blue
 local noticeAsset=NLUI.NotificationIcon(o.Kind,o.Icon)
 if noticeAsset then
  ui("ImageLabel",{Name="NoticeIcon",Position=UDim2.fromOffset(12,10),Size=UDim2.fromOffset(16,16),BackgroundTransparency=1,Image=noticeAsset,ImageColor3=color,ScaleType=Enum.ScaleType.Fit,Active=false,ZIndex=91},f)
 end
 local titleX=noticeAsset and 34 or 12
 local title=label(f,titleText,titleX,9,260-titleX,20,13,palette.ink);title.TextTruncate=Enum.TextTruncate.AtEnd
 local subtitle=label(f,subtitleText,12,0,276,0,11,palette.muted);subtitle.TextWrapped=true
 local body=label(f,bodyText,12,0,276,0,13,palette.ink);body.TextWrapped=true;body.TextTruncate=Enum.TextTruncate.AtEnd
 local code=label(f,codeText,12,0,276,0,11,palette.danger);code.TextWrapped=true
 local track=rect(f,12,0,276,2,palette.line);round(track,1)
 local fill=rect(track,0,0,276,2,color);fill.ZIndex=92;fill.Size=UDim2.fromScale(duration and 1 or 0,1);round(fill,1)
 local function layout()
  local y=30
  for _,item in ipairs({{subtitle,11,50},{body,13,140},{code,11,50}}) do
   local obj=item[1];local h=measure(obj.Text,item[2],276,item[3]);obj.Visible=h>0
   obj.Position=UDim2.fromOffset(12,y);obj.Size=UDim2.fromOffset(276,h);if h>0 then y=y+h+3 end
  end
  track.Position=UDim2.fromOffset(12,y+2);f.Size=UDim2.fromOffset(300,y+12)
 end
 local closed=false;local tween;local handle={}
 function handle:Dismiss() if closed then return end;closed=true;if tween then tween:Cancel() end;local i=table.find(list,f);if i then table.remove(list,i) end;f:Destroy();arrange() end
 function handle:SetProgress(v) if closed or not finite(v) then return false end;if tween then tween:Cancel();tween=nil end;fill.Size=UDim2.fromScale(math.clamp(v,0,1),1);return true end
 function handle:SetBody(v) if closed then return false end;body.Text=tostring(v);layout();arrange();return true end
 local close=ui("TextButton",{Position=UDim2.fromOffset(266,6),Size=UDim2.fromOffset(24,24),Text="",BackgroundTransparency=1,AutoButtonColor=false,ZIndex=92},f)
 NLUI.IconImage(ui,close,"close",palette.muted,.5,.5,14);close.Activated:Connect(function() handle:Dismiss() end)
 f.Destroying:Connect(function() closed=true;if tween then tween:Cancel();tween=nil end end)
 layout();list[#list+1]=f;arrange()
 if duration then tween=game:GetService("TweenService"):Create(fill,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Size=UDim2.fromScale(0,1)});tween:Play();task.delay(duration,function() if not closed then handle:Dismiss() end end) end
 if not o.NoSound and self.PlayUISound then self:PlayUISound(o.Kind=="error" and "Error" or "Notify") end;return handle
end

function NLUI.new(options)
 options=table.clone(options or {});local Players=game:GetService("Players");local UIS=game:GetService("UserInputService");local RS=game:GetService("RunService")
 local player=assert(Players.LocalPlayer,"NLUI requires a client")
 options.title=options.title or options.Title;options.theme=options.theme or options.Theme;options.accent=options.accent or options.Accent
 local wantsVisuals=options.VisualEngine~=false and options.visualEngine~=false
 if wantsVisuals and NLUI._active and NLUI._active.alive then error("Unload the previous visual-enabled NLUI instance first") end
 local explicitProject=options.projectId or options.Id;local projectId=explicitProject or "default"
 assert(NLUI.ConfigPath(projectId),"Invalid project ID")
 if options.storage==nil and options.localStorage~=false and explicitProject then options.storage=NLUI.CreateLocalStorage(projectId) end
 if options.storage==false then options.storage=nil end
 assert(knownTheme(options.theme or "Graphite"),"Unknown theme")
 assert(type(options.accent or "94A7FF")=="string" and (options.accent or "94A7FF"):match("^%x%x%x%x%x%x$"),"Invalid accent")
 local parent=options.parent or player:WaitForChild("PlayerGui")
 local self={alive=true,connections={},profiles={},tabs={},style={theme=options.theme or "Graphite",accent=options.accent or "94A7FF"},settings={},values={}}
 local Theme=themeFor(self.style);local palette=paletteFor(Theme);local r={locale=options.locale or "ENG"};local scheduler=makeScheduler();options=table.clone(options);options.scheduler=scheduler;scheduler:SetProfiling(options.profiler==true)
 local fps,frameSum,frameCount=nil,0,0;options.fps=options.fps or function() return fps end
 local function connect(signal,fn) local c=signal:Connect(fn);self.connections[#self.connections+1]=c;return c end
 local audio;local soundConfig=options.UISounds or {};if type(soundConfig)~="table" then soundConfig={Enabled=soundConfig==true} end
 self.style.uiSounds=soundConfig.Enabled==true;self.style.uiVolume=math.clamp(tonumber(soundConfig.Volume) or .4,0,1)
 local soundIds={Click=soundConfig.Click or 8037925892,Notify=soundConfig.Notify or 104673402060812,Error=soundConfig.Error or 107294127858629}
 function self:PlayUISound(kind)
  if not self.alive or not self.style.uiSounds then return false end;local uri=NLUI.AudioAsset(soundIds[kind or "Click"]);if not uri then return false end
  if not audio then audio=Instance.new("Sound");audio.Name="NLUI_UIAudio";audio.Parent=game:GetService("SoundService") end
  audio:Stop();audio.SoundId=uri;audio.Volume=self.style.uiVolume;audio:Play();return true
 end
 function self:SetUISoundAsset(kind,asset)
  if soundIds[kind]==nil or not NLUI.AudioAsset(asset) then return false end;soundIds[kind]=asset;return true
 end
 function self:SetUISounds(enabled,volume) if type(enabled)~="boolean" or (volume~=nil and not finite(volume)) then return false end;self.style.uiSounds=enabled;if volume then self.style.uiVolume=math.clamp(volume,0,1) end;if not enabled and audio then audio:Stop() end;return true end
 local function localize(obj,props)
  if props and obj:IsA("TextBox") and type(props.PlaceholderText)=="string" then obj:SetAttribute("NLUI_PlaceholderKey",props.PlaceholderText);obj.PlaceholderText=NLUI.Translate(r.locale,props.PlaceholderText) end
  if props and type(props.Text)=="string" and (obj:IsA("TextLabel") or obj:IsA("TextButton")) then
   obj:SetAttribute("NLUI_TextKey",props.Text);obj.Text=NLUI.Translate(options.locale or "ENG",props.Text)
   if obj:IsA("TextButton") then obj.Activated:Connect(function() if obj.Parent and obj.Visible and obj.Active and not obj:GetAttribute("LegacyPointerOnly") and obj.Name~="PickerInput" then self:PlayUISound("Click") end end) end
  end
 end
 local family=NLUI.ResolveFontFamily(options.fontFamily)
 palette.fontFamily=family
 local function ui(class,props,parent_)
  local obj=Instance.new(class)

  for k,v in pairs(props or {}) do obj[k]=v end
  if props and props.Font and (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then
   NLUI.ApplyTextStyle(obj,palette,props.Font==Enum.Font.Gotham and "body" or "setting")
  end
  localize(obj,props);obj.Parent=parent_;if class=="TextButton" and props.Text~=nil and props.Name~="PickerInput" then NLUI.BindIconCaption(obj,ui) end;return obj
 end
 local function rect(p,x,y,w,h,c) return ui("Frame",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=c or palette.card,BorderSizePixel=0},p) end
 local function round(p,n) ui("UICorner",{CornerRadius=UDim.new(0,n)},p) end
 local function label(p,t,x,y,w,h,sz,c) return ui("TextLabel",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Text=t,TextSize=sz or 13,TextColor3=c or palette.ink,BackgroundTransparency=1,TextStrokeTransparency=1,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left},p) end
 local function btn(p,t,x,y,w,h,fn)
  local b=ui("TextButton",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Text=t,Font=Enum.Font.GothamMedium,TextSize=13,TextColor3=palette.ink,BackgroundColor3=palette.field,BorderSizePixel=0,AutoButtonColor=true},p);round(b,6);b.Activated:Connect(function() local ok,err=pcall(fn);if not ok then warn("[NLUI button] "..tostring(err)) end end);return b
 end
 local screen=ui("ScreenGui",{Name="NLUI_"..projectId,ResetOnSpawn=false,DisplayOrder=options.displayOrder or NLUI.TopDisplayOrder,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},parent)
 local bounds=ui("Frame",{BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.fromScale(1,1)},screen)
    local tvViewport=ui("ScrollingFrame",{
        Name="MenuScroll",Size=UDim2.fromScale(1,1),Position=UDim2.fromOffset(0,0),
        BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.fromOffset(0,600),
        ScrollingDirection=Enum.ScrollingDirection.Y,ScrollingEnabled=false,
        ScrollBarThickness=0,ScrollBarImageColor3=Color3.fromRGB(159,159,159),
        ClipsDescendants=true,Active=options.startHidden~=true,Visible=options.startHidden~=true},bounds);
    local panel = ui("Frame", {Name="Panel", Visible=options.startHidden~=true, Size=UDim2.fromOffset(1068,760),
        Position=UDim2.fromOffset(12,16),BackgroundColor3=Theme.Title.R<.5 and Theme.SidebarTint or rgb(10,11,16),BackgroundTransparency=.08,BorderSizePixel=0},tvViewport)
    ui("UICorner",{CornerRadius=UDim.new(0,10)},panel)
    local menuStroke=ui("UIStroke",{Color=Theme.Title.R<.5 and palette.line or Color3.new(1,1,1),Thickness=1,Transparency=.65},panel)
    local borderGradient=ui("UIGradient",{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,palette.line),ColorSequenceKeypoint.new(.5,Theme.BorderHighlight),ColorSequenceKeypoint.new(1,palette.line)})},menuStroke)
    local menuTween=game:GetService("TweenService")
    local uiMotion=TweenInfo.new(.145,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
    -- UI-only motion. One tween per target, finite lifetime, no extra frame loop.
    do
        local m={active={}}
        r.menuMotion=m
        function m.cancel(obj)
            local prev=m.active[obj]
            if prev then
                m.active[obj]=nil
                if prev.conn then prev.conn:Disconnect() end
                prev.tween:Cancel();prev.tween:Destroy()
            end
        end
        function m.to(obj,seconds,goal,instant)
            if not obj.Parent then m.cancel(obj);return end
            local prev=m.active[obj]
            if prev and not instant and not r.uiMotionDisabled then
                local same=true
                for k,v in pairs(goal) do if prev.goal[k]~=v then same=false;break end end
                if same then for k in pairs(prev.goal) do if goal[k]==nil then same=false;break end end end
                if same then return end
            end
            m.cancel(obj)
            if instant or r.uiMotionDisabled then
                for k,v in pairs(goal) do obj[k]=v end
                return
            end
            local tween=menuTween:Create(obj,TweenInfo.new(seconds,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),goal)
            local record={tween=tween,goal=goal};m.active[obj]=record
            record.conn=tween.Completed:Connect(function()
                if m.active[obj]~=record then return end
                m.active[obj]=nil;record.conn:Disconnect();tween:Destroy()
            end)
            tween:Play()
        end
        function m.finishAll()
            local pending={}
            for obj,rec in pairs(m.active) do pending[#pending+1]={obj,rec.goal} end
            for _,entry in ipairs(pending) do
                m.cancel(entry[1])
                if entry[1].Parent then
                    for k,v in pairs(entry[2]) do entry[1][k]=v end
                end
            end
        end
        -- Keep the UI in native-resolution Frames. Never move a live hit target
        -- or render a whole page into an offscreen CanvasGroup texture.
        function m.cancelPopup(obj)
            if not obj then return end
            m.cancel(obj)
            local stroke=obj:FindFirstChildOfClass("UIStroke")
            if stroke then m.cancel(stroke) end
        end
        function m.enterPopup(obj)
            if r.uiMotionDisabled then return end
            local stroke=obj:FindFirstChildOfClass("UIStroke")
            if not stroke then return end
            local rest=stroke.Transparency
            stroke.Transparency=math.min(1,rest+.35)
            m.to(stroke,.11,{Transparency=rest})
        end
        function m.window(open)
            m.finishAll()
            panel.Visible=open
            tvViewport.Visible=open;tvViewport.Active=open
            if open and not r.uiMotionDisabled then
                local rest=menuStroke.Transparency
                menuStroke.Transparency=math.min(1,rest+.22)
                m.to(menuStroke,.12,{Transparency=rest})
            end
        end
        function m.cleanup()
            local pending={}
            for obj in pairs(m.active) do pending[#pending+1]=obj end
            for _,obj in ipairs(pending) do m.cancel(obj) end
            if r.menuMotion==m then r.menuMotion=nil end
        end
    end
    local contentBackdrop,contentClip,rail,navEdgeCover,accent,navDivider,navClip=NLUI.CreateChrome(ui,panel,Theme,palette)
    local emblem=ui("Frame",{Name="BrandMark",Position=UDim2.fromOffset(18,19),Size=UDim2.fromOffset(38,38),BackgroundColor3=Theme.BrandSurface,BorderSizePixel=0},panel)
    ui("UICorner",{CornerRadius=UDim.new(0,8)},emblem)
    ui("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="NL",Font=Enum.Font.GothamBold,TextSize=18,TextColor3=Theme.BrandText},emblem)
    local brand = ui("TextLabel", {Active=true, Size=UDim2.fromOffset(164,28),Position=UDim2.fromOffset(66,16),
        Text=options.title or "NL UI", TextColor3=palette.ink,Font=Enum.Font.GothamBold,
        TextSize=21, BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left}, panel);
    local brandGradient=ui("UIGradient",{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Theme.BrandGradientEdge),ColorSequenceKeypoint.new(.55,Theme.Title.R<.5 and Theme.BrandText or Color3.new(1,1,1)),ColorSequenceKeypoint.new(1,Theme.BrandGradientEdge)})},brand)
    ui("TextLabel",{Position=UDim2.fromOffset(66,43),Size=UDim2.fromOffset(160,18),
        Text=options.displayVersion or NLUI.Version,TextColor3=palette.muted,Font=Enum.Font.Gotham,
        TextSize=12,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left},panel)
    local title = ui("TextLabel", {Name="PageTitle",Size=UDim2.fromOffset(440,36),Position=UDim2.fromOffset(250,24),
        Text="Visuals",TextColor3=palette.ink,Font=Enum.Font.GothamBold,
        TextSize=19,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left},panel);
    -- Read-only reactive telemetry, sampled only during the existing UI repaint.
    ui("Frame",{Name="HeaderLine",Position=UDim2.fromOffset(246,80),Size=UDim2.fromOffset(812,2),BackgroundColor3=Theme.Line,BorderSizePixel=0},panel)
    local gameplayHeader=ui("TextLabel",{Name="NavGroup",Position=UDim2.fromOffset(26,88),Size=UDim2.fromOffset(180,20),Text="GAMEPLAY",TextSize=12,TextColor3=Theme.NavHeader,BackgroundTransparency=1,Font=Enum.Font.GothamMedium,TextXAlignment=Enum.TextXAlignment.Left},panel)
    local customizationHeader=ui("TextLabel",{Name="AppearanceGroup",Position=UDim2.fromOffset(26,255),Size=UDim2.fromOffset(180,20),Text="CUSTOMIZATION",TextSize=12,TextColor3=Theme.NavHeader,BackgroundTransparency=1,Font=Enum.Font.GothamMedium,TextXAlignment=Enum.TextXAlignment.Left},panel)

 local scale=ui("UIScale",{Scale=1},panel)
 local content=ui("Frame",{Position=UDim2.fromOffset(250,87),Size=UDim2.fromOffset(812,625),BackgroundTransparency=1,ClipsDescendants=true},panel)
 local profile=ui("TextButton",{Text="",Position=UDim2.fromOffset(12,688),Size=UDim2.fromOffset(216,58),BackgroundColor3=palette.selection,BackgroundTransparency=1,AutoButtonColor=false,BorderSizePixel=0},panel);round(profile,6)
 local profileArrow=label(profile,"",188,0,22,58,23,palette.ink);NLUI.IconImage(ui,profileArrow,"chevron",palette.ink,.5,.5,15)
 connect(profile.MouseEnter,function() profile.BackgroundTransparency=.65 end)
 connect(profile.MouseLeave,function() profile.BackgroundTransparency=1 end)
 local profileAvatar=ui("ImageLabel",{Position=UDim2.fromOffset(9,11),Size=UDim2.fromOffset(40,40),BackgroundTransparency=1,Image="",ScaleType=Enum.ScaleType.Crop},profile);round(profileAvatar,20)
 local profileLetter=label(profile,"",9,11,40,40,17,palette.ink);profileLetter.TextXAlignment=Enum.TextXAlignment.Center
 local profileName=label(profile,"",58,9,145,23,13,palette.ink);profileName.TextTruncate=Enum.TextTruncate.AtEnd
 local profileUser=label(profile,"",58,32,145,20,11,palette.muted);profileUser.TextTruncate=Enum.TextTruncate.AtEnd
 local private=false
 local function profileFallback() profileLetter.Visible=private or profileAvatar.Image=="" end
 r.streamerProfilePaint=function(active,alias)
  private=active==true
  profileName.Text=private and (alias or "Streamer") or player.DisplayName
  profileUser:SetAttribute("NLUI_TextKey",private and "Hidden identity" or "Interface settings");profileUser.Text=NLUI.Translate(r.locale,private and "Hidden identity" or "Interface settings")
  profileLetter.Text=string.sub(profileName.Text,1,1)
  profileAvatar.Image=private and "" or string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=100&h=100",player.UserId)
  profileFallback()
 end
 connect(profileAvatar:GetPropertyChangedSignal("IsLoaded"),profileFallback)
 r.streamerProfilePaint(false)
    local function recolorIcon(parts,color)
        for _,part in ipairs(parts) do part.ImageColor3=color end
    end
 local function navIcon(parent,name,icon)
  local asset=icon
  if type(asset)=="number" and asset>0 then asset="rbxassetid://"..tostring(asset) end
  if type(asset)~="string" or not (asset:match("^rbxassetid://%d+$") or asset:match("^rbxasset://")) then asset=NLUI.GetIconAsset("nav_"..(name=="Misc" and "Settings" or name)) end
  return {ui("ImageLabel",{Name="NavIcon",Position=UDim2.fromOffset(15,8),Size=UDim2.fromOffset(22,22),BackgroundTransparency=1,Image=asset or "",ImageColor3=Theme.NavIcon,ScaleType=Enum.ScaleType.Fit,Active=false,ZIndex=parent.ZIndex+1},parent)}
 end
 local search=ui("TextBox",{Position=UDim2.fromOffset(770,24),Size=UDim2.fromOffset(124,30),BackgroundTransparency=1,Text="",PlaceholderText="Search",TextColor3=palette.ink,PlaceholderColor3=palette.muted,Font=Enum.Font.Gotham,TextSize=13,ClearTextOnFocus=false,Visible=false,ZIndex=4},panel)
 local searchButton=btn(panel,"",1026,24,32,30,function() end);searchButton.BackgroundTransparency=1;searchButton.AutoButtonColor=false
 NLUI.IconImage(ui,searchButton,"search",palette.muted,.5,.5,16)
 local openSettings,closeSettings,fit,applyGlass,optionUI
 local profileButton=btn(panel,"Default   ›",450,24,300,30,function() if openSettings then openSettings("presets") end end);profileButton.TextXAlignment=Enum.TextXAlignment.Left;ui("UIPadding",{PaddingLeft=UDim.new(0,12)},profileButton)
 local primary=btn(panel,"Start",900,24,114,30,function() if self.values.on~=nil then self:set("on",not self.values.on) end end);primary.Visible=false
 local visualPage=ui("ScrollingFrame",{Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(812,625),BackgroundTransparency=1,CanvasSize=UDim2.fromOffset(0,637),ScrollBarThickness=0,BorderSizePixel=0,ScrollingEnabled=false},content)
 local misc=rect(content,0,0,812,625,palette.base);misc.BackgroundTransparency=1;misc.Visible=false
 local nav,categoryButtons,tabLabels,tabIcons={}, {}, {}, {};local appOrder={}
 local navScroll=ui("ScrollingFrame",{Name="Navigation",Position=UDim2.fromOffset(0,83),Size=UDim2.fromOffset(240,594),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.fromOffset(0,594),ScrollBarThickness=0,ScrollingEnabled=false,ScrollingDirection=Enum.ScrollingDirection.Y,ZIndex=2},panel)
 gameplayHeader.Parent=navScroll;customizationHeader.Parent=navScroll;gameplayHeader.Position=UDim2.fromOffset(26,5)
 local selection="Visuals";local activeCategory="Character";local categoryNames={"Character","Inventory","World","Target","Effects","Screen","Camera"};local visual
 local function layoutNav()
  local n=#appOrder;gameplayHeader.Visible=n>0
  local count=0
  for _,name in ipairs(categoryNames) do if categoryButtons[name] then count+=1 end end
  local positions=NLUI.NavigationLayout(n,count,selection=="Visuals")
  for i,name in ipairs(appOrder) do nav[name].Position=UDim2.fromOffset(12,positions.tabs[i]) end
  customizationHeader.Position=UDim2.fromOffset(26,positions.header)
  nav.Visuals.Position=UDim2.fromOffset(12,positions.visuals)
  local k=0
  for _,name in ipairs(categoryNames) do local button=categoryButtons[name];if button then k+=1;button.Position=UDim2.fromOffset(40,positions.categories[k]) end end
  nav.Misc.Position=UDim2.fromOffset(12,wantsVisuals and positions.misc or positions.visuals)
  navScroll.CanvasSize=UDim2.fromOffset(0,positions.canvas)
  navScroll.ScrollingEnabled=positions.canvas>594
  navScroll.ScrollBarThickness=positions.canvas>594 and 3 or 0
  local y=math.clamp(navScroll.CanvasPosition.Y,0,math.max(0,positions.canvas-594))
  if navScroll.CanvasPosition.Y~=y then navScroll.CanvasPosition=Vector2.new(0,y) end
 end
 local function revealNav(name)
  local button=nav[name];if not button then return end
  local top=button.Position.Y.Offset;local bottom=top+button.Size.Y.Offset
  local y=navScroll.CanvasPosition.Y
  if top<y then y=top elseif bottom>y+594 then y=bottom-594 end
  navScroll.CanvasPosition=Vector2.new(0,math.clamp(y,0,math.max(0,navScroll.CanvasSize.Y.Offset-594)))
 end
 local function paintCategory()
  for k,b in pairs(categoryButtons) do
   b.Visible=selection=="Visuals";b.BackgroundColor3=palette.selection
   b.BackgroundTransparency=k==activeCategory and 0 or 1;b.TextColor3=k==activeCategory and Theme.NavTextActive or Theme.NavText
  end
 end
 local function choose(name,preservePopup)
  if not nav[name] or not nav[name].Visible then return end
  if closeSettings and not preservePopup then closeSettings() end
  selection=name;title.Text=tabLabels[name] and tabLabels[name].Text or name
  visualPage.Visible=name=="Visuals";misc.Visible=name=="Misc"
  for k,p in pairs(self.tabs) do p.frame.Visible=k==name end
  for k,b in pairs(nav) do
   local selected=k==name;b.BackgroundColor3=selected and palette.selection or palette.rail
   local last=b:GetAttribute("MotionSelected");b:SetAttribute("MotionSelected",selected)
   r.menuMotion.to(b,.13,{BackgroundTransparency=selected and 0 or 1},last==nil)
   tabLabels[k].TextColor3=selected and Theme.NavTextActive or Theme.NavText
   recolorIcon(tabIcons[k],selected and Theme.NavIconActive or Theme.NavIcon)
  end
  paintCategory();layoutNav();revealNav(name)
  if name~="Visuals" and visual and not preservePopup then visual.hide() end
 end
 local function makeNav(name,caption,icon)
  local b,parts,text=NLUI.CreateNavigationTab(ui,navScroll,Theme,{id=name,caption=caption,icon=icon,x=12,y=29,labelZIndex=3,
   makeButton=function(parent,x,y,activate) local button=btn(parent,"",x,y,210,38,activate);button.BackgroundTransparency=1;button.ZIndex=2;return button end,
   makeIcon=navIcon,activate=function() choose(name) end})
  tabIcons[name]=parts;tabLabels[name]=text;nav[name]=b;return b
 end
 makeNav("Visuals","Visuals");makeNav("Misc","Miscellaneous");nav.Visuals.Visible=wantsVisuals
 for _,name in ipairs(categoryNames) do
  if wantsVisuals and not (name=="Camera" and options.cameraProfile=="Overhead") then
   local b=btn(navScroll,name,40,239,182,28,function() if visual then visual.select(name) end end);b.TextXAlignment=Enum.TextXAlignment.Left;ui("UIPadding",{PaddingLeft=UDim.new(0,10)},b);b.AutoButtonColor=false;b.BackgroundTransparency=1;b.Visible=false;b.ZIndex=2;categoryButtons[name]=b
  end
 end
 connect(profile.Activated,function() if openSettings then openSettings("interface") end end)
 layoutNav()
 local oldPalette=table.clone(palette);local roleMap=setmetatable({},{__mode="k"});local explicitRoles=setmetatable({},{__mode="k"})
 local function identify(obj,props,pal)
  local roles={};for _,prop in ipairs({"BackgroundColor3","TextColor3","Color","ScrollBarImageColor3","PlaceholderColor3","ImageColor3"}) do
   if props[prop] then for k,v in pairs(pal) do if typeof(v)=="Color3" and v==props[prop] then roles[prop]=k;break end end end
  end;if next(roles) then roleMap[obj]=roles end
 end
 r.menuScrollRoot=tvViewport
 options.navigationScroll=navScroll
 options.onCreate=function(obj,props,pal) identify(obj,props,pal);localize(obj,props) end
 local rollback
 local ok,err=pcall(function() if not wantsVisuals then visual=emptyVisuals();return end;visual=attachVisuals(r,visualPage,screen,palette,bounds,function(name)
  activeCategory=name;paintCategory()
 end,function(fn) rollback=fn end,{},options) end)
 if not ok then if rollback then pcall(rollback) end;scheduler:destroy();screen:Destroy();error(err) end
 self.visual=visual
 local function refreshColors(old)
  -- Original Visuals palette is mutable; existing role bindings and HUD are refreshed together.
  for _,obj in ipairs(screen:GetDescendants()) do
   if obj:GetAttribute("AutoSaveEnabled")~=nil then
    paintAutoSaveIcon(obj,palette)
   elseif not obj:GetAttribute("LegacyFixedColor") and not obj:FindFirstAncestor("NLUIVisualOverlay") then
    local props=roleMap[obj]
    for _,p in ipairs({"BackgroundColor3","TextColor3","Color","ScrollBarImageColor3","PlaceholderColor3","ImageColor3"}) do
     local good,value=pcall(function() return obj[p] end)
     if good and typeof(value)=="Color3" then
      local explicit=explicitRoles[obj]
      local role=(p=="BackgroundColor3" and obj:GetAttribute("NLUI_BackgroundRole")) or (explicit and explicit[p])
      local k=role or props and props[p]
      if not role and (not k or old[k]~=value) then k=nil;for key,v in pairs(old) do if typeof(v)=="Color3" and v==value then k=key;break end end end
      if k then pcall(function() obj[p]=palette[k] end) end
     end
    end
   end
  end
  visual.applyHudTheme();choose(selection,true)
 end
 function self:BindThemeRole(obj,property,role)
  if typeof(obj)~="Instance" or typeof(palette[role])~="Color3" then return false end
  local ok=pcall(function() obj[property]=palette[role] end);if not ok then return false end
  explicitRoles[obj]=explicitRoles[obj] or {};explicitRoles[obj][property]=role;return true
 end
 function self:Translate(key) return NLUI.Translate(options.locale or "ENG",key) end
 function self:SetLanguage(locale)
  if locale~="ENG" and locale~="RUS" and not locales[locale] then return false end
  local old=options.locale or "ENG";local reverse={};for k,v in pairs(locales[old] or {}) do if reverse[v]==nil then reverse[v]=k else reverse[v]=false end end;options.locale=locale;r.locale=locale;self.style.locale=locale
  for _,obj in ipairs(screen:GetDescendants()) do
   if obj:IsA("TextLabel") or obj:IsA("TextButton") then
    local key=obj:GetAttribute("NLUI_TextKey")
    if key and (obj.Text==NLUI.Translate(old,key) or (obj.Text==obj:GetAttribute("NLUI_IconRenderedText") and obj:GetAttribute("NLUI_IconSourceText")==NLUI.Translate(old,key))) then obj.Text=NLUI.Translate(locale,key)
    elseif reverse[obj.Text] then local original=reverse[obj.Text];obj:SetAttribute("NLUI_TextKey",original);obj.Text=NLUI.Translate(locale,original)
    elseif locales[locale] and locales[locale][obj.Text] then obj:SetAttribute("NLUI_TextKey",obj.Text);obj.Text=NLUI.Translate(locale,obj.Text) end
   elseif obj:IsA("TextBox") then
    local key=obj:GetAttribute("NLUI_PlaceholderKey");if key then obj.PlaceholderText=NLUI.Translate(locale,key) end
   end
  end
  return true
 end
 function self:GetLanguage() return options.locale or "ENG" end
 function self:SetProfiling(value) scheduler:SetProfiling(value) end
 function self:GetPerformanceStats() return scheduler:GetStats() end
 function self:setTheme(name,accent,accentOpacity)
  if name=="Porcelain Light" then name="Porcelain" end
  if not knownTheme(name) then return false end
  if accentOpacity~=nil and (not finite(accentOpacity) or accentOpacity<0 or accentOpacity>1) then return false end
  if accent and (type(accent)~="string" or not accent:match("^%x%x%x%x%x%x$")) then return false end
  -- Finish old-color tweens before replacing the palette; otherwise their
  -- completion can overwrite the new accent with a stale color.
  if r.menuMotion then r.menuMotion.finishAll() end
  local old=table.clone(palette);self.style.theme=name
  if accentOpacity~=nil then self.style.accentOpacity=math.clamp(accentOpacity,0,1) elseif accent and accent~=self.style.accent then self.style.accentOpacity=1 end
  self.style.accent=accent or self.style.accent
  Theme=themeFor(self.style)
  for k,v in pairs(paletteFor(Theme)) do palette[k]=v end
  refreshColors(old)
  panel.BackgroundColor3=Theme.Title.R<.5 and Theme.SidebarTint or rgb(10,11,16)
  emblem.BackgroundColor3=Theme.BrandSurface;emblem:FindFirstChildOfClass("TextLabel").TextColor3=Theme.BrandText
  brandGradient.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Theme.BrandGradientEdge),ColorSequenceKeypoint.new(.55,Theme.Title.R<.5 and Theme.BrandText or Color3.new(1,1,1)),ColorSequenceKeypoint.new(1,Theme.BrandGradientEdge)})
  menuStroke.Color=Theme.Title.R<.5 and palette.line or Color3.new(1,1,1)
  borderGradient.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,palette.line),ColorSequenceKeypoint.new(.5,Theme.BorderHighlight),ColorSequenceKeypoint.new(1,palette.line)})
  gameplayHeader.TextColor3=Theme.NavHeader;customizationHeader.TextColor3=Theme.NavHeader
  contentBackdrop.BackgroundColor3=Theme.Content;rail.BackgroundColor3=Theme.SidebarTint
  if applyGlass then applyGlass(self.style.opacity) end
  return true
 end
 -- Original Interface and Presets cascades, with an application-independent profile adapter.
 self.style.locale=options.locale or "ENG";self.style.opacity=options.opacity or .96;self.style.animations=true;self.style.autoScale=false;self.style.windowScale=options.windowScale or .96;self.style.startupToast=options.startupToast~=false;r.uiMotionDisabled=false
  applyGlass=function(value)
  value=math.clamp(tonumber(value) or .96,.55,1)
  panel.BackgroundTransparency=.08;contentBackdrop.BackgroundTransparency=1-value;rail.BackgroundTransparency=math.clamp(1-value+.06,0,.50)
 end
 local function control(class,text,x,y,w,h,parent)
  local obj=NLUI.CreateControl(ui,palette,class,text,x,y,w,h,parent)
  obj.TextStrokeTransparency=1;if class=="TextBox" then obj.ClearTextOnFocus=false end;return obj
 end
 local layer=ui("Frame",{Name="OptionsPopupLayer",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=95,Visible=false},bounds)
 local stack={};local shield;local optionsScrollLock
 optionUI={}
 function optionUI.isOpen() return #stack>0 end
 function optionUI.canUse(target) return #stack==0 or target:IsDescendantOf(stack[#stack].popup) end
 local function pop()
  local entry=table.remove(stack);if entry then r.menuMotion.cancelPopup(entry.popup);entry.popup:Destroy() end
 end
 local function finish()
  if #stack==0 then
   if shield then shield:Destroy();shield=nil end;layer.Visible=false
   if optionsScrollLock then optionsScrollLock:Disconnect();optionsScrollLock=nil end
  end
 end
 function optionUI.back() pop();finish() end
 function optionUI.close() while #stack>0 do pop() end;finish() end
 function optionUI.open(anchor,heading,height,rows,custom,opts)
  opts=opts or {};local parentLevel
  for i=#stack,1,-1 do if stack[i].owner==anchor then while #stack>=i do pop() end;finish();return end;if anchor:IsDescendantOf(stack[i].popup) then parentLevel=i;break end end
  if parentLevel then while #stack>parentLevel do pop() end else optionUI.close();visual.hide() end
  local width=opts.width or 410;local v=layer.AbsoluteSize
  local factor=NLUI.PopupScale(layer,width,height,scale.Scale);if factor<=0 then return end
  layer.Visible=true
  if not optionsScrollLock then optionsScrollLock=NLUI.LockScrollFrames(tvViewport) end
  if not shield then
   shield=control("TextButton","",0,0,1,1,layer);shield.Size=UDim2.fromScale(1,1);shield.BackgroundTransparency=1;shield.ZIndex=1;shield.AutoButtonColor=false
   shield.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then optionUI.close() end end)
  end
  local position=popupPosition(anchor,layer,width,height,factor,opts.below)
  if parentLevel and opts.branchAbove then
   position=branchAbovePosition(anchor,layer,stack[parentLevel].popup,width,height,factor,opts.alignRootBottom and stack[1].popup or nil)
  elseif parentLevel and opts.edgeAligned then
   local parentPopup=stack[parentLevel].popup;local p=parentPopup.AbsolutePosition-layer.AbsolutePosition;local a=parentPopup.AbsoluteSize
   local w,h=width*factor,height*factor;local gap=6*factor;local x=p.X+a.X+gap
   if x+w>v.X-4 and p.X-w-gap>=4 then x=p.X-w-gap end
   local y=anchor.AbsolutePosition.Y-layer.AbsolutePosition.Y-(opts.raise or 0)*factor
   position=UDim2.fromOffset(math.clamp(x,4,math.max(4,v.X-w-4)),math.clamp(y,4,math.max(4,v.Y-h-4)))
  end
  local popup=ui("Frame",{Name="OptionsPopup",Position=position,Size=UDim2.fromOffset(width,height),BackgroundColor3=palette.card,BorderSizePixel=0,ZIndex=2+#stack,Active=true,ClipsDescendants=true},layer)
  ui("UIScale",{Scale=factor},popup);round(popup,opts.compact and 5 or NLUI.Design.PopupRadius);ui("UIStroke",{Color=palette.line,Thickness=1},popup)
  stack[#stack+1]={popup=popup,owner=anchor}
  if not opts.compact then
   local title=control("TextLabel",heading,14,4,width-62,30,popup);title.TextSize=15
   local close=control("TextButton","",width-36,7,26,24,popup);close.BackgroundTransparency=1;close.AutoButtonColor=false;close:SetAttribute("LegacyCustomControl",true);NLUI.IconImage(ui,close,"close",palette.muted,.5,.5,16);close.Activated:Connect(optionUI.back)
   rect(popup,10,36,width-20,1,palette.line)
  end
  local ok,err=pcall(custom,popup);if not ok then optionUI.back();warn("[NLUI menu] "..tostring(err));return end
  r.menuMotion.enterPopup(popup)
 end
 closeSettings=optionUI.close
 connect(panel:GetPropertyChangedSignal("Visible"),function() if not panel.Visible then closeSettings() end end)
 connect(bounds:GetPropertyChangedSignal("AbsoluteSize"),closeSettings)
 local function onOff(v) return NLUI.Translate(options.locale or "ENG",v and "On" or "Off") end
 local function setMenu(key,value) self.style[key]=value;return true end
 local function applyStyle(prefs) return self:setTheme(prefs.theme,prefs.accent,prefs.accentOpacity) end
 r.menuProfiles={}
 local api=r.menuProfiles
 local storage=options.storage or {}
 r.presetRecall=NLUI.CreatePresetRecall(storage)
 local function rememberPreset(name)
  local ok,why=r.presetRecall.Remember(name)
  if not ok then warn("[NLUI auto load] "..tostring(why)) end
 end
 local validName=cleanName
 local function profileCaption()
  profileButton:SetAttribute("NLUI_TextKey",not self.activePreset and "Presets   ›" or nil)
  profileButton.Text=(self.activePreset or NLUI.Translate(r.locale,"Presets")).."   ›"
 end
 profileCaption()
 local function visualSnapshot() return visual.snapshot() end
 local function callStorage(method,...)
  return safeCall(storage[method],...)
 end
 local function stored(name)
  if self.profiles[name] then return self.profiles[name] end
  if type(storage.load)~="function" then return nil,"Unknown preset" end
  local ok,p=callStorage("load",name)
  if not ok or type(p)~="table" then return nil,tostring(p or "Unknown preset") end
  return p
 end
 function api.menu() return table.clone(self.style) end
 function api.setMenu(prefs) for k,v in pairs(prefs) do self.style[k]=v end;return true end
 function api.current() return self.activePreset or "Presets" end
 function api.list()
  local list,seen={},{}
  local function add(name,updated)
   if not validName(name) or seen[name] then return end
   seen[name]=true;list[#list+1]={name=name,updated=updated,active=self.activePreset==name,pending=self.queuedPreset==name}
  end
  for name,entry in pairs(self.profiles) do add(name,entry.updated) end
  if type(storage.list)=="function" then
   local ok,entries=callStorage("list")
   if ok and type(entries)=="table" then
    for _,entry in ipairs(entries) do if type(entry)=="table" then add(entry.name,entry.updated) else add(entry) end end
   elseif not ok then self.lastSaveError=tostring(entries) end
  end
  return NLUI.SortPresets(list,api._sortMode)
 end
 local function exists(name) for _,entry in ipairs(api.list()) do if entry.name==name then return true end end;return false end
 function api.save(name,_,overwrite)
  if not validName(name) then return false,"Enter a valid preset name" end
  if not overwrite and exists(name) then return false,"Preset already exists" end
  return self:save(name)
 end
 function api.rename(name,new,duplicate)
  if not validName(name) or not validName(new) or exists(new) then return false,"Invalid or duplicate name" end
  local p,why=stored(name);if not p then return false,why end
  local copied=cloneData(p)
  if options.storage then
   local ok,result,reason=callStorage("rename",name,new,duplicate==true)
   if not ok or result~=true then return false,tostring(reason or result) end
  end
  self.profiles[new]=copied
  if not duplicate then local ok,why=r.presetRecall.Rename(name,new);if not ok then warn("[NLUI auto load] "..tostring(why)) end end
  if not duplicate then self.profiles[name]=nil;if self.activePreset==name then self.activePreset=new end;if self.queuedPreset==name then self.queuedPreset=new end end
  profileCaption();return true,duplicate and "Duplicated" or "Renamed"
 end
 function api.delete(name)
  if not validName(name) or not exists(name) then return false,"Unknown preset" end
  if options.storage then local ok,result,why=callStorage("delete",name);if not ok or result~=true then return false,tostring(why or result) end end
  local remembered,reason=r.presetRecall.Delete(name);if not remembered then warn("[NLUI auto load] "..tostring(reason)) end
  self.profiles[name]=nil;if self.activePreset==name then self.activePreset=nil end;if self.queuedPreset==name then self.queuedPreset=nil end;profileCaption();return true,"Deleted"
 end
 function api.load(name)
  if not validName(name) or not exists(name) then return false,"Unknown preset" end
  local ok,result,why=callStorage("queue",name);if ok and result==true then self.queuedPreset=name;return true,why end;return false,tostring(why or result)
 end
 function api.cancel()
  local ok,result,why=callStorage("cancel");if ok and result==true then self.queuedPreset=nil;return true,why end;return false,tostring(why or result)
 end
 function api.autoSaveEnabled() return self.autoSave==true end
 function api.setAutoSave(v)
  if type(storage.setPreference)=="function" then local ok,result,why=callStorage("setPreference","autoSave",v==true);if not ok or result~=true then return false,tostring(why or result) end end
  self.autoSave=v==true;return true
 end
 function api.lastAutoSaveError() return self.lastSaveError end
 function api.autoSaveStatus() if not self.autoSave then return "Automatic Save · Off" end;if not self.activePreset then return "Auto Save waiting for an active preset" end;return "Auto Save: "..self.activePreset.." (changes only)" end
 function api.setSort(mode)
  if not ({az=true,za=true,recent=true,old=true})[mode] then return false end
  if api._sortMode==mode then return true end
  if type(storage.setPreference)=="function" then local ok,result=callStorage("setPreference","presetSort",mode);if not ok or result~=true then return false end end
  api._sortMode=mode;return true
 end
 if type(storage.getPreference)=="function" then local ok,value=callStorage("getPreference","presetSort");if ok and ({az=true,za=true,recent=true,old=true})[value] then api._sortMode=value end;local ready,enabled=callStorage("getPreference","autoSave");if ready then self.autoSave=enabled==true end end
 if type(storage.getPending)=="function" then local ok,name=callStorage("getPending");if ok and validName(name) then self.queuedPreset=name end end
 function self:snapshot()
  local values=cloneData(self.values);for id in pairs(options.transientControls or {}) do values[id]=nil end
  return {version=1,style=cloneData(self.style),visual=visual.snapshot(),values=values}
 end
 local function validateProfile(p)
  if type(p)~="table" or p.version~=1 or type(p.style)~="table" then return false,"Invalid profile/version" end
  if not knownTheme(p.style.theme) or type(p.style.accent)~="string" or not p.style.accent:match("^%x%x%x%x%x%x$") then return false,"Invalid theme/accent" end
  if p.style.accentOpacity~=nil and (not finite(p.style.accentOpacity) or p.style.accentOpacity<0 or p.style.accentOpacity>1) then return false,"Invalid accent opacity" end
  if p.style.uiSounds~=nil and type(p.style.uiSounds)~="boolean" then return false,"Invalid uiSounds" end
  for _,k in ipairs({"uiVolume","noticeDuration"}) do if p.style[k]~=nil and not finite(p.style[k]) then return false,"Invalid "..k end end
  if p.style.noticePosition~=nil and not ({["Top right"]=true,["Top left"]=true,["Bottom right"]=true,["Bottom left"]=true})[p.style.noticePosition] then return false,"Invalid noticePosition" end
  if p.style.locale~=nil and type(p.style.locale)~="string" then return false,"Invalid locale" end
  if p.visual~=nil and type(p.visual)~="table" then return false,"Invalid visual profile" end
  if p.values~=nil and type(p.values)~="table" then return false,"Invalid values" end
  for _,key in ipairs({"opacity","windowScale"}) do if p.style[key]~=nil and not finite(p.style[key]) then return false,"Invalid "..key end end
  for _,key in ipairs({"autoScale","animations","startupToast"}) do if p.style[key]~=nil and type(p.style[key])~="boolean" then return false,"Invalid "..key end end
  for id,v in pairs(p.values or {}) do if self.values[id]~=nil and not (options.transientControls and options.transientControls[id]) and not self:ValidateValue(id,v) then return false,"Invalid control: "..id end end
  return true
 end
 local function applyProfile(p)
  local ok,why=visual.restoreProfile(p.visual or {});if not ok then return false,why end
  if not self:setTheme(p.style.theme,p.style.accent,p.style.accentOpacity or 1) then return false,"Invalid theme" end
  if p.style.opacity~=nil then self.style.opacity=math.clamp(p.style.opacity,.55,1) end
  if p.style.windowScale~=nil then self.style.windowScale=math.clamp(p.style.windowScale,.72,1.92) end
  for _,key in ipairs({"autoScale","animations","startupToast"}) do if p.style[key]~=nil then self.style[key]=p.style[key] end end
  if p.style.locale and locales[p.style.locale] then self:SetLanguage(p.style.locale) end
  local soundEnabled=p.style.uiSounds;if soundEnabled==nil then soundEnabled=self.style.uiSounds end;self:SetUISounds(soundEnabled,p.style.uiVolume)
  self:SetNotificationOptions({Duration=p.style.noticeDuration,Position=p.style.noticePosition})
  r.uiMotionDisabled=not self.style.animations;applyGlass(self.style.opacity);if fit then fit() end
  local ids={};for id in pairs(p.values or {}) do ids[#ids+1]=id end;table.sort(ids,function(a,b) return tostring(a)<tostring(b) end)
  for _,id in ipairs(ids) do if not (options.transientControls and options.transientControls[id]) and self.values[id]~=nil and not self:set(id,cloneData(p.values[id])) then return false,"Control not applied: "..id end end
  return true
 end
 function self:restore(p)
  if self.restoring then return false,"Restore already running" end
  self.restoring=true
  local safe,ok,why=pcall(transaction,function() return self:snapshot() end,validateProfile,applyProfile,p)
  self.restoring=false;if not safe then return false,tostring(ok) end;return ok,why
 end
 function self:save(name,snapshot)
  if not self.alive or not validName(name) or self.restoring then return false,"Invalid name or busy" end
  local ok,p;if snapshot then ok,p=pcall(cloneData,snapshot) else ok,p=pcall(self.snapshot,self) end;if not ok then return false,tostring(p) end;p.updated=os.time()
  if options.storage then local good,result,why=callStorage("save",name,p);if not good or result~=true then return false,tostring(why or result) end end
  self.profiles[name]=p;self.activePreset=name;rememberPreset(name);profileCaption();return true,"Saved "..name
 end
 function self:load(name)
  if not validName(name) then return false,"Invalid name" end
  local p,why=stored(name);if not p then return false,why end
  local ok,msg=self:restore(p);if ok then self.profiles[name]=cloneData(p);self.activePreset=name;rememberPreset(name);profileCaption() end;return ok,msg
 end
 function self:ApplyQueuedPreset()
  if type(storage.getPending)~="function" then return false,"No queued storage" end
  local ok,name=callStorage("getPending");if not ok or not name then return false,"No queued preset" end
  local loaded,why=self:load(name);if not loaded then return false,why end
  return api.cancel()
 end
 function self:ApplyStartupPreset()
  if self._startupPresetTried then return true end;self._startupPresetTried=true
  local name,queued=r.presetRecall.Startup(self.queuedPreset)
  if not name then return true end
  if queued then return self:ApplyQueuedPreset() end
  return self:load(name)
 end
 function self:ListPresets() return api.list() end
 function self:RenamePreset(name,new) return api.rename(name,new,false) end
 function self:DuplicatePreset(name,new) return api.rename(name,new,true) end
 function self:DeletePreset(name) return api.delete(name) end
 function self:SetPresetSort(mode) return api.setSort(mode) end


        local function popupItem(p,text,y,callback,w)
            local b=control("TextButton",text,10,y,(w or 410)-20,30,p)
            b.TextXAlignment=Enum.TextXAlignment.Left;b.BackgroundTransparency=.65
            ui("UIPadding",{PaddingLeft=UDim.new(0,9)},b)
            b.Activated:Connect(function() callback(b) end)
            return b
        end
        local function submenu(anchor,heading,choices,fn)
            optionUI.open(anchor,heading,44+#choices*32+8,nil,function(p)
                for i,entry in ipairs(choices) do
                    local v=entry
                    popupItem(p,v[1],44+(i-1)*32,function()
                        local ok,err=fn(v[2])
                        if ok~=false then optionUI.back() elseif err then warn("[NLUI menu] "..tostring(err)) end
                    end,214)
                end
            end,{width=214})
        end
        local function accentPicker(anchor,changed)
            optionUI.open(anchor,"Accent color",NLUI.ColorEditorHeight(true,true),nil,function(a)
                local hex=self.style.accent or "94A7FF";local c=Color3.fromRGB(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16))
                NLUI.BuildColorEditor(a,ui,palette,c,{AllowAlpha=true,Alpha=self.style.accentOpacity or 1,Live=true,MinCommitInterval=1/30,OnChange=function(color,alpha,value) if not setMenu("accent",value:sub(1,6)) then return false end;setMenu("accentOpacity",math.round(alpha*255)/255);applyStyle(r.menuProfiles.menu());changed(palette.blue);return true end,OnClose=optionUI.back})
            end,{width=278,branchAbove=true,alignRootBottom=true})
        end
        local music
        function self:GetMusicPlayer()
            if not self.alive or not options.Music or options.Music==false then return nil end
            if not music then music=NLUI.CreateMusicPlayer(type(options.Music)=="table" and options.Music or {}) end;return music
        end
        self._destroyMusic=function() if music then music:Destroy();music=nil end end
        local function musicMenu(anchor)
            local m=self:GetMusicPlayer();if not m then return end
            optionUI.open(anchor,"Music player",310,nil,function(p)
                local title=control("TextLabel","",12,44,240,28,p)
                local position=control("TextLabel","",12,76,240,24,p)
                local prev=control("TextButton","Previous",12,108,76,28,p);local play=control("TextButton","Play / pause",94,108,100,28,p);local nextBtn=control("TextButton","Next",200,108,64,28,p)
                local stop=control("TextButton","Stop",12,142,76,26,p);local repeatBtn=control("TextButton","Repeat",94,142,170,26,p)
                control("TextLabel","Seek (seconds)",12,176,132,25,p);local seek=control("TextBox","0",150,176,114,25,p)
                control("TextLabel","Volume",12,208,132,25,p);local volume=control("TextBox","",150,208,114,25,p)
                control("TextLabel","Speed",12,240,132,25,p);local speed=control("TextBox","",150,240,114,25,p)
                local list=control("TextButton","Tracks  ›",12,272,252,25,p)
                local alive=true;local pending=false
                local function paint()
                    if not alive then return end;local st=m:GetState();title.Text=st.Name;position.Text=string.format("%.1f / %.1f s",st.Position,st.Duration);repeatBtn.Text="Repeat · "..st.Repeat
                    if not seek:IsFocused() then seek.Text=string.format("%.1f",st.Position) end;if not volume:IsFocused() then volume.Text=tostring(math.round(st.Volume*100)) end;if not speed:IsFocused() then speed.Text=tostring(st.Speed) end
                    if st.Playing and not pending then pending=true;task.delay(.25,function() pending=false;if alive then paint() end end) end
                end
                prev.Activated:Connect(function() if #m.Tracks>0 then m:Play((m.Index-2)%#m.Tracks+1) end end);nextBtn.Activated:Connect(function() if #m.Tracks>0 then m:Play(m.Index%#m.Tracks+1) end end);play.Activated:Connect(function() m:Toggle() end);stop.Activated:Connect(function() m:Stop() end)
                repeatBtn.Activated:Connect(function() m:SetRepeat(({Off="Playlist",Playlist="Track",Track="Off"})[m.Repeat]) end)
                seek.FocusLost:Connect(function() m:Seek(tonumber(seek.Text));paint() end);volume.FocusLost:Connect(function() local n=tonumber(volume.Text);if n then m:SetVolume(n/100) end;paint() end);speed.FocusLost:Connect(function() m:SetSpeed(tonumber(speed.Text));paint() end)
                list.Activated:Connect(function() local choices={};for i,t in ipairs(m.Tracks) do choices[#choices+1]={t.Name,i} end;if #choices>0 then submenu(list,"Tracks",choices,function(i) return m:Play(i) end) end end)
                local connection=m.Changed:Connect(paint);p.Destroying:Connect(function() alive=false;connection:Disconnect() end);paint()
            end,{width=276})
        end
        local function menuSettings(anchor)
            optionUI.open(anchor or profile,"Interface",options.Music and 448 or 412,nil,function(p)
                local function item(label,value,y,callback)
                    control("TextLabel",label,16,y,202,34,p)
                    local btn=control("TextButton",value,225,y+3,169,28,p)
                    btn.Activated:Connect(function() callback(btn) end)
                    return btn
                end
                control("TextLabel","Language",16,44,202,34,p)
                local english=control("TextButton",self:GetLanguage(),225,47,169,28,p);english.Activated:Connect(function() self:SetLanguage(self:GetLanguage()=="RUS" and "ENG" or "RUS");english.Text=self:GetLanguage() end)
                item("Menu scale",self.style.autoScale and "Auto  ›" or string.format("%d%%  ›",math.floor((tonumber(self.style.windowScale) or .96)/.96*100+.5)),80,function(btn)
                    submenu(btn,"Menu scale",{{"Auto",false},{"75%",.72},{"100%",.96},{"125%",1.2},{"150%",1.44},{"175%",1.68},{"200%",1.92}},function(value)
                        if not setMenu("autoScale",value==false) then return false end
                        if value then self.style.windowScale=value;self.style.autoScale=false else self.style.autoScale=true end
                        self.dragged=false;fit()
                        optionUI.close()
                        return true
                    end)
                end)
                item("Glass tint",string.format("%d%%  ›",math.floor(r.menuProfiles.menu().opacity*100+.5)),116,function(btn)
                    submenu(btn,"Glass tint",{{"55%",.55},{"70%",.7},{"85%",.85},{"96%",.96},{"100%",1}},function(value)
                        if not setMenu("opacity",value) then return false end
                        applyGlass(value)
                        btn.Text=string.format("%d%%  ›",math.floor(value*100+.5));return true
                    end)
                end)
                item("Menu animations",r.uiMotionDisabled and "Off" or "On",152,function(btn)
                    local enable=r.uiMotionDisabled==true
                    if not setMenu("animations",enable) then return end
                    r.uiMotionDisabled=not enable;btn.Text=enable and "On" or "Off"
                    if r.uiMotionDisabled then r.menuMotion.finishAll();borderGradient.Rotation=0;brandGradient.Offset=Vector2.zero end
                end)
                item("Window position","Center",188,function() self.dragged=false;fit();optionUI.close() end)
                item("Reset window","Reset",224,function()
                    if not setMenu("autoScale",false) then return end
                    self.style.windowScale=.96;self.style.autoScale=false;self.dragged=false;fit();optionUI.close()
                end)
                item("Style","›",260,function(btn)
                    optionUI.open(btn,"Style",164,nil,function(a)
                        local prefs=r.menuProfiles.menu()
                        control("TextLabel","Theme",14,44,125,32,a)
                        local theme=control("TextButton",prefs.theme.."   ›",145,44,119,32,a)
                        local colorButton
                        theme.Activated:Connect(function()
                            local choices={{"Graphite","Graphite"},{"Charcoal","Charcoal"},{"Midnight","Midnight"},{"Porcelain (Light)","Porcelain"}};for _,name in ipairs(NLUI.ListThemes()) do if customThemes[name] then choices[#choices+1]={name,name} end end
                            submenu(theme,"Theme",choices,function(value)
                                local m=r.menuProfiles.menu()
                                if value=="Porcelain" and m.theme~="Porcelain" and m.accent=="94A7FF" then m.accent="626A79"
                                elseif value~="Porcelain" and m.theme=="Porcelain" and m.accent=="626A79" then m.accent="94A7FF" end
                                m.theme=value
                                if not r.menuProfiles.setMenu(m) then return false end
                                applyStyle(r.menuProfiles.menu());theme.Text=value.."   ›"
                                if colorButton then colorButton.BackgroundColor3=palette.blue end
                                return true
                            end)
                        end)
                        control("TextLabel","Accent color",14,82,125,32,a)
                        colorButton=control("TextButton","",232,86,28,24,a)
                        colorButton:SetAttribute("LegacyFixedColor",true);colorButton.BackgroundTransparency=0;colorButton.BackgroundColor3=palette.blue
                        colorButton.Activated:Connect(function() accentPicker(colorButton,function(c) colorButton.BackgroundColor3=c end) end)
                        local reset=control("TextButton","Reset style",14,122,250,30,a)
                        reset.Activated:Connect(function()
                            local m=r.menuProfiles.menu();m.theme="Graphite";m.accent="94A7FF";m.accentOpacity=1
                            local ok=r.menuProfiles.setMenu(m)
                            if ok then applyStyle(r.menuProfiles.menu());theme.Text="Graphite   ›";colorButton.BackgroundColor3=palette.blue else reset.Text="Save failed" end
                        end)
                    end,{width=278,branchAbove=true})
                end)
                item("Interface sounds",self.style.uiSounds and "On  ›" or "Off  ›",296,function(btn)
                    optionUI.open(btn,"Sound settings",148,nil,function(a)
                        local toggle=control("TextButton",self.style.uiSounds and "On" or "Off",12,44,240,26,a);toggle.Activated:Connect(function() self:SetUISounds(not self.style.uiSounds);toggle.Text=onOff(self.style.uiSounds);btn.Text=onOff(self.style.uiSounds).."  ›" end)
                        control("TextLabel","Volume (%)",12,78,120,26,a);local vol=control("TextBox",tostring(math.round(self.style.uiVolume*100)),140,78,112,26,a);vol.FocusLost:Connect(function() local n=tonumber(vol.Text);if n then self:SetUISounds(self.style.uiSounds,n/100) end;vol.Text=tostring(math.round(self.style.uiVolume*100)) end)
                        local test=control("TextButton","Preview",12,112,240,26,a);test.Activated:Connect(function() self:PlayUISound("Notify") end)
                    end,{width=264})
                end)
                item("Notifications","›",332,function(btn)
                    optionUI.open(btn,"Notification settings",180,nil,function(a)
                        control("TextLabel","Startup notification",12,44,162,26,a)
                        local startup=control("TextButton",onOff(self.style.startupToast),184,44,80,26,a)
                        startup.Activated:Connect(function() local v=not self.style.startupToast;if setMenu("startupToast",v) then startup.Text=onOff(v) end end)
                        control("TextLabel","Duration (seconds)",12,78,162,26,a);local dur=control("TextBox",tostring(self.style.noticeDuration),184,78,80,26,a);dur.FocusLost:Connect(function() self:SetNotificationOptions({Duration=tonumber(dur.Text)});dur.Text=tostring(self.style.noticeDuration) end)
                        local pos=control("TextButton",self.style.noticePosition,12,112,252,26,a);pos.Activated:Connect(function() submenu(pos,"Notification position",{{"Top right","Top right"},{"Bottom right","Bottom right"},{"Top left","Top left"},{"Bottom left","Bottom left"}},function(v) self:SetNotificationOptions({Position=v});pos.Text=v;return true end) end)
                        local test=control("TextButton","Preview",12,146,252,24,a);test.Activated:Connect(function() self:Notify({Title="NLUI",Body="Preview",Kind="success"}) end)
                    end,{width=276})
                end)
                if options.Music then item("Music player","›",368,musicMenu) end
                item("About","›",options.Music and 404 or 368,function(btn)
                    optionUI.open(btn,"About",126,nil,function(a)
                        control("TextLabel",(options.title or "NL UI").." / "..NLUI.Version,16,44,220,28,a)
                        control("TextLabel","Local interface / Showcase",16,78,220,28,a)
                    end,{width=260})
                end)
            end)
        end
        local function openPresets()
            NLUI.OpenPresets(ui,control,palette,optionUI,profileButton,r.menuProfiles,profileCaption,visualSnapshot,popupItem,r.gamepadRefresh,function(name) return self:load(name) end,function(v) return NLUI.Translate(r.locale,v) end)
        end

 openSettings=function(id) if id=="interface" then menuSettings(profile) elseif id=="presets" then openPresets() end end
 applyGlass(self.style.opacity)
 btn(misc,"Unload",404,28,384,32,function() if options.onUnloadRequested then options.onUnloadRequested() else self:destroy() end end)
 -- Miscellaneous: standalone controls, independent of visual presets.
 do
  r.menuKey=options.toggleKey or Enum.KeyCode.Insert
  r.menuKeyReserved=function(key) return options.toggleKey~=false and (key==r.menuKey or key==Enum.KeyCode.Insert) end
  local function getPref(key)
   if type(storage.getPreference)=="function" then local ok,v=callStorage("getPreference",key);if ok then return v end end
  end
  local function savePref(key,value)
   if type(storage.setPreference)=="function" then local ok,v,err=callStorage("setPreference",key,value);if not ok or v~=true then if self.notify then self:notify({Kind="error",Body=tostring(err or v)}) end end end
  end
  local name=getPref("menuKeyV2")
  if type(name)~="string" then
   name=getPref("menuKey")
   -- Migrate old Shift defaults once; an explicitly chosen Shift in 3.11 is still supported.
   if name=="RightShift" or name=="LeftShift" then name="Insert" end
  end
  if options.toggleKey~=false and type(name)=="string" then for _,key in ipairs(Enum.KeyCode:GetEnumItems()) do if key.Name==name and NLUI.MenuKeyAllowed(key) then r.menuKey=key;break end end end
  local surface=NLUI.CreateSectionSurface(ui,palette,misc,8,28,384,options.toggleKey==false and 85 or 157)
  local function miscLabel(title,y) label(surface,title,12,y,205,36,13,palette.ink) end
  local anti=NLUI.CreateIdleController(player,{workspace=workspace,virtualUser=function() return game:GetService("VirtualUser") end,wait=task.wait},function(err) if self.notify then self:notify({Title="Anti-AFK",Kind="error",Body=err}) end end)
  r.idleController=anti
  r.antiAfk=getPref("antiAfk")==true;anti.Set(r.antiAfk)
  miscLabel("Anti-AFK",4)
  local antiButton=btn(surface,onOff(r.antiAfk),222,7,149,28,function() r.antiAfk=not r.antiAfk;anti.Set(r.antiAfk);savePref("antiAfk",r.antiAfk);r.paintAntiAfk() end)
  r.paintAntiAfk=function() antiButton.Text=onOff(r.antiAfk) end
  local cursorPref="freeCursor_"..tostring(game.PlaceId)
  r.freeCursor=getPref(cursorPref)==true
  local cursorY=options.toggleKey==false and 40 or 114
  rect(surface,11,cursorY,362,1,palette.line);miscLabel("Free cursor",cursorY)
  local freeButton=btn(surface,onOff(r.freeCursor),222,cursorY+4,149,28,function()
   r.freeCursor=not r.freeCursor
   if r.menuCursor then r.menuCursor.SetFree(r.freeCursor) end
   savePref(cursorPref,r.freeCursor);r.paintFreeCursor()
  end)
  r.paintFreeCursor=function() freeButton.Text=onOff(r.freeCursor) end
  if options.toggleKey~=false then
   rect(surface,11,40,362,1,palette.line);miscLabel("Menu key",40)
   local keyButton=btn(surface,r.menuKey.Name,222,44,149,28,function() r.menuKeyCapture=true;r.paintMenuKey() end)
   r.paintMenuKey=function() keyButton.Text=r.menuKeyCapture and NLUI.Translate(r.locale,"Press a key") or r.menuKey.Name end
   rect(surface,11,77,362,1,palette.line);miscLabel("Reset menu key",77)
   btn(surface,"Reset",222,81,149,28,function() r.menuKeyCapture=nil;r.menuKey=options.toggleKey or Enum.KeyCode.Insert;if r.rebindMenuKeys then r.rebindMenuKeys() end;savePref("menuKeyV2",r.menuKey.Name);r.paintMenuKey() end)
   r.captureMenuKey=function(key)
    if key==Enum.KeyCode.Escape then r.menuKeyCapture=nil;r.paintMenuKey();return end
    if not NLUI.MenuKeyAllowed(key) or (visual.isKeyBound and visual.isKeyBound(key)) then keyButton.Text=NLUI.Translate(r.locale,"Key unavailable");return end
    r.menuKey=key;r.menuKeyCapture=nil;if r.rebindMenuKeys then r.rebindMenuKeys() end;savePref("menuKeyV2",key.Name);r.paintMenuKey()
   end
   connect(misc:GetPropertyChangedSignal("Visible"),function() if not misc.Visible then r.menuKeyCapture=nil;r.paintMenuKey() end end)
   connect(panel:GetPropertyChangedSignal("Visible"),function() if not panel.Visible then r.menuKeyCapture=nil;r.paintMenuKey() end end)
   connect(UIS.WindowFocusReleased,function() r.menuKeyCapture=nil;r.paintMenuKey() end)
  end
 end
 local searchableRows={}
 -- Search popup, using actual registered rows.
 local function openSearch()
  optionUI.open(searchButton,"Search settings",410,nil,function(p)
   local input=control("TextBox","",12,44,356,32,p);input.ClearTextOnFocus=false;input.PlaceholderText="Find a setting..."
   local sc=ui("ScrollingFrame",{Position=UDim2.fromOffset(10,84),Size=UDim2.fromOffset(360,314),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,CanvasSize=UDim2.new(),ScrollingDirection=Enum.ScrollingDirection.Y},p)
   local function update()
    sc:ClearAllChildren();local entries=visual.search(input.Text);local n=0
    for _,e in ipairs(entries) do local b=control("TextButton","Visuals / "..e.category.." / "..e.label,0,n*32,348,30,sc);b.TextXAlignment=Enum.TextXAlignment.Left;b.TextTruncate=Enum.TextTruncate.AtEnd;ui("UIPadding",{PaddingLeft=UDim.new(0,8)},b);b.Activated:Connect(function() optionUI.close();choose("Visuals");visual.reveal(e.category,e.label) end);n+=1 end
    for _,entry in ipairs(searchableRows) do
     local full=(tabLabels[entry.tab] and tabLabels[entry.tab].Text or entry.tab).." / "..entry.caption
     if entry.row.Parent and entry.row.Visible and full:lower():find(input.Text:lower(),1,true) then
      local b=control("TextButton",full,0,n*32,348,30,sc);b.TextXAlignment=Enum.TextXAlignment.Left;b.TextTruncate=Enum.TextTruncate.AtEnd;ui("UIPadding",{PaddingLeft=UDim.new(0,8)},b)
      b.Activated:Connect(function() optionUI.close();choose(entry.tab);if entry.reveal then entry.reveal() end;task.defer(function() if entry.row.Parent and self.tabs[entry.tab] then local page=entry.page or self.tabs[entry.tab].frame;page.CanvasPosition=Vector2.new(0,math.max(0,(entry.row.AbsolutePosition.Y-page.AbsolutePosition.Y)/math.max(.01,scale.Scale)+page.CanvasPosition.Y)) end end) end);n+=1
     end
    end
    sc.CanvasSize=UDim2.fromOffset(0,n*32);if n==0 then control("TextLabel","No matching settings",8,4,330,30,sc) end
   end
   input:GetPropertyChangedSignal("Text"):Connect(update);update()
  end,{width=380,below=true})
 end
 connect(searchButton.Activated,openSearch)
 fit=function()
  local size=bounds.AbsoluteSize;if size.X<=0 or size.Y<=0 then return end
  local maxScale=math.min(size.X*.92/1068,size.Y*.88/760)
  scale.Scale=self.style.autoScale and maxScale or math.min((self.style.windowScale or .96)*.84,maxScale)
  local w,h=1068*scale.Scale,760*scale.Scale
  local x,y=(size.X-w)*.5,(size.Y-h)*.5
  if self.dragged then x=math.clamp(panel.Position.X.Offset,0,math.max(0,size.X-w));y=math.clamp(panel.Position.Y.Offset,0,math.max(0,size.Y-h)) end
  panel.Position=UDim2.fromOffset(x,y);tvViewport.CanvasSize=UDim2.fromOffset(0,math.floor(size.Y));tvViewport.CanvasPosition=Vector2.zero
 end
 connect(bounds:GetPropertyChangedSignal("AbsoluteSize"),fit);fit()
 local launcher=btn(bounds,"",0,8,20,20,function() self:setVisible(not panel.Visible) end);launcher.BackgroundColor3=palette.card;launcher.BackgroundTransparency=.15;launcher.AutoButtonColor=false;round(launcher,4)
 launcher.AnchorPoint=Vector2.new(1,0);launcher.Position=UDim2.new(1,-6,0,6)
 local launcherIcon=NLUI.IconImage(ui,launcher,"chevron",palette.muted,.5,.5,12)
 local function paintLauncher() launcherIcon.Rotation=panel.Visible and 180 or 0 end
 connect(panel:GetPropertyChangedSignal("Visible"),paintLauncher);paintLauncher()
 -- Use the existing launcher as a native modal while either cursor mode owns input.
 do
  local gui=game:GetService("GuiService")
  local cursor=NLUI.CreateMenuCursorController({input=UIS,run=RS,
   name="NLUI_Cursor_"..game:GetService("HttpService"):GenerateGUID(false),
   systemOpen=function() return gui.MenuIsOpen end,
   setModal=function(flag) launcher.Modal=flag end})
  r.menuCursor=cursor
  local function syncCursor() cursor.Sync(panel.Visible and screen.Enabled,screen.Enabled and r.freeCursor==true) end
  r.syncMenuCursor=syncCursor
  connect(panel:GetPropertyChangedSignal("Visible"),syncCursor)
  connect(screen:GetPropertyChangedSignal("Enabled"),syncCursor)
  connect(gui:GetPropertyChangedSignal("MenuIsOpen"),syncCursor)
  connect(UIS.WindowFocusReleased,function() cursor.SetFocused(false) end)
  connect(UIS.WindowFocused,function() cursor.SetFocused(true) end)
  connect(screen.Destroying,cursor.Destroy)
  syncCursor()
  if options.toggleKey~=false then
   local ctl=NLUI.CreateMenuInputController({input=UIS,actions=game:GetService("ContextActionService"),gui=gui,
    actionName="NLUI_Menu_"..game:GetService("HttpService"):GenerateGUID(false),key=function() return r.menuKey end,
    isReserved=r.menuKeyReserved,isCapturing=function() return r.menuKeyCapture==true end,
    capture=function(key) r.captureMenuKey(key) end,toggle=function() if self.alive then self:setVisible(not panel.Visible) end end})
   r.menuInput=ctl
   local function rebind() if not ctl.Rebind() then warn("[NLUI] Menu key priority binding unavailable; using normal input") end end
   r.rebindMenuKeys=rebind;rebind()
   connect(UIS.InputBegan,ctl.InputBegan);connect(UIS.InputEnded,ctl.InputEnded)
   connect(screen.Destroying,ctl.Destroy)
  end
 end
 local drag,start,origin
 connect(brand.InputBegan,function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then drag=input;start=input.Position;origin=panel.Position end end)
 connect(UIS.InputChanged,function(input) if drag and (input==drag or input.UserInputType==Enum.UserInputType.MouseMovement) then local d=input.Position-start;self.dragged=true;panel.Position=origin+UDim2.fromOffset(d.X,d.Y) end end)
 connect(UIS.InputEnded,function(input) if input==drag then drag=nil end end)
 local grip=btn(panel,"",1042,734,20,20,function() end);grip.BackgroundTransparency=1;grip.AutoButtonColor=false
 NLUI.IconImage(ui,grip,"resize",palette.muted,.5,.5,16)
 local resizePointer,resizeStart,resizeScale
 connect(grip.InputBegan,function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
   closeSettings();drag=nil;resizePointer=input;resizeStart=input.Position;resizeScale=scale.Scale;self.style.autoScale=false;self.dragged=true
  end
 end)
 connect(UIS.InputChanged,function(input)
  if resizePointer and (input==resizePointer or (resizePointer.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement)) then
   local d=input.Position-resizeStart;local desired=resizeScale+(d.X/1068+d.Y/760)*.5
   self.style.windowScale=math.clamp(desired/.84,.72,1.92);fit()
  end
 end)
 connect(UIS.InputEnded,function(input) if input==resizePointer then resizePointer=nil end end)
 connect(UIS.WindowFocusReleased,function() drag=nil;resizePointer=nil end)

 -- Application-specific pages are registered through the library API.
 local registered={}
 local function unregister(id) local rec=registered[id];if not rec then return end;registered[id]=nil;self.values[id]=nil;visual.unregisterBinding(id);if id=="on" then primary.Visible=false end end
 function self:ValidateValue(id,value) local rec=registered[id];if not rec then return false end;local ok,result=pcall(rec.valid,value);return ok and result==true end
 function self:tab(name,icon)
  local spec=type(name)=="table" and name or {Name=name,Icon=icon}
  local caption=spec.Name or spec.Id;name=spec.Id or caption;icon=spec.Icon
  assert(type(name)=="string" and name~="" and name~="Visuals" and name~="Misc" and not self.tabs[name],"Invalid or duplicate tab")
  assert(type(caption)=="string" and caption~="","Invalid tab title")
  assert(spec.Layout==nil or spec.Layout=="Grid" or spec.Layout=="Custom" or spec.Layout=="Groups" or spec.Layout=="SubTabs","Invalid layout")
  local page=NLUI.CreatePage(ui,content,{Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(812,625),BackgroundTransparency=1,CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BorderSizePixel=0,Visible=false})
  if spec.Layout~="Custom" and spec.Layout~="Groups" and spec.Layout~="SubTabs" then ui("UIGridLayout",{CellSize=UDim2.fromOffset(384,42),CellPadding=UDim2.fromOffset(12,8),FillDirectionMaxCells=2,SortOrder=Enum.SortOrder.LayoutOrder},page) end
  local owner=self;local t={frame=page,Id=name,Name=caption};self.tabs[name]=t;appOrder[#appOrder+1]=name;makeNav(name,caption,icon);layoutNav()
  function t:GetPage() return page end
  function t:Select() return owner:selectTab(name) end
  function t:SetTitle(value) return owner:SetTabTitle(name,value) end
  function t:Move(index) return owner:MoveTab(name,index) end
  local function row(caption)
   assert(spec.Layout~="Custom" and page:FindFirstChildOfClass("UIGridLayout"),"Use CreateGroup for grouped layout or GetPage for custom layout")
   local f=NLUI.CreateSectionSurface(ui,palette,page,0,0,384,42);NLUI.ApplyTextStyle(label(f,caption,12,0,210,42,13),palette,"setting");searchableRows[#searchableRows+1]={tab=name,caption=caption,row=f};f.Destroying:Connect(function() for i=#searchableRows,1,-1 do if searchableRows[i].row==f then table.remove(searchableRows,i) end end end);return f
  end
  local function check(id,initial,valid)
   assert(type(id)=="string" and id~="" and not registered[id] and valid(initial),"Invalid control")
  end
  local function register(id,initial,valid,changed,paint)
   check(id,initial,valid);local value=cloneData(initial);paint(value)
   local rec={valid=valid,changed=changed,paint=paint,owner=name};registered[id]=rec;self.values[id]=value
  end
  function t:toggle(id,caption,initial,changed)
   check(id,initial,function(v) return type(v)=="boolean" end);local f=row(caption);local b=btn(f,"",336,9,36,18,function() owner:set(id,not owner.values[id]) end)
   b.AutoButtonColor=false;b:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(1,0)
   local knob=ui("Frame",{Size=UDim2.fromOffset(14,14),Position=UDim2.fromOffset(2,2),BackgroundColor3=palette.knobOff,BorderSizePixel=0,Active=false},b);round(knob,7)
   local function paint(v) b.BackgroundColor3=v and palette.trackOn or palette.trackOff;knob.BackgroundColor3=v and palette.knobOn or palette.knobOff;knob.Position=UDim2.fromOffset(v and 20 or 2,2)
    if id=="on" then primary.Visible=true;primary.Text=v and "Stop" or "Start" end
   end
   register(id,initial,function(v) return type(v)=="boolean" end,changed,paint)
   visual.registerBinding(b,id,caption,nil,function() return owner:set(id,not owner.values[id]) end,nil,function() return owner.values[id] end)
   if id=="on" then local c=primary.MouseButton2Click:Connect(function() visual.hotkeyMenu(primary,id,caption) end);f.Destroying:Connect(function() c:Disconnect() end) end
   registered[id].row=f;f.Destroying:Connect(function() unregister(id) end)
   return b
  end
  function t:number(id,caption,initial,min,max,changed)
   assert(finite(min) and finite(max) and min<=max,"Invalid range");check(id,initial,function(v) return finite(v) and v>=min and v<=max end);local f=row(caption);local b=ui("TextBox",{Position=UDim2.fromOffset(256,7),Size=UDim2.fromOffset(118,28),Text="",BackgroundColor3=palette.field,TextColor3=palette.ink,BorderSizePixel=0,ClearTextOnFocus=false,Font=Enum.Font.Gotham,TextSize=13},f);round(b,6)
   local function valid(v) return type(v)=="number" and v==v and v>=min and v<=max end
   register(id,initial,valid,changed,function(v) b.Text=tostring(v) end)
   b.FocusLost:Connect(function() owner:set(id,tonumber(b.Text));b.Text=tostring(owner.values[id]) end);registered[id].row=f;f.Destroying:Connect(function() unregister(id) end);return b
  end
  function t:choice(id,caption,items,initial,changed)
   assert(type(items)=="table" and #items>0,"Empty choices");items=table.clone(items);check(id,initial,function(v) return table.find(items,v)~=nil end);local f=row(caption);local b=btn(f,"",246,7,128,28,function() local i=table.find(items,owner.values[id]) or 0;owner:set(id,items[i%#items+1]) end)
   assert(#items>0,"Empty choices");register(id,initial,function(v) return table.find(items,v)~=nil end,changed,function(v) b.Text=tostring(v) end);registered[id].row=f;f.Destroying:Connect(function() unregister(id) end);return b
  end
  function t:action(caption,callback) local f=row(caption);return btn(f,"Run",280,7,94,28,callback) end
  function t:label(caption,value) local f=row(caption);local l=label(f,tostring(value or ""),220,0,154,42,12,palette.muted);l.TextXAlignment=Enum.TextXAlignment.Right;return function(v) l.Text=tostring(v) end end
  installWidgets(owner,t,{ui=ui,palette=palette,label=label,btn=btn,round=round,UIS=UIS,layout=spec.Layout,register=register,registered=registered,unregister=unregister,searchable=searchableRows,popup=optionUI,bounds=bounds,panel=panel,isVisualModal=function() return r.uiModalRoot~=nil end,control=control,scale=scale,oneColumn=options.oneColumn==true})
  function t:Destroy() return owner:RemoveTab(name) end
  return t
 end
 function self:set(id,value)
  local rec=registered[id];if not self.alive or not rec or rec.busy or not self:ValidateValue(id,value) then return false end
  if self.values[id]==value then return true end
  local copied=cloneData(value);local previous=cloneData(self.values[id]);rec.busy=true
  if rec.changed then local ok,result=pcall(rec.changed,cloneData(copied));if not ok or result==false then rec.busy=false;return false end end
  if not self.alive or registered[id]~=rec then rec.busy=false;return false end
  local ok,why=pcall(rec.paint,copied);if not ok then if rec.changed then pcall(rec.changed,cloneData(previous)) end;pcall(rec.paint,previous);rec.busy=false;warn("[NLUI paint] "..tostring(why));return false end
  self.values[id]=copied;rec.busy=false
  if rec.listeners then for _,fn in pairs(table.clone(rec.listeners)) do pcall(fn,cloneData(copied)) end end
  return true
 end
 function self:get(id) return cloneData(self.values[id]) end
 -- Read-only synchronization: never call application setters from telemetry.
 function self:syncValue(id,value)
  local rec=registered[id];if not self.alive or not rec or not self:ValidateValue(id,value) then return false end
  if self.values[id]~=value then local copied=cloneData(value);local ok=pcall(rec.paint,copied);if not ok then return false end;self.values[id]=copied end
  return true
 end
 function self:isVisible() return self.alive and panel.Visible end
 function self:selectTab(name) if self.alive and nav[name] and nav[name].Visible then choose(name);return true end;return false end
 function self:CreateTab(spec,icon) return self:tab(spec,icon) end
 function self:GetTab(id) return self.tabs[id] end
 function self:ListTabs() return table.clone(appOrder) end
 function self:GetSelectedTab() return selection end
 function self:SetTabTitle(id,value)
  local t=self.tabs[id];if not self.alive or not t or type(value)~="string" or value=="" then return false end
  t.Name=value;tabLabels[id].Text=value;if selection==id then title.Text=value end;return true
 end
 function self:MoveTab(id,index)
  local old=table.find(appOrder,id);if not self.alive or not old or type(index)~="number" or index~=index or index%1~=0 or index<1 or index>#appOrder then return false end
  table.remove(appOrder,old);table.insert(appOrder,index,id);layoutNav();revealNav(selection);return true
 end
 function self:RemoveControl(id)
  local rec=registered[id];if not rec then return false end
  closeSettings();if rec.row then rec.row:Destroy() end;unregister(id);return true
 end
 function self:RemoveTab(id)
  local t=self.tabs[id];local at=table.find(appOrder,id);if not t or not at then return false end
  closeSettings();local ids={};for key,rec in pairs(registered) do if rec.owner==id then ids[#ids+1]=key end end;for _,key in ipairs(ids) do self:RemoveControl(key) end
  for i=#searchableRows,1,-1 do if searchableRows[i].tab==id then table.remove(searchableRows,i) end end
  t.frame:Destroy();nav[id]:Destroy();nav[id]=nil;tabLabels[id]=nil;tabIcons[id]=nil;self.tabs[id]=nil;table.remove(appOrder,at)
  if selection==id then choose(appOrder[math.min(at,#appOrder)] or (wantsVisuals and "Visuals" or "Misc")) else layoutNav() end;return true
 end
 self.SelectTab=self.selectTab
 function self:setVisible(flag) if self.alive then r.menuMotion.window(flag==true);if r.syncMenuCursor then r.syncMenuCursor() end;if not panel.Visible then visual.hide();search.Text="";search.Visible=false end end end

 local nextSave=0;local previousSave,previousPreset
 local function same(a,b)
  if type(a)~=type(b) then return false end;if type(a)~="table" then return a==b end
  for k,v in pairs(a) do if not same(v,b[k]) then return false end end
  for k in pairs(b) do if a[k]==nil then return false end end;return true
 end
 function self:tick(dt,budget)
  if not self.alive or self.ticking then return end;self.ticking=true;budget=budget or .001;local start=os.clock();local safe,used=pcall(scheduler.tick,scheduler,dt,budget);self.ticking=false
  if not safe then warn("[NLUI scheduler] "..tostring(used));return end
  if not self.alive or math.max(os.clock()-start,used or 0)>=budget then return end
  local now=os.clock()
  if self.autoSave and self.activePreset and now>=nextSave and not self.savePending then nextSave=now+3;self.savePending=true;task.defer(function() local ok,err=pcall(function() if self.alive and self.autoSave and self.activePreset then local snap=self:snapshot();if previousPreset~=self.activePreset or not same(snap,previousSave) then local saved,why=self:save(self.activePreset,snap);if saved then previousSave=snap;previousPreset=self.activePreset;self.lastSaveError=nil else self.lastSaveError=tostring(why or "Save failed") end end end end);self.savePending=false;if not ok then warn("[NLUI autosave] "..tostring(err)) end end) end
 end
 function self:observe(model,hp,maxHp,dead) visual.observe(model,hp,maxHp,dead) end
 function self:confirmedHit() visual.confirmedHit() end
 self.notices={};self.style.noticePosition,self.style.noticeDuration=NLUI.NoticePreferences(options.noticePosition,options.noticeDuration)
 function self:SetNotificationOptions(o)
  o=o or {};if o.Duration~=nil and not finite(o.Duration) then return false end;if o.Position~=nil and not ({["Top right"]=true,["Top left"]=true,["Bottom right"]=true,["Bottom left"]=true})[o.Position] then return false end
  if o.Duration then self.style.noticeDuration=math.clamp(o.Duration,1,60) end;if o.Position then self.style.noticePosition=o.Position end;if self._arrangeNotices then self._arrangeNotices() end;return true
 end
 local function arrange() NLUI.ArrangeNotices(self,bounds) end
 connect(bounds:GetPropertyChangedSignal("AbsoluteSize"),arrange)
 self._arrangeNotices=arrange
 function self:notify(value)
  return NLUI.ShowNotification({owner=self,ui=ui,palette=palette,bounds=bounds,arrange=arrange},value)
 end
 function self:ShowStartupToast()
  if not self.alive or not self.style.startupToast or self._startupShown then return false end
  self._startupShown=true
  return self:notify({Title=options.title or "NLUI",Body=NLUI.Translate(r.locale,"Interface ready"),Kind="success",NoSound=true})~=nil
 end
 function self:PreloadAssets(assets,callback)
  if not self.alive then return end;if self._preload then self._preload:Cancel() end;self._preload=NLUI.PreloadAssets(assets,callback);return self._preload
 end
 function self:destroy()
  if not self.alive then return end;self.alive=false;if r.menuCursor then r.menuCursor.Destroy() end;if r.menuInput then r.menuInput.Destroy() end;if r.idleController then r.idleController.Destroy() end;closeSettings();if self._preload then self._preload:Cancel() end;if self._destroyMusic then self._destroyMusic() end;if audio then audio:Destroy();audio=nil end;pcall(visual.cleanup);r.menuMotion.cleanup();scheduler:destroy();for _,c in ipairs(self.connections) do c:Disconnect() end;table.clear(self.connections);screen:Destroy();table.clear(self.notices);table.clear(self.tabs);table.clear(registered);table.clear(searchableRows);table.clear(self.values);self.visual=nil;if NLUI._active==self then NLUI._active=nil end
 end
 self.Destroy=self.destroy;self.Notify=self.notify;self.SetTheme=self.setTheme;self.SetVisible=self.setVisible;self.SavePreset=self.save;self.LoadPreset=self.load
 -- The host can attach the UI to a core-first scheduler rather than starting its own Heartbeat.
 if not options.manualTick then connect(RS.RenderStepped,function(dt) frameSum+=dt;frameCount+=1;if frameSum>=.5 then fps=frameCount/frameSum;frameSum=0;frameCount=0 end end) end
 if not options.manualTick then connect(RS.Heartbeat,function(dt) self:tick(dt,.001) end) end
 if options.PreloadAssets or self.style.uiSounds then local assets={};for _,v in ipairs(type(options.PreloadAssets)=="table" and options.PreloadAssets or {}) do assets[#assets+1]=v end;if self.style.uiSounds then for _,v in pairs(soundIds) do assets[#assets+1]=v end end;self:PreloadAssets(assets,options.OnAssetPreloaded) end;choose(wantsVisuals and "Visuals" or "Misc");if options.startHidden then self:setVisible(false) end;if wantsVisuals then NLUI._active=self end
 if not options.manualTick then
  local ok,why=self:ApplyStartupPreset()
  if not ok then self:notify({Title=options.title or "NLUI",Kind="error",Body="Auto load: "..tostring(why)}) end
 end
 if not options.deferStartupToast then self:ShowStartupToast() end;return self
end


function NLUI:CreateWindow(options) return NLUI.new(options) end
return NLUI
