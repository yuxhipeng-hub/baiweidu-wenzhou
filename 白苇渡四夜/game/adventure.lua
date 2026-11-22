local Dora=require("Dora")
local G,S,T=require("geometry"),require("scenery"),require("terrain")
local atlas=require("atlas")
local Boss=require("boss")
local TideView=require("boss_tide_view")
local MistView=require("boss_mist_view")
local BellView=require("boss_bell_view")
local Rig=require("rig")
local Surface=require("surface_water")
local HUD=require("hud")
local Route=require("config.routes")
local Network=require("land_network")
local Quest=require("main_quest")
local GuidePath=require("guide_path")
local Coasts=require("config.coasts")
local RouteView=require("route_view")
local Equipment=require("equipment")
local Landmark=require("landmarks")
local Reference=require("reference_map")
local entities=require("config.entities")
local A={}
A.__index=A
local V,Keyboard=Dora.Vec2,Dora.Keyboard
local function distance(x,y,xx,yy) return math.sqrt((x-xx)^2+(y-yy)^2) end

local function rect(n,x,y,w,h,c,a)
  S.poly(n,{{x,y},{x+w,y},{x+w,y+h},{x,y+h}},c,a)
end

function A.new(parent,viewport,callbacks,overworld)
  return setmetatable({parent=parent,viewport=viewport,cb=callbacks,overworld=overworld,scenes={}},A)
end
function A:leave()
  if self.layer then
    local nodes={self.effect,self.weather,self.pin.node,self.actor.root,self.arrow,self.guide}
    self.surface.draw.visible=false
    for _,node in ipairs(nodes) do node:removeFromParent() end
    if self.bossArt then self.bossArt:removeFromParent() end
    if self.bossFallback then self.bossFallback:removeFromParent() end
    for _,pop in ipairs(self.popups) do pop.node:removeFromParent() end
    self.layer=nil
  end
  if self.bossHud then
    self.bossHud:removeFromParent()
    self.hurtOverlay:removeFromParent()
    self.bossHud,self.hurtOverlay=nil,nil
  end
  self.bossTitle,self.bossSub=nil,nil
  self.room=nil
end
function A:active() return self.room~=nil end

