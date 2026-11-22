local Dora = require("Dora")
local G = require("geometry")
local S = require("scenery")
local room = require("room")
local story = require("config.story")
local entities = require("config.entities")
local bindings = require("config.bindings")
local State = require("state")
local Checkpoint = require("checkpoint")
local Home = require("home")
local Adventure = require("adventure")
local Terrain = require("terrain")
local Reference = require("reference_map")
local Rig = require("rig")
local Surface = require("surface_water")
local HUD = require("hud")
local Letter = require("letter_ui")
local Quest = require("main_quest")
local GuidePath = require("guide_path")
local NavigationMap = require("navigation_map")
local Route = require("config.routes")
local Network = require("land_network")
local Overworld = require("overworld")
local RouteView = require("route_view")
local Equipment = require("equipment")
local Landmark = require("landmarks")
assert(entities.Bosses[story.Nights[1].bossId].name == "锁潮煞")
local Audio, Director, Keyboard = Dora.Audio, Dora.Director, Dora.Keyboard
local V = Dora.Vec2
local View = Dora.View
local viewport={}

local root = Dora.Node()
Director.ui:addChild(root)
Director.clearColor = S.ink(0x122639)
local overworld=Overworld.new(root)
local world=overworld:mount("home")
local home, indoorAvatar, tableBell = Home.build(root)
local homeBackdrop=S.draw(root,-1)
local hud = Dora.Node()
hud.order = 10
root:addChild(hud)
local interface=HUD.new(hud)
local letter=Letter.new(root)
local navigationMap=NavigationMap.new(root)
local worldPin,housePin=HUD.pin(world),HUD.pin(home)
local worldGuide,indoorGuide=S.draw(world,3),S.draw(home,50)

local updateBridge=Reference.tideBridge(world,room.bridge)
local reflection = S.draw(world,-1200)
local marker = S.draw(world,-1100)
local redReply = S.draw(world,4)
local wash = S.draw(root,4)
local rain = S.draw(root,5)
local passage=S.draw(root,30)
local passageText=assert(Dora.Label("sarasa-mono-sc-regular",17))
passageText.color3=S.ink(0xf5dbad):toColor3()
passage:addChild(passageText)
passage.visible=false

local function screenRect(node,x,y,w,h,color,alpha)
  S.poly(node,{{x,y},{x+w,y},{x+w,y+h},{x,y+h}},color,alpha)
end

local function homeHeight(u,v)
  return Reference.height("home",u,v)
end

local homeEntries=Route.home
local homeDoor=room.door
local hubTargets={door=homeDoor,bell=room.bell,reunion=room.reunion}
local crown,towerHeight,reedNodes=Reference.buildHome(world,overworld:mountBank("home"))
local dockX,dockY=table.unpack(Route.villageDock)
local homeBoat=RouteView.build(world,Route.get("home","village"),dockX,dockY,
  function() return homeHeight(dockX,dockY) end,"淹水村渡口")
local porch=Landmark.home(world)
local towerZ=towerHeight*.69+homeHeight(table.unpack(room.tower))

local function glow(parent,x,y,w,ratio,z,order)
  local n = assert(S.image(parent,"light_pool",w,x,y,z,order))
  n.anchor=V(.5,.5)
  n.scaleY=n.scaleX*ratio
  return n
end

local lights = {}
for i,spec in ipairs(room.lanterns) do
  local x,y,h=table.unpack(spec)
  local z=homeHeight(x,y)
  S.lantern(world,spec,z)
  lights[i] = {
    halo=glow(world,x,y,82,1,z+h+1,-900),
    floor=glow(world,x,y,108,.4,z+2,-1000),
  }
end
local distantGlow=glow(world,room.towerLight[1],room.towerLight[2],151,.93,towerZ,2)
local npcGlow=glow(world,0,0,108,.53,10,-900)
local ferryLight=glow(world,0,0,88,.65,10,0)
ferryLight.opacity=0
npcGlow.opacity=0

local reeds = {}
for i,spec in ipairs(room.reeds) do
  local n=reedNodes[i]
  reeds[i] = {node=n,bend=0,velocity=0,rest=i*.79}
end

local function floatingLamp(x,y)
  local n=assert(S.image(world,"reference/floating",17,x,y,-12,math.floor(-y)))
  n.anchor=V(.5,.19)
  local a=glow(world,x,y,74,.59,6,-901)
  return {x=x,y=y,node=n,amber=a}
