local function landArea()
  if adventure:active() then return adventure.name,adventure.x,adventure.y end
  return "home",x,y
end

local function landSetup(key,ax,ay)
  adventure:leave()
  setInside(false)
  assert(walkableArea(key,ax,ay),key.." invalid connector anchor "..ax..","..ay)
  local u,v=G.project(ax,ay,Network.height(key,ax,ay)-Network.areas[key][3]+19)
  overworld:follow(key,u,v,0,viewport.zoom,viewport,0,0,true)
  if key=="home" then x,y=ax,ay
  else adventure:enter(key,nil,{x=ax,y=ay}) end
end

local function walkRoad(road,reverse,locked,offset,nightOverride)
  local start,finish=road.a,road.b
  local anchor=road.from
  if reverse then start,finish,anchor=road.b,road.a,road.to end
  state=State.new()
  tide=1
  if not locked then
    state.night=nightOverride or (road.gate=="tower" and 3 or road.night or 1)
    if road.gate=="tower" and state.night==3 then state.defeated.boss_storm_bell=true end
    if road.flag then state.worldFlags[road.flag]=true end
  end
  offset=offset or 0
  landSetup(start,anchor[1],anchor[2]+offset)
  local bounds=#road.path
  local first,last,dir=1,bounds-1,1
  if reverse then first,last,dir=bounds,2,-1 end
  for i=first,last,dir do
    local a,b=road.path[i],road.path[i+dir]
    local steps=math.ceil(math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)/3)
    for j=1,steps do
      local gx,gy=a[1]+(b[1]-a[1])*j/steps,a[2]+(b[2]-a[2])*j/steps+offset
      local owner,ax,ay=landArea()
      local oldCameraX,oldCameraY=overworld.x,overworld.y
      local oldRig=owner=="home" and player or adventure.actor
      local oldScreenY=oldRig.root.position.y
      if oldRig.root.parent~=overworld.walkers then
        local _,originY=Network.origin(owner)
        oldScreenY=oldScreenY+originY
      end
      local oldGX,oldGY=Network.global(owner,ax,ay)
      local dx,dy=gx-oldGX,gy-oldGY
      local length=math.sqrt(dx*dx+dy*dy)
      if length>5 then
        if locked then
          local hint=Network.guide(owner,ax,ay,state)
          assert(hint==road.hint,"locked route did not show the quest hint: "..start.." -> "..finish)
          local edge,position=Network.match(owner,oldGX,oldGY)
          assert(edge==road and math.abs(Network.distanceFrom(road,owner,position)-Network.lockDistance(road))<=7,
            ("unexpected air-wall position on %s -> %s near %.1f,%.1f (distance %s)"):format(
              start,finish,oldGX,oldGY,edge==road and Network.distanceFrom(road,owner,position) or "off route"))
          return
        end
        error(("cannot walk %s -> %s near %.1f,%.1f"):format(start,finish,oldGX,oldGY))
      end
      if length>0 then
        if owner=="home" then move(dx,dy,length/bindings.normalSpeed)
        else adventure:step(dx,dy) end
      end
      local key,nx,ny=landArea()
      local rig=key=="home" and player or adventure.actor
      assert(rig.root.visible,"traveler disappeared during crossing")
      if road.levelEnds then
        local screenY=rig.root.position.y
        if rig.root.parent~=overworld.walkers then
          local _,originY=Network.origin(key)
          screenY=screenY+originY
        end
        assert(math.abs(screenY-oldScreenY)<8,"vertical jump on the seawall crossing")
      end
      if key~=owner then
        assert(not locked and key==finish,"unexpected crossing: "..start.." -> "..key)
        local xx,yy=Network.global(key,nx,ny)
        assert((xx-gx)^2+(yy-gy)^2<4,
          ("position jumped at %s -> %s, wanted %.1f,%.1f got %.1f,%.1f"):format(start,finish,gx,gy,xx,yy))
        assert(overworld.x==oldCameraX and overworld.y==oldCameraY,"camera jumped at the seam")
        assert(not journey and not passage.visible,"walking triggered the boat transition")
        return
      end
      if not walkableArea(key,nx,ny) then
        local onDeck=Network.trace(key,nx,ny,state)
        if onDeck then assert(rig.root.parent==overworld.walkers,"island bank can cover the walker on the bridge") end
      end
    end
  end
  error("route never crossed: "..start.." -> "..finish)
end

