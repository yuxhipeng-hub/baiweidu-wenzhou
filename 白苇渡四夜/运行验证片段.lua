-- This is injected into a temporary copy for engine integration checks.
local verifyFrame=0
local function capture(name)
  local width,height=math.floor(viewport.width+.5),math.floor(viewport.height+.5)
  local target=Dora.RenderTarget(width,height)
  root.position=V(width/2,height/2)
  target:renderWithClear(root,S.ink(0x122639))
  root.position=V(0,0)
  Dora.thread(function() target:saveAsync("QA_OUTPUT/"..name..".png") end)
end
local function action(id,occurrence)
  occurrence=occurrence or 1
  for i,p in ipairs(adventure.room.points) do
    if p.id==id then
      occurrence=occurrence-1
      if occurrence==0 then
        adventure.x,adventure.y=p.x,p.y
        adventure:use(p,i)
        return
      end
    end
  end
  error("Unknown point "..id)
end
local function depart(roomName)
  for _,p in ipairs(adventure.room.exits) do
    if p.to==roomName then
      adventure:transport(p)
      return
    end
  end
  error("Missing connection")
end
local function reach(name)
  for _,p in ipairs(homeEntries) do
    if p[4]==name then
      x,y=p[1],p[2]
      interact()
      assert(adventure.name==name, name)
      return
    end
  end
  error("Missing village link")
end
local function enterHouse(px,py)
  x,y=table.unpack(homeDoor)
  interact()
  assert(inside)
  indoorX,indoorY=px,py
end
local function getUp()
  indoorX,indoorY=0,-120
  interact()
  assert(not inside)
end
local function strikeCover(index)
  local boss=assert(adventure.boss)
  local cover=assert(adventure.covers[index])
  local old=boss.r.windup
  boss.x,boss.y=cover.x,cover.y+96
  boss.dirX,boss.dirY=0,-1
  boss:phaseTo("windup")
  boss:update(old,adventure:bossEnv())
  assert(boss.phase=="charge")
  for _=1,15 do
    boss:update(.033,adventure:bossEnv())
    if boss.phase=="exposed" then return end
  end
  error("Charge should break on cover")
end
local function finishBoss(tool)
  local boss=assert(adventure.boss)
  assert(boss.phase=="exposed")
  for _=1,15 do
    if boss.phase=="dead" then return end
    assert(boss:attack(tool,boss.x+15,boss.y,adventure:bossEnv()))
  end
  error("Boss should be defeated")