end
local floaters={}
for _,p in ipairs({{-14.22,-4.72},{-1.18,-8.01},{11.2,-6.8},{14.04,2.01},{6.97,6.70},{22.84,-6.99}}) do
  floaters[#floaters+1]=floatingLamp(Reference.xy("home",table.unpack(p)))
end
for _,p in ipairs({{-13.12,-5.57},{-8.97,-8.86},{.93,-7.16},{8.07,-7.64},{14.05,-4.86},
    {14.97,-.46},{5.5,4.6},{-.98,8.68},{25.4,4.7}}) do
  local u,v=Reference.xy("home",table.unpack(p))
  S.image(world,"reference/lotus",27,u,v,0,-1370)
end

local player=Rig.new(world,"fisher",true)
local alan=Rig.new(world,"alan",true)
alan.root.visible=false
alan:setLantern(true)

local x,y,now = room.spawn[1],room.spawn[2],0
local hubZoom
local tide,dawn,dawnTarget = 0,0,false
local state = State.new()
local adventure
local inside, indoorX, indoorY = true, table.unpack(Home.spawn)
local bellTime,nextStrike,firstBell = nil,1,false
local replyAge
local alanX,reunionStarted,reunionDone = room.bridge.finish+21,false,false
local textTime,stepDistance = 0,0
local radius = 7
local strikes={.19,.49}
local firstFlash,secondFlash,flashLength=.89,1.45,.32
local replyFocus,replyTransition,replyEnd=2.02,5.6,9

local function say(msg,seconds)
  interface:say(msg)
  textTime=seconds or 3.5
end

local function lowBridge(x0,y0,progress)
  local b=room.bridge
  if not G.inRect({b.start,b.y,b.finish-b.start,b.width},x0,y0) then return false end
  local segment=math.min(b.segments, math.floor((x0-b.start)*b.segments/(b.finish-b.start))+1)
  return (progress or tide) >= S.bridgeThreshold(segment,b.segments)
end

local function floorAt(px,py)
  return Reference.ground("home",px,py) or lowBridge(px,py)
end

local function wetAt(px,py,progress)
  local gx,gy=Network.global("home",px,py)
  if Network.match("home",gx,gy,0) then return false end
  if progress<.83 and G.inRect(room.damp,px,py) then return true end
  return not (Reference.ground("home",px,py) or lowBridge(px,py,progress))
end

local water=Surface.new(world,-1210,-120,-60,1320,600,wetAt)

local function hubFootprint(px,py)
  return floorAt(px-radius,py) and floorAt(px+radius,py) and floorAt(px,py-radius) and floorAt(px,py+radius)
end

local function canWalk(px,py)
  return hubFootprint(px,py) and Reference.walkable("home",px,py)
end

local function hubWalkAt(px,py)
  return canWalk(px,py) or (not hubFootprint(px,py) and Network.trace("home",px,py,state))
end

local function near(site)
  local dx,dy = x-site[1], y-site[2]
  return dx*dx+dy*dy <= site[3]*site[3]
end

local function ring()
  bellTime,nextStrike=0,1
  if not inside and not (adventure and adventure:active()) then player:react() end
end

local function watchingTower()
  return replyAge~=nil and replyAge<replyFocus
end

local function updateQuest(area,px,py,waitingForBell)
  local title=story.Nights[state.night].title:match(" · (.+)$")
  local task,destination,target,complete=Quest.current(state,tide,watchingTower(),reunionStarted,waitingForBell)
  interface:quest(title,task,complete)
  if not destination then return end
  if area=="home" and inside then
    local site=destination=="home" and Home.guideTargets[target] or Home.guideTargets.door
    return {site.x,site.y},site.radius-5
  end
  if area~=destination then return Quest.waypoint(area,px,py,destination,state) end
  if area~="home" then return Quest.localPoint(area,target,state,px,py) end
  local site=hubTargets[target] or homeDoor
  return site,site[3]-4
end

local function updateHubQuest()
  return updateQuest("home",x,y)
end

local function placeIndoorAvatar()
  indoorAvatar.root.position=V(indoorX,indoorY)
  indoorAvatar.root.order=math.floor(-indoorY)
  tableBell.visible=(state.night==1 and not state.inventory.bell) or state.night==3
end

local function drawGuide(node,px,py,target,threshold,projected,ground)
  node:clear()
  if not target then return end
  local dx,dy=target[1]-px,target[2]-py
  local distance=math.sqrt(dx*dx+dy*dy)
  if distance<=threshold then return end
  if projected then
    px,py=G.project(px,py,1+(ground or 0))
    dy=dy*.81
  end
  local length=math.sqrt(dx*dx+dy*dy)
  dx,dy=dx/length,dy/length
  local reach=22+2*math.sin(now*3)
  local tx,ty=px+dx*reach,py+dy*reach
  local alpha=math.floor(196*math.min(1,(distance-threshold)/30)*(.83+.17*math.sin(now*3)))
  node:drawDot(V(tx,ty),7,S.ink(0xffc168,math.floor(alpha*.15)))
  node:drawDot(V(tx,ty),4,S.ink(0xffd88b,math.floor(alpha*.32)))
  local bx,by=tx-6*dx,ty-6*dy
  S.line(node,bx-3*dy,by+3*dx,tx,ty,1.15,0xffe6a6,alpha)
  S.line(node,bx+3*dy,by-3*dx,tx,ty,1.15,0xffe6a6,alpha)
  node:drawDot(V(bx-3*dx,by-3*dy),1.5,S.ink(0xffd88b,math.floor(alpha*.57)))
end

local indoorPath,worldPath={},{}
local endingClock
local function toggleMap()
  local open=not navigationMap.open
  if open then
    if adventure:active() then
      navigationMap:locate(adventure.name,adventure.x,adventure.y,tide,state,adventure:playerHeight())
    elseif inside then
      navigationMap:locate("interior",indoorX,indoorY,tide,state)
    else
      local roadHeight
      if not hubFootprint(x,y) then
        local _,_,height=Network.trace("home",x,y,state)
        roadHeight=height
      end
      navigationMap:locate("home",x,y,tide,state,roadHeight or homeHeight(x,y))
    end
  end
  navigationMap:setOpen(open)
  hud.visible=not open
end
local journey

local function beginTravel(route,destination,rig,siteX,siteY,z,arrive,offset)
  local x0,y0,deckHeight=RouteView.endPoint(route,siteX,siteY,offset)
  local targetX,targetY=G.project(x0,y0,deckHeight or z)
  local start=rig.root.position
  journey={elapsed=0,arrive=arrive,rig=rig,start=start,x=targetX,y=targetY}
  passageText.text=Route.label(route,destination)
  passage.visible=true
end

local function advanceTravel(dt)
  local t=journey
  t.elapsed=t.elapsed+dt
  local alpha
  if t.elapsed<.48 then
    local k=math.min(1,t.elapsed/.40)
    local drift=k*k*(3-2*k)
    t.rig.root.position=V(t.start.x+(t.x-t.start.x)*drift,t.start.y+(t.y-t.start.y)*drift)
    t.rig:update(dt,(t.x-t.start.x)*2,(t.y-t.start.y)*2,false)
    alpha=math.max(0,(t.elapsed-.16)/.32)
  else
    if t.arrive then
      local arrive=t.arrive
      t.arrive=nil
      arrive()
    end
    alpha=math.max(0,1-(t.elapsed-.48)/.25)
  end
  passage:clear()
  screenRect(passage,-viewport.width/2,-viewport.height/2,viewport.width,viewport.height,
    0x111a29,math.floor(alpha*255))
  passageText.opacity=alpha
  if t.elapsed>=.73 then journey=nil; passage.visible=false end
end

local function ringAtSite()
  if state.night>=3 and not state.inventory.bell then
    say("铜铃留在安全屋。今晚换你点灯。")
    return
  end
  if state.night~=1 then
    ring()
    say("平安铜铃响了两声。")
    return
  end
  if not state.inventory.bell then say("平安铜铃还在安全屋的桌上。"); return end
  if bellTime then return end
  if not firstBell and near(room.bell) then
    ring()
    firstBell=true
    state.worldFlags.bridgeBellRung=true
    replyAge=0
    textTime=0
    print("[NightOne] home_bridge_bell")
  elseif firstBell and tide >= .90 and near(room.reunion) then
    if reunionStarted and state.night==1 then return end
    reunionStarted=true
    ring()
    say("远处的灯楼没有闪。一盏提灯踏上了桥。",4)
    print("[NightOne] bridge_reunion")
  elseif not firstBell then
    ring()
    say("平安铃响了两声。靠近桥头亮点才能看清灯楼回应。")
  else
    ring()
  end
end

local function setInside(value)
  inside=value
  home.visible=value
  homeBackdrop.visible=value
  overworld:show(not value)
  if value then
    overworld.x,overworld.y=nil,nil
  elseif not overworld.x then
    local u,v=G.project(x,y,19+homeHeight(x,y))
    overworld:follow("home",u,v,0,viewport.zoom,viewport,0,0,true)
  end
  world.visible=true
  player.root.visible=not value
  rain.visible=not value
  wash.visible=not value
end

local function showNightLetter()
  textTime=0
  interface:advance(0,false)
  interface:hintText()
  interface:status(state,1-tide,"安全屋")
  HUD.showPin(housePin)
  indoorGuide:clear()
  letter:open(state.night)
end

local function finishLetterPage()
  if not letter:advance() then return end
  if state.night==1 and not state.worldFlags.noteRead then
    state.worldFlags.noteRead=true
    print("[NightOne] note_read")
  elseif state.night>1 then
    state.worldFlags.lastLetterRead=state.night
    if not Checkpoint.write(state) then say("短笺已收起，下次休息时会保存。") end
  end
end

local function interact(smoothRoutes)
  if not inside then
    if near(homeDoor) then
      player:react()
      if state.night==4 and state.worldFlags.seawallSealed then
        if not state.worldFlags.houseBellHung then
          state.worldFlags.houseBellHung=true
          endingClock=0
          say(State.trueEnding(state) and "顺风千里 · 晨雾中的红灯渡阿汐远行。" or "灯火如常 · 白苇渡全员平安。",9)
          Checkpoint.write(state)
          print("[Campaign] ending "..(State.trueEnding(state) and "true" or "normal"))
        end
        return
      end
      indoorX,indoorY=0,-109
      setInside(true)
      say("回到安全屋。")
    else
      for _,entry in ipairs(homeEntries) do
        if near(entry) and (not smoothRoutes or Route.get("home",entry[4])[1]=="boat") then
          if entry[4]=="tower" and not Network.towerOpen(state) then
            say("先在第三夜平息旧天后宫的钟灵。")
            return
          end
          local function arrive()
            rain.visible,wash.visible=false,false
            adventure:enter(entry[4],"home")
          end
          if smoothRoutes then
            beginTravel(Route.get("home",entry[4]),entry[5],player,dockX,dockY,
              homeHeight(dockX,dockY),arrive)
          else arrive() end
          return
        end
      end
    end
    return
  end

  local site=Home.siteAt(indoorX,indoorY)
  if not site then return end
  indoorAvatar:react()
  if site.id=="note" then
    if state.night==1 and not state.inventory.bell then
      state.inventory.bell=true
      tableBell.visible=false
      say("拿到了平安铜铃。出门往东，去断桥头按 R 摇两下。")
      print("[NightOne] peace_bell_collected")
    else
      say(bindings.note,6)
    end
  elseif site.id=="chest" then
    say(state.night==1 and not state.inventory.bell and "平安铜铃就在桌上。"
      or "木箱里收着备用的渡船绳。")
  elseif site.id=="altar" then
    if State.offer(state) then
      say("线香燃起。供奉值 +1。")
      print("[NightOne] mazu_offering_1")
    else
      say("今夜的香已经上过，烛火仍亮着。")
    end
  elseif site.id=="bed" then
    state.hp=100
    if State.advance(state) then
      indoorX,indoorY=table.unpack(Home.spawn)
      placeIndoorAvatar()
      updateHubQuest()
      showNightLetter()
      print("[Campaign] night "..state.night)
    else
      say(story.FloatingTexts.home_bed)
    end
    if not Checkpoint.write(state) then say("本次进度还在，木床存档写入失败。") end
  elseif site.id=="door" then
    if state.night==1 and not state.inventory.bell then
      say("带上桌上的平安铜铃再出门。")
      return
    end
    x,y=table.unpack(homeDoor)
    setInside(false)
    print("[NightOne] safehouse_exited")
  end
end

local function reset(saved)
  x,y=room.spawn[1],room.spawn[2]
  tide,dawn,dawnTarget=0,0,false
  state=saved or State.new()
  if state.worldFlags.gateOpened then tide=1; state.waterLevel="low_tide" end
  endingClock=nil
  ferryLight.opacity=0
  if adventure then adventure:leave(); adventure:resetScenery(state) end
  bellTime,nextStrike,replyAge=nil,1,nil
  alanX,reunionStarted,reunionDone=room.bridge.finish+21,state.worldFlags.reunited or false,state.worldFlags.reunited or false
  if reunionDone then
    alanX=room.reunion[1]+26
    state.worldFlags.bridgeBellRung=true
  end
  firstBell=state.worldFlags.bridgeBellRung or false
  letter:close()
  letter:caption(nil)
  redReply:clear()
  water:clear()
  stepDistance=0
  for _,f in ipairs(floaters) do f.height,f.vy=0,0 end
  indoorX,indoorY=table.unpack(Home.spawn)
  setInside(true)
  placeIndoorAvatar()
  updateHubQuest()
  textTime=0
  interface:advance(0,false)
  interface:status(state,1-tide,"安全屋")
  if (state.night==1 and not state.worldFlags.noteRead)
    or (state.night>1 and state.worldFlags.lastLetterRead~=state.night) then
    showNightLetter()
  elseif saved then
    say("已从安全屋木床继续之前的夜晚。")
  end
end

local function walkableArea(key,u,v)
  return key=="home" and canWalk(u,v) or key~="home" and adventure:groundWalk(key,u,v)
end

local function crossLand(key,u,v,dx,dy)
  local target,nx,ny=Network.destination(key,u,v,state,walkableArea)
  if not target then return false end
  print("[R9 Land] "..key.." -> "..target)
  local facingX,facingY=dx,dy
  local speed=math.sqrt(dx*dx+dy*dy)
  if speed>0 then facingX,facingY=dx/speed,dy/speed end
  if target=="home" then
    adventure:leave()
    x,y=nx,ny
    setInside(false)
    overworld:placeTraveler(player.root,"home",x,y,homeHeight(x,y),false)
    player:update(.016,facingX*154,facingY*154,false)
    player.root.order=math.floor(-y)
    hubZoom=viewport.zoom
  else
    rain.visible,wash.visible=false,false
    adventure:enter(target,key,{x=nx,y=ny,dx=facingX,dy=facingY})
  end
  return true
end

local function placeHubPlayer()
  local height
  if not hubFootprint(x,y) then
    local _,_,z=Network.trace("home",x,y,state)
    height=z
  end
  local z=height or homeHeight(x,y)
  overworld:placeTraveler(player.root,"home",x,y,z,height~=nil)
  return z
end

local function move(directionX,directionY,dt)
  local len=math.sqrt(directionX^2+directionY^2)
  if len==0 then return false end
  if inside then
    local stride=bindings.normalSpeed*dt/len
    local ox,oy=indoorX,indoorY
    if Home.canWalk(indoorX+directionX*stride,indoorY) then indoorX=indoorX+directionX*stride end
    if Home.canWalk(indoorX,indoorY+directionY*stride) then indoorY=indoorY+directionY*stride end
    return indoorX~=ox or indoorY~=oy
  end
  local damp=tide<.83 and G.inRect(room.damp,x,y)
  local distance=bindings.normalSpeed*(damp and entities.Player.shallowWaterFactor or 1)*dt
  local dx,dy=directionX/len*distance,directionY/len*distance
  local ox,oy=x,y
  if hubWalkAt(x+dx,y+dy) then
    x,y=x+dx,y+dy
  else
    if dx~=0 and hubWalkAt(x+dx,y) then x=x+dx end
    if dy~=0 and hubWalkAt(x,y+dy) then y=y+dy end
  end
  local moved=x~=ox or y~=oy
  local crossed=moved and crossLand("home",x,y,x-ox,y-oy)
  if not crossed then placeHubPlayer() end
  return moved,crossed
end

local function pulse(t,begin,span)
  if not t or t<begin or t>begin+span then return 0 end
  return math.sin(math.pi*(t-begin)/span)
end

local function drawWeather()
  wash:clear()
  rain:clear()
  local width,height=viewport.width,viewport.height
  if dawn>.001 then
    screenRect(wash,-width/2,-height/2,width,height,0xffbb73,math.floor(dawn*24))
  end
  local alpha=math.floor(64*(1-dawn))
  if alpha==0 then return end
  local scale=viewport.uiScale
  for i=1,105 do
    local px=((i*173.71-now*(165+(i%7)*12))*scale)%(width+30)-width/2
    local py=((i*201.37-now*(122+(i%4)*18))*scale)%(height+30)-height/2
    local len=(5+i%10)*scale
    S.line(rain,px,py,px-len*.57,py-len,.45*scale,0xa2c2d5,alpha)
  end
  for i=1,25 do
    local u=(i*211+now*(8+i%4))%width-width/2
    local v=(i*123-now*(4+i%3))%height-height/2
    S.pixel(rain,u,v,1+i%2,1,0xb4c3ac,math.floor(alpha*(.28+.23*math.sin(i+now))))
  end
end

local function updateLights(signal,dt)
  reflection:clear()
  for i,l in ipairs(lights) do
    local warm=(.8 + .09*math.sin(now*8.4+i*2.81)+.04*math.sin(now*17.7+i))
      *(1-dawn*.72)
    l.halo.opacity=warm*.70
    l.floor.opacity=warm*.63
    local sx,sy=table.unpack(room.lanterns[i])
    local px,py=G.project(sx,sy+1,homeHeight(sx,sy))
    S.line(reflection,px-6,py,px+6,py,.65,0xdc9355,math.floor(warm*91))
  end
  distantGlow.opacity=(.39+signal*.58)*(1-dawn*.72)
  redReply:clear()
  if signal>0 then
    local lx,ly=G.project(room.towerLight[1],room.towerLight[2],towerZ)
    S.pixelGlow(redReply,lx,ly,24,0xf3402b,math.floor(signal*167))
    S.pixelGlow(redReply,lx,ly,12,0xff7150,math.floor(signal*211))
    redReply:drawDot(V(lx,ly),3,S.ink(0xffd488,math.floor(231*signal)))
  end
  for i=1,14 do
    local hx=room.towerLight[1]+math.sin(now*1.3+i*1.2)*8
    local hy=109-i*3
    local px,py=G.project(hx,hy)
    local alpha=math.floor((.28+signal*.7)*82*(1-i/18)*(1-dawn*.53))
    S.line(reflection,px-3-i*.51,py,px+3+i*.6,py,.64,0xea8a4f,alpha)
  end
  for i,f in ipairs(floaters) do
    local z,roll=water:float(f,dt,-tide*8)
    S.at(f.node,f.x,f.y,z)
    f.node.angle=math.max(-12,math.min(12,roll))
    S.at(f.amber,f.x,f.y,z+5)
    f.amber.opacity=(.53+.11*math.sin(now*6.1+i))*(1-dawn*.74)
  end
end

local function advanceReply(dt)
  if not replyAge then return end
  if state.night~=1 or replyAge>=replyEnd then
    letter:caption(nil)
    replyAge=nil
    return
  end
  local prior=replyAge
  replyAge=replyAge+dt
  if prior<secondFlash and replyAge>=secondFlash then
    letter:caption(story.BridgeReply.received)
  elseif prior<replyTransition and replyAge>=replyTransition then
    letter:caption(not inside and not adventure:active() and not state.worldFlags.gateOpened
      and story.BridgeReply.next or nil)
  end
end

adventure=Adventure.new(root,viewport,{
  landCross=crossLand,
  hubActor=function(value) player.root.visible=value; alan.root.visible=false end,
  state=function() return state end,
  time=function() return now end,
  say=say,
  ring=ring,
  travel=beginTravel,
  openGate=function()return State.openGate(state) end,
  returnHome=function(from)
    for _,entry in ipairs(homeEntries) do
      if entry[4]==from then
        if entry.arrival then x,y=table.unpack(entry.arrival)
        else x,y=entry[1],entry[2]-4 end
        break
      end
    end
    setInside(false)
    overworld:placeTraveler(player.root,"home",x,y,homeHeight(x,y),false)
    local px,py=G.project(x,y,18+homeHeight(x,y))
    overworld:follow("home",px,py,0,viewport.zoom,viewport,0,0,true)
  end,
  respawn=function()
    state.hp=100
    indoorX,indoorY=table.unpack(Home.spawn)
    setInside(true)
    placeIndoorAvatar()
    say("你在安全屋醒来，已经拾取的道具和进度保留。",5)
  end,
  quest=updateQuest,
  drawGuide=drawGuide,
  hud=function(hint,important)
    interface:hintText(hint,important)
    local weather=({"暴雨夜","海雾","雷雨与强风","退浪"})[state.night]
    interface:status(state,1-tide,weather,adventure.dodgeCooldown)
  end,
},overworld)
adventure:prepareWorld()

local function layoutViewport(width,height)
  if width<=0 or height<=0 then return end
  if viewport.width==width and viewport.height==height then return end
  viewport.width,viewport.height=width,height
  viewport.uiScale=math.min(height/720,width/700)
  viewport.zoom=bindings.cameraZoom*math.max(width/1100,height/585)
  interface:layout(width,height,viewport.uiScale)
  letter:layout(width,height,viewport.uiScale)
  navigationMap:layout(width,height,viewport.uiScale)
  local roomScale=math.min(width*.92/Home.frame.width,height*.84/Home.frame.height)
  home.scaleX,home.scaleY=roomScale,roomScale
  home.position=V(0,-Home.frame.centerY*roomScale)
  homeBackdrop:clear()
  screenRect(homeBackdrop,-width/2,-height/2,width,height,0x151c27)
  passageText.scaleX,passageText.scaleY=viewport.uiScale,viewport.uiScale
end

layoutViewport(View.size.width,View.size.height)
reset(Checkpoint.read())
local leftWasPressed=false
root:schedule(function(dt)
  local leftPressed=Dora.Mouse.leftButtonPressed
  local mouseClick=leftPressed and not leftWasPressed
  leftWasPressed=leftPressed
  dt=math.min(dt,.045)
  now=now+dt
  local size=View.size
  layoutViewport(size.width,size.height)
  if journey then advanceTravel(dt); return false end
  local cursor,visual=Dora.Mouse.position,Dora.App.visualSize
  local mouseX,mouseY
  if visual.width>0 and visual.height>0 then
    mouseX,mouseY=viewport.width*(cursor.x/visual.width-.5),viewport.height*(.5-cursor.y/visual.height)
  end
  if Keyboard:isKeyDown("BackSpace") then
    if navigationMap.open then toggleMap() end
    reset()
    return false
  end
  if letter.pages then
    if Keyboard:isKeyDown("E") or Keyboard:isKeyDown("Space")
      or (mouseClick and mouseX and letter:continueAt(mouseX,mouseY)) then
      finishLetterPage()
    end
    return false
  end
  local overMap=mouseX and navigationMap:pointer(mouseX,mouseY,mouseClick,Dora.Mouse.wheel.y)
  if Keyboard:isKeyDown("M") or (mouseClick and overMap)
    or (navigationMap.open and Keyboard:isKeyDown("Escape")) then
    toggleMap()
    return false
  end
  if navigationMap.open then return false end
  if Keyboard:isKeyDown("F1") then
    state.night=1
    state.hp=100
    state.defeated.boss_tide_sha=nil
    state.worldFlags.tideShaCalmed=false
    state.worldFlags.gateOpened=false
    state.inventory.hammer=true
    state.inventory.bow=true
    state.inventory.herbs=math.max(state.inventory.herbs or 0,2)
    state.tool="hammer"
    inside=false
    home.visible,homeBackdrop.visible=false,false
    rain.visible,wash.visible=false,false
    adventure:enter("gate","home")
    say("已直达旧海闸 · 锁潮煞验收（已配重锤/猎弓，Q 切换）",3.0)
    return false
  end
  textTime=math.max(0,textTime-dt)
  interface:advance(dt,textTime>0)
  advanceReply(dt)
  for i,key in ipairs(Equipment.order) do
    if Equipment.available(state,key) and Keyboard:isKeyDown(Equipment.keys[i]) then
      state.tool=key
      break
    end
  end
  if Keyboard:isKeyDown("Q") then
    local current=0
    for i,key in ipairs(Equipment.order) do if key==state.tool then current=i end end
    for step=1,#Equipment.order do
      local key=Equipment.order[(current+step-1)%#Equipment.order+1]
      if Equipment.available(state,key) then state.tool=key; break end
    end
  end
  if Keyboard:isKeyDown("F") then
    say(State.bless(state) and "妈祖庇护已生效。" or "庇护需要两点供奉，每夜限一次。")
  end
  if Keyboard:isKeyDown("H") and state.inventory.herbs>0 and state.hp<100 then
    state.inventory.herbs=state.inventory.herbs-1
    state.hp=math.min(100,state.hp+32)
    say("海边草药恢复了生命。")
  end
  if state.worldFlags.gateOpened then tide=math.min(1,tide+dt*.21) end
  if bellTime then
    bellTime=bellTime+dt
    while nextStrike<=#strikes and bellTime>=strikes[nextStrike] do
      Audio:play("assets/bell_strike.wav"); nextStrike=nextStrike+1
    end
    if bellTime>2.5 then bellTime=nil end
  end
  if overworld.canvas.visible then
    updateBridge(tide)
    for night,decoration in pairs(porch) do decoration.visible=state.night==night end
    adventure:updateScenery(now,state,adventure:active() and adventure.name or nil)
  end
  if adventure:active() then
    worldGuide:clear()
    adventure:update(dt,mouseClick)
    return false
  end
  if state.worldFlags.seawallSealed then dawnTarget=true end
  if not inside and not watchingTower() and Keyboard:isKeyDown("R") then ringAtSite() end
  if not watchingTower() and Keyboard:isKeyDown("E") then
    interact(true)
    if letter.pages or adventure:active() or journey then return false end
  end
  if tide>=.90 and state.waterLevel=="draining" then
    state.waterLevel="low_tide"
    say("通往灯楼的石桥已露出来。回桥中央，再摇两下。",4.2)
    print("[NightOne] bridge_fully_walkable")
  end
  dawn=math.max(0,math.min(1,dawn+(dawnTarget and 1 or -1)*dt*.46))
  local dx=(Keyboard:isKeyPressed("D") and 1 or 0)-(Keyboard:isKeyPressed("A") and 1 or 0)
  local dy=(Keyboard:isKeyPressed("W") and 1 or 0)-(Keyboard:isKeyPressed("S") and 1 or 0)
  if watchingTower() then dx,dy=0,0 end
  local oldX,oldY=x,y
  local oldIndoorX,oldIndoorY=indoorX,indoorY
  local moving,crossed=move(dx,dy,dt)
  if crossed then return false end
  local realtime=math.max(dt,.001)
  local nextPlace,reach=updateHubQuest()
  if inside then
    placeIndoorAvatar()
    indoorAvatar:update(dt,(indoorX-oldIndoorX)/realtime,(indoorY-oldIndoorY)/realtime,false)
    local point,threshold=GuidePath.next(indoorPath,indoorX,indoorY,nextPlace,reach,Home.canWalk,now)
    drawGuide(indoorGuide,indoorX,indoorY,point,threshold)
    interface:status(state,1-tide,"安全屋")
    local site=Home.siteAt(indoorX,indoorY)
    local deskBell=site and site.id=="note" and state.night==1 and not state.inventory.bell
    interface:hintText(site and ("E  "..(deskBell and "拿取平安铜铃" or site.prompt)))
    if site then HUD.showPin(housePin,site.x,site.y+12,"E")
    else HUD.showPin(housePin) end
    return false
  end
  local wet=wetAt(x,y,tide)
  if moving and wet then
    stepDistance=stepDistance+math.sqrt((x-oldX)^2+(y-oldY)^2)
    if stepDistance>=10 then
      water:impact(x,y,19)
      stepDistance=stepDistance-10
    end
  else
    stepDistance=0
  end
  local ground=placeHubPlayer()
  local px,py=G.project(x,y,19+ground)
  local targetZoom=viewport.zoom
  if watchingTower() then
    local lampX,lampY=G.project(room.towerLight[1],room.towerLight[2],towerZ)
    targetZoom=math.min(targetZoom,viewport.width/(math.abs(lampX-px)+116))
    px,py=(px+lampX)/2,py+(lampY-py)*.35
  end
  hubZoom=hubZoom or targetZoom
  hubZoom=hubZoom+(targetZoom-hubZoom)*(1-math.exp(-dt*8.5))
  overworld:follow("home",px,py,dt,hubZoom,viewport)
  local point,threshold=GuidePath.next(worldPath,x,y,nextPlace,reach,hubWalkAt,now)
  drawGuide(worldGuide,x,y,point,threshold,true,ground)
  player:setLantern(state.night==3 and state.inventory.lantern)
  player:setTool(state.tool)
  player:update(dt,(x-oldX)/realtime,(y-oldY)/realtime,wet,bellTime)

  if reunionStarted and state.night==1 then
    alan.root.visible=true
    local target=room.reunion[1]+26
    local oldAlanX=alanX
    alanX=math.max(target,alanX-dt*53)
    S.at(alan.root,alanX,room.reunion[2],homeHeight(alanX,room.reunion[2]))
    alan.root.order=-197
    alan:update(dt,(alanX-oldAlanX)/realtime,0,false)
    npcGlow.position=alan:lampPoint(world,-9)
    npcGlow.opacity=.75
    if alanX==target and not reunionDone then
      reunionDone=true
      state.worldFlags.reunited=true
      say(bindings.reunion,5.5)
      print("[NightOne] reunion_arrived")
    end
  else
    alan.root.visible=false
    npcGlow.opacity=0
  end

  local strength=(1-dawn*.85)*(6+2.8*math.sin(now*1.6)+1.6*math.sin(now*3.7))
  crown.angle=math.sin(now*2.1)*strength*.28
  local treeX,treeY=Reference.xy("home",-10.18,1.92)
  crown.opacity=y>treeY and y<treeY+58 and math.abs(x-treeX)<34 and .62 or 1
  for i,entry in ipairs(reeds) do
    local spec=room.reeds[i]
    local ox,oy=spec[1]-x,spec[2]-y
    local distance=math.sqrt(ox^2+oy^2)
    local touch=moving and math.max(0,1-distance/31)*(dx~=0 and dx or (ox>=0 and 1 or -1))*20 or 0
    local target=strength*(.9+.21*math.sin(now*2-entry.rest))+touch
    entry.velocity=entry.velocity+(target-entry.bend)*dt*48
    entry.velocity=entry.velocity*math.exp(-dt*6)
    entry.bend=entry.bend+entry.velocity*dt
    entry.node.angle=entry.bend*.70
  end

  water:advance(dt,tide,1-dawn,x,y)
  water:paint(x,y)
  homeBoat.y=math.sin(now*2.2)*1.2
  updateLights(pulse(replyAge,firstFlash,flashLength)+pulse(replyAge,secondFlash,flashLength),dt)
  drawWeather()

  marker:clear()
  if nextPlace==room.bell or nextPlace==room.reunion then
    local px,py=G.project(nextPlace[1],nextPlace[2],homeHeight(nextPlace[1],nextPlace[2]))
    marker:drawDot(V(px,py),5,S.ink(0xe2b872,math.floor(122+57*math.sin(now*3))))
    marker:drawDot(V(px,py),2,S.ink(0xffd78f))
  end
  if endingClock then
    if State.trueEnding(state) then
      S.at(ferryLight, x+70+endingClock*23, y-54-endingClock*2.3, 9)
      ferryLight.opacity=math.max(0, .95-endingClock*.15)
    end
    local prior=endingClock
    endingClock=endingClock+dt
    if State.trueEnding(state) and prior<1.2 and endingClock>=1.2 then
      Audio:play("assets/bell_strike.wav")
    end
  end
  local weather=dawn>.55 and "清晨" or ({"暴雨夜","海雾","雷雨与强风","退浪"})[state.night]
  interface:status(state,1-tide,weather)
  local focus,key,hint
  if state.night==1 and not firstBell and near(room.bell) then
    focus,key,hint=room.bell,"R","R  摇铃，望向对岸的灯楼"
  elseif state.night==1 and tide>=.90 and near(room.reunion) and not reunionStarted then
    focus,key,hint=room.reunion,"R","R  摇铃，等阿澜过桥"
  elseif near(homeDoor) and not state.worldFlags.houseBellHung then
    focus,key,hint=homeDoor,"E",state.worldFlags.seawallSealed and "E  挂回铜铃" or "E  回安全屋"
  else
    for _,p in ipairs(homeEntries) do
      if Route.get("home",p[4])[1]=="boat" and near(p) then
        focus,key,hint=p,"E","E  "..Route.label(Route.get("home",p[4]),p[5]); break
      end
    end
  end
  if focus then
    local u,v=G.project(focus[1],focus[2],14+homeHeight(focus[1],focus[2]))
    HUD.showPin(worldPin,u,v,key)
  else HUD.showPin(worldPin) end
  local routeHint,locked=Network.guide("home",x,y,state)
  interface:hintText(hint or routeHint,not hint and locked)
  return false
end)

print("[Campaign] 白苇渡四夜 ready")