local function landPreview(index,distance)
  local road=Network.roads[index]
  landSetup(road.a,table.unpack(road.from))
  for _,seg in ipairs(road.segments) do
    if distance<=seg.start+seg.length then
      local step=distance-seg.start
      local gx,gy=seg.a[1]+step*seg.dx,seg.a[2]+step*seg.dy
      local u,v=Network.localXY(road.a,gx,gy)
      if road.a=="home" then x,y=u,v; placeHubPlayer()
      else adventure.x,adventure.y=u,v; adventure:placePlayer() end
      local p,q=G.project(u,v,19+Network.elevation(road,distance)-Network.areas[road.a][3])
      overworld:follow(road.a,p,q,0,viewport.zoom,viewport,0,0,true)
      return
    end
  end
end

local function verifyLandWorld()
  for _,r in ipairs(Network.roads) do
    walkRoad(r,false,false)
    walkRoad(r,true,false)
    if r.hint then walkRoad(r,false,true); walkRoad(r,true,true) end
  end
  for _,offset in ipairs({-9,9}) do
    walkRoad(Network.roads[1],false,false,offset)
    walkRoad(Network.roads[1],true,false,offset)
  end
  for _,offset in ipairs({-24,24}) do
    walkRoad(Network.roads[8],false,false,offset)
    walkRoad(Network.roads[8],true,false,offset)
  end
  -- Approach the stonework sideways from the shoreline in the reported area.
  local gateRoad=Network.roads[4]
  for _,bankY in ipairs({306,313,325}) do
    state=State.new()
    state.worldFlags.crackStoneBroken=true
    landSetup("gate",82,bankY)
    for _=1,16 do adventure:step(-3,0) end
    assert(adventure.name=="gate" and math.abs(adventure.x-34)<.1
      and adventure.actor.root.parent==overworld.walkers,"west gate entry catches a lateral step")
    local bridgeX,bridgeY=Network.global("gate",34,bankY)
    landSetup("quarry",table.unpack(gateRoad.from))
    adventure.x,adventure.y=Network.localXY("quarry",bridgeX,bridgeY)
    adventure:placePlayer()
    for _=1,16 do adventure:step(3,0) end
    assert(adventure.name=="gate" and math.abs(adventure.x-82)<.1
      and math.abs(adventure.y-bankY)<.1,"west gate entry shifted or blocked the return")
  end
  for _,f in ipairs(Network.ferries) do
    for reverse=1,2 do
      local source,at,dest=f[1],f[2],f[3]
      if reverse==2 then source,at,dest=f[3],f[4],f[1] end
      state=State.new()
      state.night=2
      state.worldFlags.reedSignal=true
      if source=="village" and dest=="wreck" then state.worldFlags.wreckFerryOpen=true end
      if source=="home" then
        adventure:leave()
        x,y=table.unpack(at)
        setInside(false)
        interact(true)
      else
        adventure:enter(source)
        local exit
        for _,site in ipairs(adventure.room.exits) do if site.to==dest then exit=site; break end end
        assert(exit and Route.get(source,dest)[1]=="boat","missing ferry")
        adventure:transport(exit,true)
      end
      assert(journey and passage.visible,"ferry skipped its transport")
      for i=1,34 do if journey then advanceTravel(.024) end end
      assert(landArea()==dest and not journey,"ferry did not arrive")
    end
  end
  local mainDock=Route.villageBoard
  state=State.new()
  landSetup("home",493,216)
  interact(true)
  assert(not journey,"the crossing bridge still boards a ferry")
  assert(walkableArea("home",mainDock[1],mainDock[2]),"the village dock has no walkable deck")
  print("[R9 LandQA] Nine footpaths both ways, three lanes each on the west bridge and seawall, west gate lateral entry, locks and four ferries both ways passed")
  reset()
end

local function verifyWreckFerry()
  local function fromDock(source,destination)
    adventure:enter(source)
    for _,exit in ipairs(adventure.room.exits) do
      if exit.to==destination then
        adventure.x,adventure.y=exit.x,exit.y
        adventure:placePlayer()
        assert(adventure:nearest().value==exit,"ferry interaction cannot be reached")
        return exit
      end
    end
    error("missing direct ferry")
  end
  local function finishTravel()
    assert(journey and passage.visible)
    for _=1,34 do if journey then advanceTravel(.024) end end
    assert(not journey and adventure.name=="village")
  end
  state=State.new()
  state.night=2
  state.worldFlags.reedSignal=true
  local toWreck=fromDock("village","wreck")
  assert(Quest.nextArea("village","wreck",state)=="salt")
  local reason=assert(Quest.ferryBlock("village",toWreck,state))
  adventure:update(.016,false)
  assert(interface.hint.visible and interface.hint.text==reason)
  adventure:transport(toWreck,true)
  assert(not journey and adventure.name=="village")

  local toVillage=fromDock("wreck","village")
  adventure:transport(toVillage,true)
  finishTravel()
  assert(not state.worldFlags.wreckFerryOpen and not State.canAdvance(state))

  state.worldFlags.ahaiRescued=true
  toVillage=fromDock("wreck","village")
  adventure:transport(toVillage,true)
  assert(not state.worldFlags.wreckFerryOpen)
  finishTravel()
  assert(state.worldFlags.wreckFerryOpen and State.canAdvance(state))
  assert(Quest.nextArea("village","wreck",state)=="wreck")

  local legacy=State.new()
  legacy.night=2
  legacy.worldFlags.bridgeShortcutDown=true
  assert(Checkpoint.write(legacy))
  local migrated=assert(Checkpoint.read())
  assert(migrated.worldFlags.wreckFerryOpen and State.canAdvance(migrated))
  print("[FerryQA] Village departure gate, safe early return, rescue unlock, and old save migration passed")
  reset()