function A:prepare(name)
  local saved=self.scenes[name]
  if saved then return saved end
  local room=assert(atlas[name],name)
  local floor=T.footprint(room)
  local world=self.overworld:mount(name)
  local view={name=name,layer=world,room=room,floor=floor,ahai=false}
  local function place(node,x,y)
    S.at(node,x,y,T.height(room,y,x))
    node.order=math.floor(-y)
  end
  T.build(world,room,self.overworld:mountBank(name))
  view.stage=Landmark.build(world,room)
  view.landmarkBlockers=Landmark.blockers(room)
  local coastLamps=({gate={{172,196},{584,199},{279,410},{480,410}},
    temple={{205,171},{559,183},{274,392},{490,394}},
    seawall={{156,185},{347,176},{585,218}},
    salt={{119,191},{364,258},{644,314}},
    village={{127,204},{430,242},{617,305}}})[name] or {}
  view.lamps={}
  for _,pos in ipairs(coastLamps) do
    local x,y=table.unpack(pos)
    local z=T.height(room,y,x)
    S.lantern(world,{x,y,24},z)
    local light=assert(S.image(world,"light_pool",86,x,y,z+18,math.floor(-y)+2))
    light.anchor=V(.5,.5)
    view.lamps[#view.lamps+1]=light
  end
  view.reeds=view.stage.reeds or {}
  for i=1,29 do
    local x,y=57+(i*123)%654,98+(i*111)%322
    if name~="quarry" and G.contains(floor,x,y) and (name=="reeds" or x<156 or x>609 or y>387) then
      local node=assert(S.image(world,"reed",15+i%10,x,y,T.height(room,y,x),math.floor(-y)))
      view.reeds[#view.reeds+1]={node,{x,y}}
    end
  end
  view.props,view.pointArt={},{}
  view.folks={}
  view.routeBoats,view.routeOffsets={},{}
  local z=function(y,x) return T.height(room,y,x) end
  for _,exit in ipairs(room.exits) do
    local route=Route.get(name,exit.to)
    if route[1]=="boat" then
      local offset=RouteView.mooringOffset(route,exit.x,exit.y,function(x,y) return T.openWater(room,x,y) end)
      view.routeOffsets[exit.to]=offset
      local boat=RouteView.build(world,route,exit.x,exit.y,z,exit.label,false,offset)
      if boat then view.routeBoats[#view.routeBoats+1]=boat end
    end
  end
  view.covers={}
  for i,p in ipairs(room.cover or {}) do
    local node=S.draw(world,-p[2])
    place(node,p[1],p[2])
    local key=name=="gate" and "shigandang" or (name=="temple" and "pillar" or nil)
    local art=key and S.image(world,key,name=="temple" and 41 or 53,
      p[1],p[2],T.height(room,p[2],p[1]),-p[2]) or nil
    if name=="cliff" then art=S.image(world,"integrated/headland",78,p[1],p[2],T.height(room,p[2],p[1]),-p[2]) end
    view.covers[i]={x=p[1],y=p[2],node=node,art=art}
    if name=="wreck" then
      local z=T.height(room,p[2],p[1])
      S.image(world,"wreck",123,p[1],p[2],z,-p[2])
      S.shadow(world,p[1],p[2],z,94)
    end
  end
  for i,p in ipairs(room.points) do
    local y=p.y
    local node=S.draw(world,math.floor(-y))
    place(node,p.x,p.y)
    view.props[i]=node
    if p.id=="brazier" then
      Landmark.addBrazier(view.stage,world,i,p.x,p.y,T.height(room,p.y,p.x))
    elseif p.id=="torch" or p.id=="bow" or p.id=="granny" then
      local asset=p.id=="torch" and "integrated/pavilion" or room.key=="village" and "integrated/stilt-house" or "house"
      S.image(world,asset,123,p.x,p.y+13,T.height(room,p.y+13,p.x),-p.y-13)
    elseif p.id=="ore" or p.id=="boulder" then
      view.pointArt[i]=assert(S.image(world,p.id=="ore" and "reference/quarry-ore" or "reference/quarry-boulder",
        p.id=="ore" and ((i==1 and 49) or (i==3 and 41) or 21) or 49,p.x,p.y,T.height(room,p.y,p.x),math.floor(-p.y)+1))
    elseif p.id=="rescue" or p.id=="ahai" then
      local x=p.id=="rescue" and p.x+14 or p.x
      local footY=p.id=="rescue" and y-12 or y
      local sprite=assert(S.image(world,"integrated/ahai-wave",84,x+2,footY,
        T.height(room,footY,x+2),math.floor(-footY)+1))
      sprite.textureRect=Dora.Rect(0,0,28,44)
      sprite.size=Dora.Size(28,44)
      sprite.visible=false
      view.pointArt[i]=sprite
      view.ahai={sprite=sprite,frame=0}
    elseif p.id=="towerLamp" then
      view.pointArt[i]=assert(S.image(world,"integrated/beacon-case",66,p.x,p.y,T.height(room,p.y,p.x),-p.y+1))
    elseif p.id=="shrineCliff" or p.id=="shrineQuarry" then
      view.pointArt[i]=assert(S.image(world,"integrated/coast-shrine",name=="quarry" and 24 or 45,
        p.x,p.y,T.height(room,p.y,p.x),math.floor(-p.y)+1))
    end
  end
  if name=="gate" then
    S.image(world,"gate_arch",270,377,381,T.height(room,381,377),-382)
  elseif name=="temple" then
    S.image(world,"temple",263,380,391,T.height(room,391,380),-391)
  elseif name=="seawall" then
    for _,p in ipairs({{237,218,"fisher"},{395,211,"alan"},{529,218,"fisher"}}) do
      local person=Rig.new(world,p[3],p[3]=="alan")
      place(person.root,p[1],p[2])
      person:setLantern(p[3]=="alan")
      view.folks[#view.folks+1]=person
    end

  end
  view.surface=Surface.new(world,-1180,-100,-70,1010,660,function(x,y)
    if G.contains(view.floor,x,y) then return T.shallow(room,x,y) end
    local gx,gy=Network.global(name,x,y)
    return Network.match(name,gx,gy,0)==nil
  end)
  view.surface.draw.visible=false
  self.scenes[name]=view
  return view
end

function A:prepareWorld()
  for name in pairs(atlas) do self:prepare(name) end
end

function A:updateScenery(time,state,key)
  for name,scene in pairs(self.scenes) do
    if name~=key and scene.layer.visible then Landmark.update(scene.stage,scene.room,state,time) end
  end
end

function A:resetScenery(state)
  for name,view in pairs(self.scenes) do
    local frame={cb=self.cb,memory=state.rooms[name] or {used={},fire={},pillar={}}}
    for key,value in pairs(view) do frame[key]=value end
    A.refreshArt(frame)
  end
end

function A:enter(name,from,arrival)
  self:leave()
  local state=self.cb.state()
  local scene=self:prepare(name)
  local world,room=scene.layer,scene.room
  for key,value in pairs(scene) do self[key]=value end
  self.name=name
  self.overworld:show(true)
  self.overworld:mount("home").visible=true
  self.cb.hubActor(false)
  self.x,self.y=table.unpack(room.start)
  local arrivals=Route.arrivals[name]
  if arrivals and arrivals[from] then self.x,self.y=table.unpack(arrivals[from]) end
  for _,e in ipairs(room.exits) do
    if e.to==from then
      local bx=e.x+(381-e.x)*.10
      local by=e.y+(253-e.y)*.10
      if G.contains(self.floor,bx,by) then self.x,self.y=bx,by end
    end
  end
  if arrival then self.x,self.y=arrival.x,arrival.y end
  local cx,cy=G.project(self.x,self.y,T.height(room,self.y,self.x)+19)
  self.cx,self.cy=self.overworld:follow(name,cx,cy,0,self.viewport.zoom,self.viewport,0,0,not arrival)
  self.charge,self.swing,self.flashClock,self.flashCooldown=0,0,nil,0
  self.shot,self.aim,self.attackTool=nil,nil,nil
  self.hookTrail,self.hookHitPending=nil,false
  self.hold,self.dodgeTime,self.dodgeCooldown=0,0,0
  self.lastX,self.lastY,self.hitWait,self.invuln=0,1,0,0
  self.shake,self.hitstop,self.hurtFlash=0,0,0
  self.sparks,self.popups={},{}
  self.stormClock=0
  self.message=""
  self.hurtOverlay=S.draw(self.parent,8)
  self.bossHud=S.draw(self.parent,9)
  self.bossTitle=assert(Dora.Label("sarasa-mono-sc-regular",18))
  self.bossTitle.position,self.bossTitle.color3,self.bossTitle.visible=V(34,254),S.ink(0xf6e6c4):toColor3(),false
  self.bossHud:addChild(self.bossTitle)
  self.bossSub=assert(Dora.Label("sarasa-mono-sc-regular",13))
  self.bossSub.position,self.bossSub.color3,self.bossSub.visible=V(34,224),S.ink(0xa8ece2):toColor3(),false
  self.bossHud:addChild(self.bossSub)
  self.memory=state.rooms[name] or {used={},fire={},pillar={}}
  state.rooms[name]=self.memory
  self.surface:clear()
  self.surface.draw.visible=true
  self.waterStep=0
  self.effect=S.draw(world,-1100)
  self.weather=S.draw(world,1500)
  self.pin=HUD.pin(world)
  self.guide=S.draw(world,3)
  self.guidePath={}
  self.actor=Rig.new(world,"fisher",true)
  self.actor:setTool(state.tool)
  self:place(self.actor.root,self.x,self.y)
  if arrival then
    self.lastX,self.lastY=arrival.dx or 0,arrival.dy or 0
    self.actor:update(.016,self.lastX*154,self.lastY*154,false)
  end
  self.arrow=Equipment.sprite(world,"arrow",29)
  self.arrow.order,self.arrow.visible=1000,false
  self:refreshArt()
  if room.boss and not state.defeated[room.boss] and ((name=="gate" and state.night==1) or (name=="wreck" and state.night==2) or (name=="temple" and state.night==3)) then
    self.boss=Boss.new(room.boss,table.unpack(room.encounter))
    self.bossArt=S.image(world,room.boss,104,self.boss.x,self.boss.y,0)
    self.bossFallback=S.draw(world,0)
  else
    self.boss,self.bossArt,self.bossFallback=nil,nil,nil
  end
  self.cb.say(room.title,2.2)
  print("[Campaign] enter "..room.id)
end

function A:place(node,x,y,above)
  S.at(node,x,y,T.height(self.room,y,x)+(above or 0))
  node.order=math.floor(-y)
end

local stoneColors={0x4a4858,0x666273,0x8a827c}
local function monument(n,h)
  S.poly(n,{{-25,0},{22,0},{28,9},{18,20},{-17,20},{-28,7}},stoneColors[1])
  S.poly(n,{{-16,8},{15,8},{18,h-3},{11,h+5},{-11,h+4},{-18,h-2}},stoneColors[2])
  S.line(n,-15,12,-15,h-3,1,stoneColors[3])
  S.line(n,-12,h,9,h+3,1.1,stoneColors[3])
  S.line(n,-12,12,13,16,2.1,0x994334)
  if h>28 then
    for i=1,4 do S.line(n,-3,22+i*4,3+(i%2),21+i*4,.85,0x39394b) end
  end
end

function A:refreshArt()
  local state=self.cb.state()
  Landmark.updateBraziers(self.stage,self.room,state,self.cb.time())
  for i,c in ipairs(self.covers) do
    c.node:clear()
    local hits=self.memory.pillar[i] or 0
    if c.art then
      c.art.visible=hits<2
      c.art.color3=S.ink(hits==1 and 0xbbac9b or 0xffffff):toColor3()
      if hits>=2 then monument(c.node,16) end
    elseif self.name~="wreck" then
      monument(c.node,hits>=2 and 16 or (self.name=="temple" and 67 or 47))
    end
    if self.name=="wreck" and not T.visibleFile("wreck") then
      S.poly(c.node,{{-49,1},{44,1},{63,31},{25,20},{-32,30}},0x644734)
      S.line(c.node,-44,8,47,10,2,0xa6754d)
      S.line(c.node,-40,15,50,19,1.2,0x916341)
    end
  end
  for i,p in ipairs(self.room.points) do
    local n=self.props[i]; n:clear()
    local art=self.pointArt[i]
    if art then
      art.visible=not self.memory.used[i] or p.id=="towerLamp"
      if p.id=="towerLamp" then
        art.color3=S.ink(state.worldFlags.lighthouseLit and 0xffffff or 0x676377):toColor3()
      end
    end
    if p.id=="gate" then
      local opened=state.worldFlags.gateOpened
      rect(n,-54,2,108,53,0x252532)
      if not opened then
        rect(n,-53,17,106,31,0x44333a)
        for j=-5,5 do
          rect(n,j*9-3,2,6,49,0x865b45)
          rect(n,j*9-2,5,1,44,0xb28258)
        end
      end
      local h=self.cb.state().worldFlags.gateOpened and 18 or 0
      n:drawDot(V(0,44+h),19,S.ink(0x473338))
      n:drawDot(V(0,44+h),15,S.ink(0xa3754c))
      n:drawDot(V(0,44+h),11,S.ink(0x543c37))
      for r=1,6 do
        local a=r*math.pi/3
        S.line(n,math.cos(a)*11,44+h+math.sin(a)*11,0,44+h,1.5,0xb88957)
      end
    elseif p.id=="rescue" or p.id=="ahai" then
      local flags=state.worldFlags
      if p.id=="rescue" then
        art.visible=flags.ahaiRescued and not flags.wreckFerryOpen
        if not flags.ahaiRescued then
          rect(n,-10,0,20,10,0x815f41)
          n:drawDot(V(0,10),4,S.ink(0xd4ab6b))
        end
      else
        art.visible=state.night==1 or (flags.ahaiRescued and flags.wreckFerryOpen)
      end
    elseif p.id=="towerLamp" then
      S.groundQuad(n,-35,-7,70,12,0x5c4f59)
    elseif p.id=="shrineCliff" or p.id=="shrineQuarry" then
      art.visible=true
      art.angle=self.memory.used[i] and 0 or -24
    elseif p.id=="seawall" then
      for j=-2,2 do
        rect(n,j*18-7,self.memory.used[i] and 0 or -5,16,self.memory.used[i] and 19 or 7,0x76717d)
      end
    elseif p.id=="brazier" then
      -- The basin and its animated flame are drawn by the scene.
    elseif self.memory.used[i] then
      n:drawDot(V(0,2),5,S.ink(0x777064))
    elseif art then
      -- The ore and cracked-rock sprites are managed by point state above.
    else
      rect(n,-10,0,20,10,0x815f41)
      n:drawDot(V(0,10),4,S.ink(0xd4ab6b))
    end
  end
end

local function footIn(name,floor,x,y)
  if name=="quarry" then return Reference.footprint(name,x,y) end
  return G.contains(floor,x-7,y) and G.contains(floor,x+7,y)
     and G.contains(floor,x,y-7) and G.contains(floor,x,y+7)
end

function A:groundWalk(name,x,y,boss)
  local scene=self:prepare(name)
  if name=="cliff" and y>=216 and y<=286 and (x<326 or x>432) then return false end
  local floor=scene.floor
  if not footIn(name,floor,x,y) then return false end
  if name=="quarry" then
    if not self.cb.state().worldFlags.crackStoneBroken and G.inRect(scene.room.boulderFoot,x,y,5) then
      return false
    end
    return Reference.walkable(name,x,y)
  end
  for _,b in ipairs(scene.room.obstacles or {}) do if G.inRect(b,x,y,5) then return false end end
  for _,b in ipairs(scene.landmarkBlockers) do if G.inRect(b,x,y,5) then return false end end
  local memory=self.cb.state().rooms[name]
  for i,c in ipairs(scene.covers) do
    local radius=(memory and memory.pillar[i] or 0)>=2 and 15 or 25
    if distance(c.x,c.y,x,y)<radius+(boss and 5 or 1) then return false end
  end
  return true
end

function A:walkAt(x,y,boss)
  return self:groundWalk(self.name,x,y,boss)
end

function A:walkWithRoad(x,y)
  return self:walkAt(x,y) or (not footIn(self.name,self.floor,x,y) and Network.trace(self.name,x,y,self.cb.state()))
end

function A:step(dx,dy)
  if dx~=0 or dy~=0 then
    local x,y=self.x,self.y
    if self:walkWithRoad(x+dx,y+dy) then
      self.x,self.y=x+dx,y+dy
    else
      if dx~=0 and self:walkWithRoad(x+dx,y) then self.x=x+dx end
      if dy~=0 and self:walkWithRoad(self.x,y+dy) then self.y=y+dy end
    end
    local movedX,movedY=self.x-x,self.y-y
    if (movedX~=0 or movedY~=0) and self.cb.landCross(self.name,self.x,self.y,movedX,movedY) then return true end
  end
  self:placePlayer()
  return false
end

function A:playerHeight()
  if footIn(self.name,self.floor,self.x,self.y) then return T.height(self.room,self.y,self.x),false end
  local _,_,height=Network.trace(self.name,self.x,self.y,self.cb.state())
  return height or T.height(self.room,self.y,self.x),height~=nil
end

function A:placePlayer()
  local z,crossing=self:playerHeight()
  self.overworld:placeTraveler(self.actor.root,self.name,self.x,self.y,z,crossing)
end

function A:nearest()
  local chosen,best
  local flags=self.cb.state().worldFlags
  local quarryHeight=self.name=="quarry" and self:playerHeight()
  for i,p in ipairs(self.room.points) do
    local d=distance(p.x,p.y,self.x,self.y)
    local done=(p.id=="gate" and flags.gateOpened) or (p.id=="rescue" and flags.ahaiRescued)
      or (p.id=="towerLamp" and flags.towerReplied)
      or (p.id=="seawall" and self.memory.used[i])
    local sameLevel=not quarryHeight or math.abs(quarryHeight-T.height(self.room,p.y,p.x))<=9
    if sameLevel and not done and d<44 and (not best or d<best) then chosen,best={kind="point",value=p,index=i},d end
  end
  for _,p in ipairs(self.room.exits) do
    local d=distance(p.x,p.y,self.x,self.y)
    if Route.get(self.name,p.to)[1]=="boat" and d<41 and (not best or d<best) then chosen,best={kind="exit",value=p},d end
  end
  return chosen
end

function A:transport(p,smoothRoutes)
  local state=self.cb.state()
  local blocked=Quest.ferryBlock(self.name,p,state)
  if blocked then
    self.cb.say(blocked)
    return
  end
  local unlock=self.name=="wreck" and p.to=="village" and state.worldFlags.ahaiRescued
    and not state.worldFlags.wreckFerryOpen
  local function arrive()
    if unlock then
      state.worldFlags.wreckFerryOpen=true
      self:refreshArt()
    end
    if p.to=="home" then
      local origin=self.name
      self:leave()
      self.cb.returnHome(origin)
    else
      self:enter(p.to,self.name)
    end
    if unlock then self.cb.say("阿海回到淹水村了。两地渡船现已通航。",4.5) end
  end
  if smoothRoutes then
    self.cb.travel(Route.get(self.name,p.to),p.label,self.actor,p.x,p.y,T.height(self.room,p.y,p.x),arrive,
      self.routeOffsets[p.to])
  else arrive() end
end

function A:use(p,i)
  local state=self.cb.state()
  local f,bag=self.memory,state.inventory
  local function say(line)
    self.actor:react()
    self.cb.say(line)
  end
  local function used() f.used[i]=true; self:refreshArt() end
  if p.id=="ore" or p.id=="salt" or p.id=="herbs" then
    if f.used[i] then say("这里已经拾取过。"); return end
    local key=p.id=="ore" and "stones" or p.id
    bag[key]=bag[key]+1
    used(); say(p.label.." +1")
  elseif p.id=="hammer" then
    if bag.hammer then say("重锤已经在工具栏。")
    elseif bag.stones>=4 then bag.stones=bag.stones-4; bag.hammer=true; state.tool="hammer"; say("重锤做好了。鼠标左键重击，Q 切换工具。")
    else say("收集 4 块硬青石再来。现在有 "..bag.stones.."/4。") end
  elseif p.id=="bow" then
    bag.bow=true; state.tool="bow"; used(); say("拾取猎弓。鼠标瞄准，左键射箭。")
  elseif p.id=="torch" then
    if bag.torch then say("驱雾火把已经做好。")
    elseif state.night<2 then say("老陈头：今夜先去看旧海闸。")
    elseif bag.herbs>0 and bag.salt>0 then
      bag.herbs,bag.salt=bag.herbs-1,bag.salt-1
      bag.torch=true; state.tool="torch"; used(); say("火把做好了。靠近火盆按 E 点燃。")
    else say("用 1 份粗海盐和 1 份草药制火把，两种材料都能在渡口找到。") end
  elseif p.id=="boulder" then
    if f.used[i] then return end
    if not bag.hammer then say("重锤能清落石。也可绕开。"); return end
    if self.name=="quarry" then state.worldFlags.crackStoneBroken=true end
    used(); say("落石碎了。")
  elseif p.id=="shrineQuarry" or p.id=="shrineCliff" or p.id=="towerWindow" then
    local keys={shrineQuarry="shrineQuarryFixed",shrineCliff="shrineCliffFixed",towerWindow="towerWindowFixed"}
    state.trueEndingFlags[keys[p.id]]=true
    used(); say(p.id=="towerWindow" and "木栓扣紧，窗不再撞响。" or "神龛已经扶正。")
  elseif p.id=="brazier" then
    if not bag.torch then say("先在盐田或淹水村制一支驱雾火把。"); return end
    f.fire[i]=true; self:refreshArt(); say("火盆点亮，浓雾向外退开。")
  elseif p.id=="compass" then
    bag.compass=true; used(); say("拾到旧罗盘。带回淹水村交给阿海。")
  elseif p.id=="ahai" then
    if state.worldFlags.ahaiRescued and bag.compass then
      state.trueEndingFlags.compassReturned=true; bag.compass=false
      say("阿海：是我爹的罗盘，谢谢你带它回岸上。")
    elseif state.night==1 then say("阿海：旧闸下水声不对，像有什么拽着铁链。")
    elseif state.worldFlags.ahaiRescued then say("阿海：今晚我也去海堤帮忙。")
    else say("阿海的船被卷进白苇荡了。") end
  elseif p.id=="gate" then
    if state.worldFlags.gateOpened then say("旧海闸已经打开。"); return end
    if not self.cb.openGate() then say("锁潮煞仍拽着闸链。引它撞石敢当。")
    else
      self:refreshArt()
      say("闸链松了……回断桥看看，水应该退了。")
      print("[Campaign] gate_opened")
    end
  elseif p.id=="rescue" then
    if not state.defeated.boss_mist_lantern then say("先引雾魅露出灯芯。"); return end
    state.worldFlags.ahaiRescued=true; used(); say("阿海获救。去南边码头，带他乘船回淹水村。")
  elseif p.id=="granny" then
    say(state.night==1 and "阿婆：借那石敢当镇一镇，替阿汐把水口放开。"
      or (state.night==2 and "阿婆：雾里不回闪两下的灯，莫信。" or "阿婆：风大时，先在石背后站稳。"))
  elseif p.id=="temple" then
    say(state.defeated.boss_storm_bell and "钟声落了。回村，过东南长桥去灯楼。" or "钟撞上石柱才会共鸣。")
  elseif p.id=="towerLamp" then
    if state.worldFlags.towerReplied then say("两闪已传到岸上。回家歇息。"); return end
    if not state.worldFlags.lighthouseLit then
      state.worldFlags.lighthouseLit=true
      self.flashClock=0
      self:refreshArt()
      say("防风罩修好了。听岸上两声铃。")
    elseif self.flashClock and self.flashClock<1.35 then
      say("等阿澜摇完铃。")
    elseif self.flashCooldown<=0 then
      self.flashCooldown=.42; self.flashGlow=.34
      state.towerFlashes=state.towerFlashes+1
      if state.towerFlashes==2 then
        state.worldFlags.towerReplied=true
        say("红灯闪了两下，阿澜看见了。回家休整。")
        print("[Campaign] tower_replied")
      else say("回了一闪。再按一次 E。") end
    end
  elseif p.id=="seawall" then
    if f.used[i] then say("这段已经封住。"); return end
    used(); state.sealed=state.sealed+1
    if state.sealed==3 then
      state.worldFlags.seawallSealed=true
      say("最后一道缺口封住了。沿路回家挂回铜铃。")
      print("[Campaign] seawall_sealed")
    else say("乡亲递来青石，已封 "..state.sealed.."/3 段。") end
  end
end

function A:emitSparks(x,y,count,color,speed,life,size)
  for i=1,count do
    local a=math.random()*math.pi*2
    local s=(speed or 90)*(.45+math.random()*.75)
    self.sparks[#self.sparks+1]={
      x=x,y=y,vx=math.cos(a)*s,vy=math.sin(a)*s,
      life=life or .32,maxLife=life or .32,color=color or 0xf2c078,size=size or 3.2
    }
  end
end

function A:emitPopup(x,y,text,color,size)
  if not self.layer then return end
  local n=assert(Dora.Label("sarasa-mono-sc-regular",size or 14))
  n.text,n.color3=tostring(text),S.ink(color or 0xfff0c2):toColor3()
  n.order=1600
  self.layer:addChild(n)
  self.popups[#self.popups+1]={
    node=n,x=x+(math.random()-.5)*14,y=y,z=38,
    vx=(math.random()-.5)*24,vz=82+math.random()*24,
    life=.68,maxLife=.68
  }
end

function A:doDamage(amount,piercing)
  if (self.dodgeTime>0 and not piercing) or self.invuln>0 then return end
  local state=self.cb.state()
  if state.blessed and state.night==1 then
    state.blessed=false
    self:emitSparks(self.x,self.y,12,0xffe49e,110,.36,3.5)
    self.cb.say("庇护替你挡下了一次冲撞。")
    return
  end
  state.hp=math.max(0,state.hp-amount)
  self.invuln=.72
  self.shake=math.max(self.shake,.24)
  self.hurtFlash=.28
  self:emitSparks(self.x,self.y,10,0xe66a5c,120,.30,3.2)
  self:emitPopup(self.x,self.y,"-"..amount,0xff6b5c,15)
  if self.boss and self.boss.phase~="dead" then
    local dx,dy=self.x-self.boss.x,self.y-self.boss.y
    local l=math.max(1,math.sqrt(dx*dx+dy*dy))
    local kx,ky=dx/l*16,dy/l*16
    if self:walkAt(self.x+kx,self.y) then self.x=self.x+kx end
    if self:walkAt(self.x,self.y+ky) then self.y=self.y+ky end
  end
  if state.hp==0 then self:leave(); self.cb.respawn() end
end

local function segmentDistance(px,py,ax,ay,bx,by)
  local dx,dy=bx-ax,by-ay
  local u=math.max(0,math.min(1,((px-ax)*dx+(py-ay)*dy)/math.max(1,dx^2+dy^2)))
  return distance(px,py,ax+u*dx,ay+u*dy)
end

function A:bossEnv()
  return {
    x=self.x,y=self.y,
    say=self.cb.say,
    damage=function(d,piercing) self:doDamage(d,piercing) end,
    defeat=function(id)
      local state=self.cb.state()
      state.defeated[id]=true
      if id=="boss_tide_sha" then state.worldFlags.tideShaCalmed=true end
      self.cb.say(id=="boss_tide_sha" and "铁链松了。去北侧转动闸轮。"
       or (id=="boss_mist_lantern" and "破马灯沉下去了，去船尾救阿海。" or "百年前的警钟响完了。返村登灯楼。"))
      print("[Campaign] defeated "..id)
    end,
    bossMove=function(x,y,dx,dy)
      if self:walkAt(x+dx,y+dy,true) then return x+dx,y+dy end
      return x,y
    end,
    hitCover=function(x,y)
      for i,c in ipairs(self.covers) do
        if (self.memory.pillar[i] or 0)<2 and distance(c.x,c.y,x,y)<40 then return i end
      end
    end,
    strikeCover=function(i)
      if self.name=="temple" then
        self.memory.pillar[i]=(self.memory.pillar[i] or 0)+1; self:refreshArt()
      end
    end,
    coverBetween=function(ax,ay,bx,by)
      for i,c in ipairs(self.covers) do
        if (self.memory.pillar[i] or 0)<2 and segmentDistance(c.x,c.y,ax,ay,bx,by)<26 then return true end
      end
      return false
    end,
    inFire=function(x,y,range)
      for i,p in ipairs(self.room.points) do
        if self.memory.fire[i] and distance(x,y,p.x,p.y)<range then return true end
      end
      return false
    end,
    onBossHit=function(b,damage,open,tool)
      if open then
        self:emitSparks(b.x,b.y,tool=="hammer" and 18 or 12,0x9ff2e8,145,.38,4.0)
        self:emitPopup(b.x,b.y,damage.."!",0xffe97d,19)
        self.shake=math.max(self.shake,tool=="hammer" and .22 or .11)
        if tool=="hammer" then self.hitstop=math.max(self.hitstop,.045) end
      else
        self:emitSparks(b.x,b.y,7,0xf0b265,95,.24,2.6)
        self:emitPopup(b.x,b.y,damage,0xd6cfc2,13)
        self.shake=math.max(self.shake,.06)
      end
    end,
    onBossStun=function(b,cover)
      self.shake=math.max(self.shake,.34)
      self.hitstop=math.max(self.hitstop,.055)
      self:emitSparks(b.x,b.y,22,0x8de9df,165,.48,4.4)
      if cover and self.covers[cover] then
        local c=self.covers[cover]
        self:emitSparks(c.x,c.y,14,0x9c968d,130,.40,3.6)
      end
    end,
    onBossEnrage=function(b)
      self.shake=math.max(self.shake,.30)
      self:emitSparks(b.x,b.y,26,0x3c7d85,175,.55,4.6)
    end,
    onBossSweep=function(b)
      self.shake=math.max(self.shake,.14)
      self:emitSparks(b.x+b.dirX*38,b.y+b.dirY*38,10,0xd6e8ec,115,.28,3.2)
    end,
  }
end

function A:attackAt(tool,u,v)
  if self.hitWait>0 then return end
  local px,py=G.project(self.x,self.y,self:playerHeight()+29)
  local dx,dy=u-px,v-py
  local length=math.sqrt(dx*dx+dy*dy)
  if length<5 then return end
  self.aim=V(dx/length,dy/length)
  self.attackTool=tool
  self.hitWait=tool=="hammer" and .59 or .32
  self.swing=tool=="old" and Equipment.hookDuration or .22
  self.shot=nil
  self.hookTrail=tool=="old" and {} or nil
  self.hookHitPending=tool=="old"
  if tool=="bow" then
    self.shot={aim=self.aim,distance=0,px=self.x,py=self.y}
  elseif self.boss and not self.hookHitPending then
    self.boss:attack(tool,self.x,self.y,self:bossEnv())
  end
end

function A:advanceShot(dt)
  local shot=self.shot
  if not shot then return end
  if not shot.origin then
    shot.origin=self.actor:arrowOrigin(self.layer,shot.aim)
  else
    shot.distance=shot.distance+dt*735
  end
  local x=shot.origin.x+shot.aim.x*shot.distance
  local y=shot.origin.y+shot.aim.y*shot.distance
  local boss=self.boss
  if boss and boss.phase~="dead" then
    local bx,by=G.project(boss.x,boss.y,T.height(self.room,boss.y,boss.x)+38)
    local offX,offY=bx-shot.origin.x,by-shot.origin.y
    local along=offX*shot.aim.x+offY*shot.aim.y
    local across=math.abs(offX*shot.aim.y-offY*shot.aim.x)
    if along>=-8 and along<=shot.distance+15 and across<30 then
      if boss:attack("bow",shot.px,shot.py,self:bossEnv()) then self.shot=nil end
    end
  end
  self.arrow.position=V(x,y)
  self.arrow.angle=90-math.deg(math.atan(shot.aim.y,shot.aim.x))
  self.arrow.visible=true
  if shot.distance>210 then self.shot=nil end
end

local ahaiWaveFrames={1,2,1,2,1}

function A:animateAhai(time)
  local ahai=self.ahai
  if not ahai or not ahai.sprite.visible then return end
  -- A rare wave reads well against the still, grounded idle pose.
  local phase=(time+.7)%5.6
  local frame=ahaiWaveFrames[math.floor(phase/.17)+1] or 0
  if frame~=ahai.frame then
    ahai.frame=frame
    ahai.sprite.textureRect=Dora.Rect(frame*28,0,28,44)
  end
end

function A:render(dt,state)
  self.effect:clear()
  self.weather:clear()
  local effect=self.effect
  local phase=state.night
  Landmark.update(self.stage,self.room,state,self.cb.time())
  self.surface:advance(dt,0,phase==4 and .12 or (phase==2 and .38 or .85),self.x,self.y)
  self.surface:paint(self.x,self.y)
  self:animateAhai(self.cb.time())
  for _,person in ipairs(self.folks) do person:update(dt,0,0,false) end
  for i,boat in ipairs(self.routeBoats) do boat.y=math.sin(self.cb.time()*2.2+i)*1.2 end
  for i,light in ipairs(self.lamps) do
    light.opacity=.79+.14*math.sin(self.cb.time()*5+i*2)
  end
  for i,r in ipairs(self.reeds) do
    local p=r[2]
    local proximity=math.max(0,1-distance(self.x,self.y,p[1],p[2])/30)
    r[1].angle=2+3*math.sin(self.cb.time()*1.7+i*.41)+proximity*11
  end
  for i,p in ipairs(self.room.points) do
    local x,y=G.project(p.x,p.y,T.height(self.room,p.y,p.x))
    if p.id=="towerLamp" and state.worldFlags.lighthouseLit then
      local intensity=(self.flashGlow and self.flashGlow>0 and 133 or 83)
        *(1+.12*math.sin(self.cb.time()*7+i))
      for k=1,3 do
        S.pixelGlow(effect,x,y+3,10+k*9,0xf2a14f,math.floor(intensity/(k+3)))
      end
    end
    if (not self.memory.used[i] and p.id~="brazier") or p.id=="gate" then
      S.pixel(effect,x-1,y,3,2,0xd9b483,145)
    end
  end
  if self.name=="reeds" and self.signal and self.signal>0 then
    local x,y=G.project(self.x,self.y,T.height(self.room,self.y,self.x))
    S.line(effect,x,y,x+55,y+14,1.2,0xffdfa0)
    S.line(effect,x+52,y+14,x+47,y+21,1.2,0xffdfa0)
    S.line(effect,x+52,y+14,x+44,y+8,1.2,0xffdfa0)
  end
  if self.bossHud then
    self.bossHud:clear()
    self.hurtOverlay:clear()
    local viewport=self.viewport
    local hudScale=viewport.uiScale
    local top=viewport.width/hudScale<840 and 390 or 281
    self.bossHud.scaleX,self.bossHud.scaleY=hudScale,hudScale
    self.bossHud.position=V(0,viewport.height/2-top*hudScale)
    self.bossTitle.visible=false
    self.bossSub.visible=false
    if self.hurtFlash>0 then
      local a=math.floor(self.hurtFlash/.28*95)
      rect(self.hurtOverlay,-viewport.width/2,-viewport.height/2,viewport.width,viewport.height,0xc93b32,a)
    end
  end
  local b=self.boss
  if b then
    local alive=b.phase~="dead"
    local useTideView=b.id=="boss_tide_sha"
    local useMistView=b.id=="boss_mist_lantern"
    local useBellView=b.id=="boss_storm_bell"
    if self.bossArt then
      self:place(self.bossArt,b.x,b.y,b.phase=="hidden" and 8 or 0)
      self.bossArt.visible=alive and not useMistView and not useBellView
      self.bossArt.opacity=b.phase=="hidden" and .22 or (b.pop and b.pop>0 and .78 or 1)
      local baseScale=self.bossArt.baseScale or self.bossArt.scaleX
      self.bossArt.baseScale=baseScale
      local bounce=b.pop and b.pop>0 and (b.pop/.14) or 0
      self.bossArt.scaleX=baseScale*(1+bounce*.14)
      self.bossArt.scaleY=baseScale*(1-bounce*.10)
      if useTideView and alive then
        local face=b.dirX>=0 and 1 or -1
        local charge=b.phase=="windup" or b.phase=="charge"
        local exposed=b.phase=="exposed"
        local lift=math.sin(self.cb.time()*(b.enraged and 7.5 or 4.2))*2.6
        self.bossArt.angle=exposed and -face*16 or (charge and face*8 or 0)
        self.bossArt.scaleX=self.bossArt.scaleX*(charge and 1.1 or 1)
        self.bossArt.scaleY=self.bossArt.scaleY*(exposed and .84 or (charge and .92 or 1))
        self.bossArt.opacity=exposed and .83 or self.bossArt.opacity
        self:place(self.bossArt,b.x,b.y,charge and -3 or lift)
      end
    end
    local n=self.bossFallback
    n:clear()
    if alive then
      self:place(n,b.x,b.y)
      local x,y=G.project(b.x,b.y,T.height(self.room,b.y,b.x))
      if useTideView then
        TideView.draw(n,effect,b,x,y,self.cb.time(),self.bossArt~=nil)
        if b.phase=="charge" and self.surface and math.random()<.45 then
          self.surface:impact(b.x,b.y,26)
        end
      elseif useMistView then
        MistView.draw(n,effect,b,x,y,self.cb.time())
      elseif useBellView then
        BellView.draw(n,effect,b,x,y,self.cb.time())
      else
        if not self.bossArt and b.phase~="hidden" then
          n:drawDot(V(0,39),31,S.ink(self.name=="temple" and 0x6c8a78 or 0x374a55))
          rect(n,-19,17,37,42,self.name=="gate" and 0x43434d or 0x4a555a)
        end
        if b.enraged then
          local pulse=26+math.sin(self.cb.time()*8)*4
          for i=0,11 do
            local a,c=i*math.pi/6,(i+1)*math.pi/6
            S.line(effect,x+pulse*math.cos(a),y+pulse*.58*math.sin(a),x+pulse*math.cos(c),y+pulse*.58*math.sin(c),1.4,0x498d94,145)
          end
        end
        local showCore=not self.bossArt or b.phase=="exposed" or b.phase=="hidden"
        if showCore then
          if b.phase=="exposed" then
            local glowR=16+math.sin(self.cb.time()*12)*3.5
            n:drawDot(V(0,37),glowR+7,S.ink(0x7ee3d8,78))
            n:drawDot(V(0,37),glowR,S.ink(0xc8fff7,215))
            S.line(effect,x-32,y-4,x-10,y+4,2.2,0x5a504e,210)
            S.line(effect,x+10,y+4,x+34,y-6,2.2,0x5a504e,210)
          else
            n:drawDot(V(0,37),6,S.ink(self.name=="wreck" and 0xf17a45 or 0x6c958c))
          end
        end
      end
      if b.phase=="sweepPrep" or b.phase=="sweep" then
        local baseA=math.atan(b.dirY,b.dirX)
        local r=b.r.sweepRange or 88
        local fill=b.phase=="sweep" and 185 or math.floor(70+math.min(1,b.age/.58)*115)
        local col=b.phase=="sweep" and 0xdff5f7 or 0xe86d46
        local pts={{x,y}}
        for i=-4,4 do
          local a=baseA+i*0.26
          pts[#pts+1]={x+math.cos(a)*r,y+math.sin(a)*r*.75}
        end
        S.poly(effect,pts,col,b.phase=="sweep" and 140 or math.floor(fill*.42))
        for i=2,#pts-1 do
          S.line(effect,pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2],b.phase=="sweep" and 2.6 or 1.5,col,fill)
        end
      elseif b.phase=="windup" then
        local perpX,perpY=-b.dirY*18,b.dirX*14
        local len=245
        local ex,ey=x+b.dirX*len,y+b.dirY*len*.8
        local locked=b.locked
        local bandColor=locked and 0xffc66e or 0xed8d49
        S.poly(effect,{
          {x-perpX,y-perpY},{x+perpX,y+perpY},
          {ex+perpX,ey+perpY},{ex-perpX,ey-perpY}
        },bandColor,locked and 62 or 36)
        S.line(effect,x-perpX,y-perpY,ex-perpX,ey-perpY,locked and 2.0 or 1.2,bandColor,205)
        S.line(effect,x+perpX,y+perpY,ex+perpX,ey+perpY,locked and 2.0 or 1.2,bandColor,205)
        local shift=(self.cb.time()*90)%24
        for i=0,9 do
          local u=x+b.dirX*(i*24+shift)
          local v=y+b.dirY*(i*19+shift*.8)
          S.line(effect,u,v,u+b.dirX*13,v+b.dirY*10,2.8,locked and 0xfff0be or 0xed8d49,220)
        end
      elseif b.phase=="charge" then
        if math.random()<.75 then
          self:emitSparks(b.x-b.dirX*18,b.y-b.dirY*18,2,0x528d96,45,.22,3.4)
        end
      elseif b.phase=="pulsePrep" or b.phase=="pulse" then
        local r=b.phase=="pulse" and 36+b.age*164 or 111
        for i=0,17 do
          local a,c=i*math.pi/9,(i+1)*math.pi/9
          S.line(effect,x+r*math.cos(a),y+r*.60*math.sin(a),x+r*math.cos(c),y+r*.60*math.sin(c),1.5,0xe19a57,185)
        end
      end
      rect(n,-34,103,68,6,0x262534)
      rect(n,-33,104,66*b.hp/b.r.hp,4,b.phase=="exposed" and 0xa0cfbc or 0xd79056)
      if self.bossHud and b.phase~="idle" then
        local bx,by,bw,bh=-112,235,292,8
        S.pixel(self.bossHud,bx,by,bw,bh,0x332b35,232)
        local faded=math.floor((bw-4)*math.max(0,b.displayHp/b.r.hp))
        local hp=math.floor((bw-4)*math.max(0,b.hp/b.r.hp))
        S.pixel(self.bossHud,bx+2,by+2,faded,bh-4,0xffefc0)
        S.pixel(self.bossHud,bx+2,by+2,hp,bh-4,b.phase=="exposed" and 0x549c88 or (b.enraged and 0xa93832 or 0xbb6046))
        local bossInfo=entities.Bosses and entities.Bosses[b.id]
        local bname=bossInfo and bossInfo.name or b.id
        self.bossTitle.text=b.enraged and (bname.." · 狂潮") or bname
        self.bossTitle.color3=S.ink(0xf6e6c4):toColor3()
        self.bossTitle.visible=true
        if b.phase=="exposed" then
          local rem=math.max(0,1-b.age/b.r.open)
          S.pixel(self.bossHud,bx,by-3,math.floor(bw*rem),2,0x75b4a5)
          self.bossSub.text="水核暴露 · 趁机输出！"
          self.bossSub.color3=S.ink(0xade9da):toColor3()
          self.bossSub.visible=true
        end
      end
    end
  end
  for _,sp in ipairs(self.sparks) do
    local sx,sy=G.project(sp.x,sp.y,T.height(self.room,sp.y,sp.x)+14)
    local alpha=math.floor(math.max(0,sp.life/sp.maxLife)*235)
    effect:drawDot(V(sx,sy),sp.size*(.4+.6*sp.life/sp.maxLife),S.ink(sp.color,alpha))
  end
  self.arrow.visible=false
  self:advanceShot(dt)
  if self.swing>0 and self.attackTool=="old" and self.actor.tool.visible then
    local elapsed=Equipment.hookDuration-self.swing
    local trail=self.hookTrail
    if elapsed>=.06 and elapsed<=.17 then
      trail[#trail+1]={point=Equipment.hookHead(self.actor,self.layer),time=elapsed}
    end
    for i=2,#trail do
      local a,b=trail[i-1],trail[i]
      local intensity=1-math.min(1,(elapsed-a.time)/.085)
      if intensity>0 then
        S.line(effect,a.point.x,a.point.y,b.point.x,b.point.y,1.15,0xc6e2e2,math.floor(155*intensity))
      end
    end
  elseif self.swing>0 and self.attackTool~="bow" and self.attackTool~="old" then
    local x,y=G.project(self.x,self.y,self:playerHeight()+15)
    local progress=1-self.swing/.22
    local aim=self.aim
    local baseA=aim and math.atan(aim.y,aim.x) or math.atan(self.lastY,self.lastX)
    local heavy=self.attackTool=="hammer"
    local rad=heavy and 42 or 32
    local col=heavy and 0xffcf7a or 0xe8f3f5
    local sweepA=baseA-1.05+progress*2.1
    for k=0,3 do
      local a1=sweepA-k*.22
      local a2=a1-.24
      S.line(effect,x+math.cos(a1)*rad,y+math.sin(a1)*rad*.7,
        x+math.cos(a2)*rad,y+math.sin(a2)*rad*.7,heavy and 3.4 or 2.2,col,math.max(40,220-k*48))
    end
  end
  local px,py=G.project(self.x,self.y,T.height(self.room,self.y,self.x))
  local halfWidth=self.viewport.width/(2*self.viewport.zoom)
  local halfHeight=self.viewport.height/(2*self.viewport.zoom)
  if phase==2 and (self.name=="reeds" or self.name=="wreck") then
    local radius=state.inventory.torch and 134 or 94
    if state.blessed then radius=radius+52 end
    local fire={}
    for i,p in ipairs(self.room.points) do
      if self.memory.fire[i] then
        local x,y=G.project(p.x,p.y,T.height(self.room,p.y,p.x))
        fire[#fire+1]={x,y}
      end
    end
    for v=self.cy-halfHeight-16,self.cy+halfHeight,16 do
      for u=self.cx-halfWidth-16,self.cx+halfWidth,16 do
        local d=distance(px,py,u+8,v+8)-radius
        for _,f in ipairs(fire) do d=math.min(d,distance(f[1],f[2],u+8,v+8)-90) end
        local alpha=math.floor(math.max(0,math.min(155,d*1.26)))
        if alpha>0 then rect(self.weather,u,v,16,16,0x90989d,alpha) end
      end
    end
  elseif phase==3 then
    local strong=self.stormClock>7.5
    for i=1,53 do
      local u=px+((i*113-self.cb.time()*(strong and 320 or 140))%620-310)
      local v=py+((i*101-self.cb.time()*57)%380-190)
      S.line(self.weather,u,v,u-(strong and 15 or 6),v-4,.53,0x9fb8bf,strong and 92 or 46)
    end
  elseif phase==4 and state.worldFlags.seawallSealed then
    rect(self.weather,self.cx-halfWidth,self.cy-halfHeight,halfWidth*2,halfHeight*2,0xffbe74,25)
  end
  for i=1,23 do
    local clock=self.cb.time()
    local u=self.cx+((i*173+clock*(4+i%5))%840)-420
    local v=self.cy+((i*157-clock*(2+i%3))%414)-207
    local glint=.5+.5*math.sin(clock*1.4+i*2)
    S.pixel(effect,u,v,i%3+1,1,i%4==0 and 0xd9b970 or 0x8fa99f,math.floor(18+57*glint))
  end
end

function A:update(dt,mouseClick)
  local state=self.cb.state()
  self.shake=math.max(0,(self.shake or 0)-dt)
  self.hurtFlash=math.max(0,(self.hurtFlash or 0)-dt)
  if self.hitstop and self.hitstop>0 then
    self.hitstop=math.max(0,self.hitstop-dt)
    local zoom=self.viewport.zoom
    local ox=self.shake>0 and (math.random()-.5)*self.shake*22 or 0
    local oy=self.shake>0 and (math.random()-.5)*self.shake*22 or 0
    local px,py=G.project(self.x,self.y,self:playerHeight())
    self.cx,self.cy=self.overworld:follow(self.name,px,py+19,dt,zoom,self.viewport,ox,oy)
    return
  end
  for i=#self.sparks,1,-1 do
    local sp=self.sparks[i]
    sp.life=sp.life-dt
    sp.x,sp.y=sp.x+sp.vx*dt,sp.y+sp.vy*dt
    sp.vx,sp.vy=sp.vx*.92,sp.vy*.92
    if sp.life<=0 then table.remove(self.sparks,i) end
  end
  for i=#self.popups,1,-1 do
    local pop=self.popups[i]
    pop.life=pop.life-dt
    pop.x=pop.x+pop.vx*dt
    pop.z=pop.z+pop.vz*dt
    pop.vz=pop.vz-260*dt
    if pop.z<16 then pop.z=16; pop.vz=math.abs(pop.vz)*.35 end
    S.at(pop.node,pop.x,pop.y,T.height(self.room,pop.y,pop.x)+pop.z)
    pop.node.opacity=math.min(1,pop.life/pop.maxLife*1.8)
    if pop.life<=0 then
      pop.node:removeFromParent()
      table.remove(self.popups,i)
    end
  end
  local previousStorm=self.stormClock
  self.stormClock=(self.stormClock+dt)%11
  if self.name=="seawall" and not state.worldFlags.seawallSealed then
    if previousStorm<6 and self.stormClock>=6 then self.cb.say("白浪打向堤口，退离缺口可避浪。",2) end
    if previousStorm<7.5 and self.stormClock>=7.5 and self.y>222 then
      if state.blessed then state.blessed=false; self.cb.say("庇护替你挡住了一浪。")
      else self.hold=0; self:doDamage(13); if not self:active() then return end end
    end
  end
  self.swing=math.max(0,self.swing-dt)
  self.ringPose=math.max(0,(self.ringPose or 0)-dt)
  self.hitWait=math.max(0,self.hitWait-dt)
  self.invuln=math.max(0,self.invuln-dt)
  self.dodgeTime=math.max(0,self.dodgeTime-dt)
  self.dodgeCooldown=math.max(0,self.dodgeCooldown-dt)
  self.signal=math.max(0,(self.signal or 0)-dt)
  self.flashGlow=math.max(0,(self.flashGlow or 0)-dt)
  self.flashCooldown=math.max(0,self.flashCooldown-dt)
  if self.flashClock then
    local previous=self.flashClock
    self.flashClock=previous+dt
    for _,t in ipairs({.31,.61}) do
      if previous<t and self.flashClock>=t then Dora.Audio:play("assets/bell_strike.wav") end
    end
  end
  local xDir=(Keyboard:isKeyPressed("D") and 1 or 0)-(Keyboard:isKeyPressed("A") and 1 or 0)
  local yDir=(Keyboard:isKeyPressed("W") and 1 or 0)-(Keyboard:isKeyPressed("S") and 1 or 0)
  if xDir~=0 or yDir~=0 then
    local norm=math.sqrt(xDir*xDir+yDir*yDir)
    self.lastX,self.lastY=xDir/norm,yDir/norm
    xDir,yDir=self.lastX,self.lastY
  end
  if Keyboard:isKeyDown("Space") and self.dodgeCooldown<=0 then
    self.dodgeTime,self.dodgeCooldown=.30,.68
  end
  local terrainFactor=1
  if self.name=="village" and T.shallow(self.room,self.x,self.y) then terrainFactor=entities.Player.shallowWaterFactor end
  if self.name=="reeds" and self.y<197 then terrainFactor=entities.Player.mudFactor end
  local speed=self.dodgeTime>0 and 325 or 154*terrainFactor
  local dx,dy=xDir*speed*dt,yDir*speed*dt
  if self.dodgeTime>0 then dx,dy=self.lastX*speed*dt,self.lastY*speed*dt end
  local brace=self.name=="cliff" and self.stormClock>7.5
  if brace and not state.blessed then
    local sheltered=false
    for _,c in ipairs(self.covers) do
      if self.x<c.x and c.x-self.x<75 and math.abs(c.y-self.y)<29 then sheltered=true end
    end
    if not sheltered then dx=dx-dt*91 end
  end
  local oldX,oldY=self.x,self.y
  if self:step(dx,dy) then return end
  if Keyboard:isKeyDown("R") then
    if not state.inventory.bell then self.cb.say("铜铃留在安全屋。今晚换你回灯。")
    else
      self.cb.ring()
      self.ringPose=.86
      self.actor:react()
      if self.name=="reeds" and state.night==2 and not state.worldFlags.reedSignal then
        state.worldFlags.reedSignal=true; self.signal=2.8
        self.cb.say("清亮的回声来自东北水道。")
      elseif self.name=="wreck" and self.boss and self.boss.phase=="hidden" then
        self.cb.say("假灯没有闪两下。点火盆或用猎弓击破它。")
      end
    end
  end
  local near=self:nearest()
  local walkHint,locked=Network.guide(self.name,self.x,self.y,state)
  local holdRequired=near and near.kind=="point" and (near.value.id=="gate" or near.value.id=="seawall")
  local hint=near and ((holdRequired and "按住 E  " or "E  ")..near.value.label) or ""
  local ferryBlocked
  if near and near.kind=="exit" then
    ferryBlocked=Quest.ferryBlock(self.name,near.value,state)
    hint=ferryBlocked or ("E  "..Route.label(Route.get(self.name,near.value.to),near.value.label))
  end
  local ringPrompt=self.name=="reeds" and state.night==2 and state.inventory.bell
    and not state.worldFlags.reedSignal
  if ringPrompt then
    hint="R  摇响平安铜铃，辨认沉船滩水道"
    local px,py=G.project(self.x,self.y,self:playerHeight()+48)
    HUD.showPin(self.pin,px,py,"R")
  elseif near then
    local p=near.value
    local u,v=G.project(p.x,p.y,T.height(self.room,p.y,p.x)+(near.kind=="exit" and 16 or 21))
    HUD.showPin(self.pin,u,v,holdRequired and "E+" or "E")
  else HUD.showPin(self.pin) end
  if holdRequired then
    local key=near.index
    if Keyboard:isKeyPressed("E") then
      if self.holdPoint~=key then self.hold=0 end
      self.holdPoint=key
      self.hold=self.hold+dt
      if self.hold>=.61 and self.hold-dt<.61 then self:use(near.value,key) end
    else self.hold=0 end
  else
    self.hold=0
    if near and Keyboard:isKeyDown("E") then
      if near.kind=="exit" then self:transport(near.value,true); return end
      self:use(near.value,near.index)
    end
  end
  if mouseClick and self.hitWait<=0 then
    local cursor=Dora.Mouse.position
    local visual=Dora.App.visualSize
    local target=self.layer:convertToNodeSpace(V(
      self.viewport.width*(cursor.x/visual.width-.5),
      self.viewport.height*(.5-cursor.y/visual.height)))
    self:attackAt(state.tool,target.x,target.y)
  end
  if self.hookHitPending and self.swing<=Equipment.hookDuration-Equipment.hookContact then
    self.hookHitPending=false
    if self.boss then self.boss:attack("old",self.x,self.y,self:bossEnv()) end
  end
  if self.boss then self.boss:update(dt,self:bossEnv()) end
  if not self:active() then return end
  local height,onRoad=self:playerHeight()
  self.actor.root.opacity=self.invuln>0 and (.62+math.sin(self.invuln*41)*.3) or 1
  self.actor.root.angle=self.dodgeTime>0 and self.lastX*12 or 0
  local wet=not onRoad and T.shallow(self.room,self.x,self.y)
  local movedX,movedY=self.x-oldX,self.y-oldY
  if wet then
    self.waterStep=self.waterStep+math.sqrt(movedX*movedX+movedY*movedY)
    if self.waterStep>=11 then
      self.surface:impact(self.x,self.y,18)
      self.waterStep=self.waterStep-11
    end
  else
    self.waterStep=0
  end
  self.actor:setLantern(state.night==3 and state.inventory.lantern)
  self.actor:setTool(self.swing>0 and self.attackTool or state.tool)
  local denom=math.max(.001,dt)
  self.actor:update(dt,movedX/denom,movedY/denom,wet,self.ringPose>0 and (.86-self.ringPose) or nil,self.swing,self.aim)
  local px,py=G.project(self.x,self.y,height)
  local viewport=self.viewport
  local zoom=viewport.zoom
  local ox=self.shake>0 and (math.random()-.5)*self.shake*22 or 0
  local oy=self.shake>0 and (math.random()-.5)*self.shake*22 or 0
  self.cx,self.cy=self.overworld:follow(self.name,px,py+19,dt,zoom,viewport,ox,oy)
  self:render(dt,state)
  local storm=brace and "强风 · 躲到礁石左侧背风处" or (self.name=="cliff" and self.stormClock>6 and "风声越来越响" or "")
  if not ringPrompt and not ferryBlocked and walkHint and (not near or locked and near.kind=="exit") then
    hint=walkHint
  elseif storm~="" and hint=="" then hint=storm end
  if self.flashGlow>0 then self.weather:drawDot(V(px,py+24),78,S.ink(0xffa661,32)) end
  local target,reach=self.cb.quest(self.name,self.x,self.y,
    self.name=="tower" and self.flashClock and self.flashClock<1.35)
  local point,threshold=GuidePath.next(self.guidePath,self.x,self.y,target,reach,
    function(x,y) return self:walkWithRoad(x,y) end,self.cb.time())
  self.cb.drawGuide(self.guide,self.x,self.y,point,threshold,true,height)
  self.cb.hud(hint,ringPrompt or ferryBlocked~=nil or (locked and hint==walkHint))
end

return A