end
local function validateRoute()
  local x,y=adventure.x,adventure.y
  assert(adventure:walkAt(x,y), adventure.name.." spawn")
  local pending, seen={{x,y}},{}
  local head, stride=1,12
  local function hash(a,b) return a..","..b end
  seen[hash(x,y)]=true
  while head<=#pending do
    local p=pending[head]; head=head+1
    for _,d in ipairs({{-1,0},{1,0},{0,-1},{0,1}}) do
      local a,b=p[1]+d[1]*stride,p[2]+d[2]*stride
      local key=hash(a,b)
      if not seen[key] and adventure:walkAt(a,b)
         and adventure:walkAt((a+p[1])/2,(b+p[2])/2) then
        seen[key]=true; pending[#pending+1]={a,b}
      end
    end
  end
  for _,list in ipairs({adventure.room.points,adventure.room.exits}) do
    for _,spot in ipairs(list) do
      local nearby=false
      for _,p in ipairs(pending) do
        if (p[1]-spot.x)^2+(p[2]-spot.y)^2<39^2 then nearby=true; break end
      end
      assert(nearby,adventure.name.." unreachable: "..spot.label)
    end
  end
end
local gallery={
  {"home",1,425,207},
  {"quarry",1,329,273},
  {"village",1,399,275},
  {"gate",1,382,275},
  {"interior",1},
  {"salt",2,410,251},
  {"reeds",2,395,251},
  {"wreck",2,407,282},
  {"granny",2,367,231},
  {"cliff",3,372,279},
  {"temple",3,381,272},
  {"tower",3,367,276},
  {"seawall",4,416,256},
  {"home",1,300,196,"terrace_01_home"},
  {"quarry",1,338,357,"terrace_02_quarry"},
  {"home",3,880,182,"route_01_beacon"},
  {"home",1,491,308,"route_02_east_land"},
  {"home",1,78,242,"route_03_west_bridge"},
  {"quarry",1,577,329,"route_04_quarry_low"},
  {"home",2,322,67,"route_05_village_dock"},
  {"reeds",2,508,177,"ferry_01_reed_mooring"},
  {"wreck",2,406,191,"ferry_02_wreck_braziers"},
  {"village",2,78,324,"ferry_03_village_locked"},
  {"village",2,78,324,"ferry_04_chart"},
}

local function bowSetup(x,y)
  if adventure:active() then adventure:leave() end
  world.visible,rain.visible,wash.visible=false,false,false
  state=State.new()
  state.night=2
  state.inventory.bow,state.tool=true,"bow"
  adventure:enter("wreck","reeds")
  adventure.x,adventure.y=x,y
  local actor=adventure.actor
  actor:update(.11,150,0,false)
  assert(actor.walkSheets.side.frame>0,"side walking frame loaded")
  assert(actor.sheetSprites.side.width==actor.walkSheets.side.w,"animation uses one frame")
  local boss=assert(adventure.boss)
  boss:phaseTo("hidden")
  local bx,by=G.project(boss.x,boss.y,Terrain.height(adventure.room,boss.y)+38)
  adventure:attackAt("bow",bx,by)
end

local function verify()
  verifyFrame=verifyFrame+1
  if verifyFrame==1 then
    for key in pairs(require("atlas")) do
      state.worldFlags.crackStoneBroken=key=="quarry" or nil
      adventure:enter(key)
      validateRoute()
    end
    state.worldFlags.crackStoneBroken=nil
    adventure:leave()
    state.rooms={}
    textTime=0
    print("[CampaignQA] All exploration rooms have reachable interactions and exits")
  elseif verifyFrame==3 then
    while letter.pages do finishLetterPage() end
    assert(state.worldFlags.noteRead)
    interact(); assert(state.inventory.bell)
    indoorX,indoorY=0,39; interact(); interact(); assert(state.offerings.points==1)
    assert(not canWalk(table.unpack(room.reunion,1,2)))
    getUp()
  elseif verifyFrame==32 then capture("village_close"); x,y=table.unpack(room.bell); ringAtSite(); assert(firstBell)
  elseif verifyFrame==64 then
    reach("quarry")
    for i=1,4 do action("ore",i) end
    action("hammer"); action("boulder"); action("shrineQuarry")
    assert(state.inventory.hammer and state.worldFlags.crackStoneBroken)
    depart("gate"); assert(adventure.name=="gate")
  elseif verifyFrame==87 then adventure.x,adventure.y=374,252
  elseif verifyFrame==95 then capture("locktide")
  elseif verifyFrame==96 then
    action("gate"); assert(not state.worldFlags.gateOpened)
    strikeCover(1); finishBoss("hammer"); assert(state.defeated.boss_tide_sha)
    action("gate"); assert(state.worldFlags.gateOpened)
    depart("home")
  elseif verifyFrame==407 then
    assert(canWalk(table.unpack(room.reunion,1,2)))
    x,y=table.unpack(room.reunion); ringAtSite(); assert(reunionStarted)
  elseif verifyFrame==560 then
    assert(state.worldFlags.reunited)
    enterHouse(-153,11)
    interact(); assert(state.night==2 and letter.pages)
    finishLetterPage()
    indoorX,indoorY=0,39; interact(); assert(state.offerings.points==2)
    assert(State.bless(state) and not State.bless(state))
    getUp(); reach("village"); action("bow")
    depart("salt"); action("salt"); action("herbs"); action("torch")
    assert(state.inventory.torch)
    depart("reeds"); action("compass")
    depart("wreck"); assert(adventure.name=="reeds")
    state.worldFlags.reedSignal=true
    depart("wreck"); assert(adventure.name=="wreck")
  elseif verifyFrame==576 then adventure.x,adventure.y=312,246
  elseif verifyFrame==585 then capture("mist")
  elseif verifyFrame==586 then
    action("brazier",1)
    assert(adventure.stage.braziers[1].activeFrame and adventure.stage.braziers[1].glow.opacity>0)
    assert(not adventure.stage.braziers[2].activeFrame and adventure.stage.braziers[2].glow.opacity==0)
    local b=assert(adventure.boss)
    b.x,b.y=240,178
    b:phaseTo("hidden")
    assert(b:attack("bow",b.x+100,b.y,adventure:bossEnv()) and b.phase=="exposed")
    b:phaseTo("hidden")
    b:update(.033,adventure:bossEnv())
    assert(b.phase=="exposed")
    finishBoss("bow")
    local rescuedArt=assert(adventure.pointArt[4])
    assert(not rescuedArt.visible,"Ahai sprite appeared before rescue")
    action("rescue")
    assert(rescuedArt.visible and not state.worldFlags.wreckFerryOpen)
    local footPosition=rescuedArt.position
    adventure:animateAhai(1)
    assert(adventure.ahai.frame==0)
    adventure:animateAhai(5.12)
    assert(adventure.ahai.frame==2 and rescuedArt.position.x==footPosition.x
      and rescuedArt.position.y==footPosition.y,"Ahai wave moved his footing")
    adventure:placePlayer()
    local px,py=G.project(adventure.x,adventure.y,adventure:playerHeight()+19)
    overworld:follow("wreck",px,py,0,viewport.zoom,viewport,0,0,true)
    adventure:update(.016,false)
    capture("ahai_rescued")
    depart("village")
    assert(state.worldFlags.wreckFerryOpen and not rescuedArt.visible)
    assert(adventure.pointArt[5].visible,"Ahai did not return to the village")
    action("ahai")
    assert(state.trueEndingFlags.compassReturned)
    depart("home"); enterHouse(-153,11); interact(); assert(state.night==3 and not state.inventory.bell and letter.pages)
    finishLetterPage()
    getUp(); reach("gate"); depart("cliff"); action("shrineCliff"); depart("temple")
  elseif verifyFrame==616 then adventure.x,adventure.y=365,241
  elseif verifyFrame==625 then capture("temple")
  elseif verifyFrame==627 then
    strikeCover(1); finishBoss("hammer")
    assert(state.defeated.boss_storm_bell)
    depart("cliff"); depart("gate"); depart("home"); reach("tower")
    action("towerWindow"); action("towerLamp")
    assert(state.worldFlags.lighthouseLit)
  elseif verifyFrame==730 then
    action("towerLamp"); assert(state.towerFlashes==1)
  elseif verifyFrame==765 then
    action("towerLamp"); assert(state.worldFlags.towerReplied)
    depart("home"); enterHouse(-153,11); interact(); assert(state.night==4 and letter.pages)
    finishLetterPage()
    getUp(); reach("gate"); depart("cliff"); depart("temple"); depart("seawall")
  elseif verifyFrame==793 then adventure.x,adventure.y=409,198
  elseif verifyFrame==805 then capture("seawall")
  elseif verifyFrame==808 then
    for i=1,3 do action("seawall",i) end
    assert(state.worldFlags.seawallSealed)
    depart("temple"); depart("cliff"); depart("gate"); depart("home")
    assert(State.trueEnding(state))
    state.trueEndingFlags.towerWindowFixed=false
    assert(not State.trueEnding(state))
    state.trueEndingFlags.towerWindowFixed=true
    x,y=table.unpack(homeDoor); interact(); assert(state.worldFlags.houseBellHung)
    assert(Checkpoint.write(state))
    local restored=assert(Checkpoint.read())
    assert(restored.night==4 and restored.rooms.seawall.used[3] and State.trueEnding(restored))
    state.worldFlags.houseBellHung=false; state.trueEndingFlags.towerWindowFixed=false
    interact(); assert(state.worldFlags.houseBellHung and not State.trueEnding(state))
    print("[CampaignQA] Four nights; three boss counters; progression both ending predicates and checkpoint reload passed")
  elseif verifyFrame==827 then
    assert(Terrain.shallow(require("atlas").village,260,150))
    assert(not Terrain.shallow(require("atlas").village,260,198))
    bowSetup(289,284)
  elseif verifyFrame==828 then
    local shot=assert(adventure.shot)
    local _,feet=G.project(adventure.x,adventure.y,Terrain.height(adventure.room,adventure.y))
    assert(shot.origin.x>adventure.x and shot.origin.y>feet+24 and shot.aim.x>.94)
    assert(adventure.actor.tool.scaleX<0)
    capture("bow_right")
  elseif verifyFrame==841 then
    assert(adventure.boss.hp<adventure.boss.r.hp and adventure.boss.phase=="exposed","aimed arrow opens the false lantern")
    bowSetup(478,284)
  elseif verifyFrame==842 then
    local shot=assert(adventure.shot)
    assert(shot.origin.x<adventure.x and shot.aim.x<-.94)
    capture("bow_left")
  elseif verifyFrame==855 then
    assert(adventure.boss.hp<adventure.boss.r.hp,"leftward arrow reached the target")
    print("[AttackQA] Both bow poses, chest-height release, arrow flight and false-lantern hit passed")
  elseif verifyFrame>=880 and verifyFrame<880+#gallery*26 then
    local tick=verifyFrame-880
    local slot=math.floor(tick/26)+1
    local key,night,px,py,name=table.unpack(gallery[slot])
    if tick%26==0 then
      adventure:leave()
      state=State.new()
      state.night=night
      reunionStarted,reunionDone=false,false
      tide,dawn,dawnTarget=0,0,false
      if name=="route_01_beacon" then
        tide=1
        state.defeated.boss_storm_bell=true
        state.worldFlags.gateOpened=true
      end
      if name=="ferry_02_wreck_braziers" or name=="ferry_04_chart" then
        state.defeated.boss_mist_lantern=true
      end
      if name=="ferry_04_chart" then
        state.worldFlags.wreckFerryOpen=true
        state.worldFlags.reedSignal=true
      end
      if name then
        state.worldFlags.noteRead=true
        state.inventory.bell=true
      end
      textTime=0
      if key=="interior" then
        setInside(true)
        indoorX,indoorY=0,-30
      elseif key=="home" then
        x,y=px,py
        setInside(false)
        placeHubPlayer()
        local u,v=G.project(x,y,19+homeHeight(x,y))
        overworld:follow("home",u,v,0,viewport.zoom,viewport,0,0,true)
      else
        inside=false
        world.visible,rain.visible,wash.visible,home.visible,homeBackdrop.visible=false,false,false,false,false
        adventure:enter(key)
        adventure.x,adventure.y=px,py
        if name=="ferry_02_wreck_braziers" then
          adventure.memory.fire[1],adventure.memory.fire[3]=true,true
          adventure:refreshArt()
        elseif name=="ferry_01_reed_mooring" then
          adventure.memory.fire[1]=true
          adventure:refreshArt()
        end
        textTime=0
      end
    elseif tick%26==24 then
      if name=="ferry_04_chart" then toggleMap() end
      capture(name or ("map_%02d_%s"):format(slot,key))
      if name=="ferry_04_chart" then toggleMap() end
      if slot==#gallery then print("[MapQA] 13 scenes, both terraces and nine route and prop previews captured") end
    end
  end
end