end

local function verifyTerraces()
  local function climb(key,oldX,lower,upper)
    local u,start=Reference.xy(key,oldX,lower)
    local _,finish=Reference.xy(key,oldX,upper)
    landSetup(key,u,start)
    local low=Reference.height(key,u,start)
    local height=low
    local function step(direction)
      if key=="home" then move(0,direction,1.4/bindings.normalSpeed)
      else adventure:step(0,direction*1.4) end
      local area,px,py=landArea()
      assert(area==key and walkableArea(key,px,py),"blocked stairs: "..key)
      local z=Reference.height(key,px,py)
      local actor=key=="home" and player or adventure.actor
      assert(actor.root.visible and math.abs(actor.root.position.y-(.81*py+z))<.1)
      assert(math.abs(z-height)<6,"step height jumped")
      height=z
    end
    local count=math.ceil((finish-start)/1.4)
    for _=1,count do step(1) end
    assert(height>=low+20,key.." did not reach the high shelf")
    for _=1,count do step(-1) end
    assert(height==low,key.." did not return from the high shelf")
  end
  climb("home",1.28,1.8,7.15)
  for _,row in ipairs({2.2,2.65,3.05}) do
    local near,y=Reference.xy("home",1.45,row)
    local far=Reference.xy("home",4.55,row)
    landSetup("home",near,y)
    local count=math.ceil((far-near)/1.4)
    for _,direction in ipairs({1,-1}) do
      for _=1,count do
        local old=x
        move(direction,0,(far-near)/count/bindings.normalSpeed)
        assert((x-old)*direction>.5,("stair corner blocked at %.1f,%.1f"):format(old,y))
      end
    end
  end
  walkRoad(Network.roads[3],false,false,nil,4)
  walkRoad(Network.roads[3],true,false,nil,4)
  climb("quarry",-32.35,-.1,4.64)
  local u,v=Reference.xy("quarry",-37,3.40)
  assert(not walkableArea("quarry",u,v),"quarry cliff permits walking through the face")
  -- The lookout remains a local excursion even before the lower shortcut unlocks.
  local first,y=Reference.xy("quarry",-29.3,9.08)
  local last=Reference.xy("quarry",-22.9,9.08)
  landSetup("quarry",first,y)
  while adventure.x<last-.01 do
    local old=adventure.x
    adventure:step(math.min(2,last-old),0)
    assert(adventure.name=="quarry" and adventure.x>old,("lookout blocked at %.1f,%.1f"):format(old,y))
  end
  while adventure.x>first+.01 do
    local old=adventure.x
    adventure:step(-math.min(2,old-first),0)
    assert(adventure.name=="quarry" and adventure.x<old,"lookout return blocked")
  end
  local function lowerRoute(key,source,target)
    local function low(px,py) return Reference.height(key,px,py)<5 and walkableArea(key,px,py) end
    assert(low(source[1],source[2]) and low(target[1],target[2]),"expected low landing in "..key)
    local queue,seen={{0,0}},{["0:0"]=true}
    local index=1
    while index<=#queue do
      local a,b=table.unpack(queue[index])
      index=index+1
      local px,py=source[1]+a*6,source[2]+b*6
      if (px-target[1])^2+(py-target[2])^2<6^2 then return end
      for _,dir in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
        local u,v=dir[1],dir[2]
        local id=(a+u)..":"..(b+v)
        if not seen[id] and low(px+3*u,py+3*v) and low(px+6*u,py+6*v) then
          seen[id]=true
          queue[#queue+1]={a+u,b+v}
        end
      end
    end
    error(("no low approach in %s to %.1f,%.1f"):format(key,target[1],target[2]))
  end
  lowerRoute("home",room.door,Route.villageBoard)
  lowerRoute("home",room.door,Network.roads[2].from)
  tide=1
  lowerRoute("home",room.reunion,Network.roads[3].from)
  lowerRoute("quarry",{609,229},Network.roads[4].from)
  lowerRoute("quarry",{609,229},Network.roads[5].from)
  print("[TerrainQA] Original stairs and lookout walked both ways; dock and four exits reachable on low ground")
  reset()
end
