local G,S,T=require("geometry"),require("scenery"),require("terrain")
local data=require("config.landmarks")
local Reference=require("reference_map")
local Dora=require("Dora")
local V=Dora.Vec2
local L={}

local function beam(n,x,y,w,h,pale)
  S.pixel(n,x,y,w,h,0x342833)
  S.pixel(n,x+1,y+1,w-2,h-2,0x7b553f)
  S.pixel(n,x+1,y+h-2,w-2,1,pale or 0xb18257)
end

local function circle(n,x,y,wide,high,col,alpha)
  local pts={}
  for i=0,11 do
    local t=i*math.pi/6
    pts[#pts+1]={x+math.cos(t)*wide,y+math.sin(t)*high}
  end
  S.poly(n,pts,col,alpha)
end

local function slabs(n,x,y,w,rows)
  for row=0,rows-1 do
    local step=16
    for i=0,math.ceil(w/step)-1 do
      local left=i*step
      local width=math.min(step-1,w-left)
      local u,v=x+left,y+row*8
      local shade=({0x696375,0x76707e,0x605d6d,0x7a7076})[(i+row*3)%4+1]
      S.pixel(n,u,v,width,7,shade)
      S.pixel(n,u+1,v+6,width-2,1,0xa29697)
      if (i+row)%3==1 then S.pixel(n,u+3,v+2,4,1,0x494657) end
    end
  end
end

local function rack(n,w,herbs)
  beam(n,-w*.5,0,5,30)
  beam(n,w*.5-5,0,5,30)
  beam(n,-w*.5-1,25,w+2,4)
  for x=-w*.5+7,w*.5-4,8 do
    S.line(n,x,26,x,12,.55,0xad8766)
    if herbs then
      for i=0,3 do
        S.pixel(n,x-3+(i%2),11+i*2,3,3,i%2==0 and 0x8e9e6b or 0x596644)
      end
    else
      for y=7,22,5 do
        S.line(n,x-4,y,x+4,y-1,.48,0x94765e)
        S.line(n,x+4,y,x,y+3,.46,0x6f6259)
      end
    end
  end
end

local function lantern(parent,x,y,z,w)
  S.lantern(parent,{x,y,w},z)
  local n=S.image(parent,"light_pool",w*2.4,x,y,z+w-4,math.floor(-y)+3)
  n.anchor=V(.5,.5)
  n.opacity=.71
  return n
end

local draw={}
function draw.rail(n,w)
  for x=-w*.5,w*.5+1,18 do beam(n,x,0,4,18) end
  beam(n,-w*.5,7,w,4)
  beam(n,-w*.5,14,w,4)
end
function draw.wall(n,w)
  S.pixel(n,-w*.5-2,-3,w+4,28,0x292d39)
  slabs(n,-w*.5,0,w,3)
  S.pixel(n,-w*.5-2,23,w+4,4,0x837783)
  S.pixel(n,-w*.5,26,w,1,0xab9690)
end
function draw.net(n,w) rack(n,w,false) end
function draw.herbs(n,w) rack(n,w,true) end
function draw.salt(n,w)
  circle(n,0,1,w*.52,5,0x3b3e50,142)
  S.poly(n,{{-w*.5,2},{-w*.18,w*.48},{0,w*.59},{w*.19,w*.39},{w*.5,3},{w*.14,-1}},0xa6acb5)
  S.poly(n,{{-w*.42,2},{-w*.15,w*.47},{0,w*.59},{w*.05,w*.35},{-w*.10,1}},0xc7c8c2)
  for i=1,9 do S.pixel(n,-w*.4+(i*11)%math.floor(w*.8),2+(i*7)%6,2,1,0x71788a) end
end
function draw.pool(n,w)
  circle(n,0,0,w*.52,w*.15,0x383942,172)
  circle(n,0,1,w*.47,w*.12,0x40596a,180)
  S.pixel(n,-w*.17,3,w*.25,1,0x7b9397,126)
  S.pixel(n,w*.10,-2,w*.26,1,0x80a0a4,111)
end
function draw.rope(n,w)
  for i=0,12 do
    local a=i*math.pi/6
    local b=a+math.pi/6
    for row=0,2 do
      local r=w*.30+row*2
      S.line(n,r*math.cos(a),r*.36*math.sin(a),r*math.cos(b),r*.36*math.sin(b),.8,0xa7865f-i%2*0x1a1511)
    end
  end
end
function draw.cargo(n,w)
  beam(n,-w*.47,0,w*.52,w*.41)
  beam(n,w*.10,2,w*.40,w*.30)
  S.line(n,-w*.42,2,w*.02,w*.34,1,0xb57a55)
  S.pixel(n,w*.22,2,2,w*.30,0xd0a177)
end
function draw.pile(n,w)
  for i=1,4 do
    local x=(i*13)%w-w/2
    local y=(i*7)%8
    local h=6+(i*9)%11
    S.poly(n,{{x-9,y},{x-10,y+h*.46},{x-4,y+h},{x+5,y+h-2},{x+9,y+4},{x+6,y}},0x444451)
    S.poly(n,{{x-8,y+h*.48},{x-4,y+h-1},{x+5,y+h-3},{x+3,y+h*.43}},0x81808a)
  end
end
function draw.hoist(n,w)
  for _,x in ipairs({-w*.46,w*.40}) do
    beam(n,x,0,6,50)
    S.line(n,x+2,9,x+(x<0 and 13 or -12),26,2.3,0x9c704a)
  end
  beam(n,-w*.54,44,w*1.05,7)
  S.line(n,-3,46,0,10,1.25,0xbaa17a)
  circle(n,0,37,10,10,0x473638)
  circle(n,0,37,7,7,0xa27852)
  S.pixel(n,-14,4,26,8,0x686671)
end
function draw.cart(n,w)
  circle(n,-w*.28,6,7,7,0x302c37)
  circle(n,-w*.28,6,4,4,0x966846)
  beam(n,-w*.44,8,w*.70,9)
  S.line(n,-w*.16,11,w*.55,17,1.2,0xa7774e)
  draw.pile(n,w*.65)
end
function draw.chain(n,w)
  for i=0,10 do
    local x=-w*.5+i*w*.1
    local y=25-math.sin(i*math.pi/10)*22
    circle(n,x,y,4,3,0x41383a)
    S.pixel(n,x-1,y+1,3,1,0xa77959)
  end
end
function draw.raft(n,w)
  S.pixel(n,-w*.51,-8,w+2,30,0x31323c,200)
  for i=0,math.floor(w/6)-1 do
    local x=-w*.5+i*6
    beam(n,x,-5+(i%3),5,26)
  end
  beam(n,-w*.5,0,w,4)
  beam(n,-w*.5,14,w,3)
end
function draw.boat(n,w)
  S.poly(n,{{-w*.54,3},{-w*.38,13},{w*.31,14},{w*.55,5},{w*.42,-7},{-w*.32,-6}},0x332933)
  S.poly(n,{{-w*.48,4},{-w*.34,10},{w*.29,11},{w*.49,5},{w*.32,-3},{-w*.27,-3}},0x926348)
  S.pixel(n,-w*.33,2,w*.65,4,0x493238)
  for x=-w*.28,w*.28,12 do S.pixel(n,x,-2,4,13,0xa67852) end
  S.line(n,-w*.25,-9,w*.17,17,1,0xc39866)
end
function draw.buoy(n,w)
  circle(n,0,-1,w*.5,2,0x85aab3,112)
  S.pixel(n,-4,0,8,8,0x493338)
  S.pixel(n,-3,4,6,4,0xbd6c5c)
  S.pixel(n,-1,8,2,3,0xa28263)
end
function draw.flags(n,w)
  for _,x in ipairs({-w*.5,w*.48}) do beam(n,x,0,4,45) end
  for i=0,10 do
    local x=-w*.5+i*w*.1
    local y=42-math.sin(i*math.pi/10)*10
    if i>0 then
      local before=42-math.sin((i-1)*math.pi/10)*10
      S.line(n,x-w*.1,before,x,y,.7,0x9a795e)
      S.poly(n,{{x-6,y},{x,y},{x-1,y-8-i%3},{x-5,y-6}},i%3==1 and 0xaa7449 or 0x835050)
    end
  end
end
function draw.shrine(n,w)
  slabs(n,-w*.47,0,w*.94,1)
  beam(n,-w*.29,7,w*.58,w*.64)
  S.poly(n,{{-w*.50,w*.63},{-w*.36,w*.88},{w*.31,w*.88},{w*.49,w*.63}},0x3f3742)
  S.pixel(n,-w*.10,w*.38,w*.20,w*.19,0xdba363)
  S.pixelGlow(n,0,w*.45,8,0xe29855,32)
end
function draw.stilt(n,w)
  for _,x in ipairs({-w*.36,w*.35}) do beam(n,x,-13,5,24) end
  beam(n,-w*.48,5,w*.96,6)
end
function draw.yard(n,w)
  for _,x in ipairs({-w*.43,w*.37}) do beam(n,x,0,6,34) end
  S.poly(n,{{-w*.54,29},{-w*.35,50},{w*.24,51},{w*.54,28}},0x433742)
  for j=0,5 do
    local x=-w*.45+j*w*.17
    S.line(n,x,30,x+w*.06,43,.60,0x9d795e)
  end
  beam(n,-w*.46,7,w*.92,5)
  S.pixel(n,-w*.47,28,w*.94,3,0xaa7652)
end
function draw.window(n,w)
  beam(n,-w*.52,0,w*1.04,45)
  S.pixel(n,-w*.46,6,w*.92,33,0x374951)
  for i=0,4 do beam(n,-w*.47+i*w*.22,6,4,34) end
  beam(n,-w*.48,22,w*.94,4)
end

local art={house=true,cliff=true,wreck=true}
local spriteProps={
  stilt="stilt-house",boat="fishing-boat",net="dry-rack",herbs="dry-rack",
  salt="salt-bed",raft="reed-raft",wreck="wreck-hull",cliff="headland",shrine="coast-shrine",
  wall="sea-wall",cargo="crates",pile="rocks",yard="pavilion",
}
local quarryProps={hoist="quarry-crane",yard="quarry-forge",cart="quarry-cart",cargo="quarry-stock"}
local ornaments={
  quarry={{"headland",602,276,93},{"quarry-pine",555,398,77},{"quarry-stock",322,279,44}},
  village={{"dry-rack",419,332,35}},
  gate={{"coast-shrine",172,327,42},{"headland",605,435,111}},
  salt={{"salt-bed",384,161,72},{"salt-bed",545,212,65}},
  reeds={{"rocks",453,370,31}},
  wreck={{"headland",587,455,116}},
  granny={{"willow",463,348,90},{"coast-shrine",298,273,36}},
  cliff={{"quarry-pine",197,385,96},{"quarry-pine",596,372,75}},
  temple={{"coast-shrine",485,399,55},{"quarry-pine",635,430,82}},
  tower={{"sea-wall",211,358,70},{"post",461,356,20}},
  seawall={{"salt-bed",641,294,53}},
}
function L.blockers(room)
  return data[room.key].blockers or {}
end

function L.addBrazier(scene,parent,index,x,y,z)
  S.shadow(parent,x,y,z,33)
  S.image(parent,"integrated/brazier/body",38,x,y,z)
  local glow=assert(S.image(parent,"light_pool",91,x,y,z+10,-1005))
  glow.anchor=Dora.Vec2(.5,.34)
  glow.opacity=0
  local frames={}
  for frame=1,4 do
    local flame=assert(S.image(parent,"integrated/brazier/flame-"..frame,19,x,y,z+18,math.floor(-y)+1))
    flame.visible=false
    frames[frame]=flame
  end
  scene.braziers[index]={frames=frames,glow=glow}
end

function L.updateBraziers(scene,room,state,now)
  local memory=state.rooms[room.key]
  for index,art in pairs(scene.braziers) do
    local lit=memory and memory.fire[index]
    local nextFrame=lit and (math.floor(now*9+index*1.7)%4+1) or nil
    if nextFrame~=art.activeFrame then
      if art.activeFrame then art.frames[art.activeFrame].visible=false end
      if nextFrame then art.frames[nextFrame].visible=true end
      art.activeFrame=nextFrame
    end
    art.glow.opacity=lit and (.49+.1*math.sin(now*7+index)) or 0
  end
end

function L.build(parent,room)
  local scene={lights={},floaters={},braziers={},water=S.draw(parent,-1138),sparks=S.draw(parent,1400)}
  local lights=scene.lights
  if room.key=="quarry" then
    Reference.buildQuarryProps(parent,scene)
    for _,p in ipairs(Reference.authored.quarry.lanterns) do
      local x,y=Reference.xy("quarry",p[1],p[2])
      lights[#lights+1]=lantern(parent,x,y,Reference.height("quarry",x,y),24)
    end
    return scene
  end
  for _,prop in ipairs(data[room.key].props) do
    local kind,x,y,w=table.unpack(prop)
    local z=T.height(room,y)
    local sprite=(room.key=="quarry" and quarryProps[kind]) or spriteProps[kind]
    if room.key=="village" and kind=="house" then sprite="stilt-house" end
    if room.key=="village" and kind=="stilt" then sprite=nil end
    if room.key=="quarry" and kind=="cliff" and x==156 then sprite="quarry-mine" end
    if kind=="lantern" then
      lights[#lights+1]=lantern(parent,x,y,z,w)
    elseif sprite then
      local floating=kind=="boat" or kind=="raft"
      if floating then
        assert(T.openWater(room,x-w*.38,y) and T.openWater(room,x+w*.38,y)
          and T.openWater(room,x,y),room.key.." vessel anchor on ground")
        z=0
      end
      local node,h=assert(S.image(parent,"integrated/"..sprite,w,x,y,z))
      if sprite=="quarry-crane" then
        local hx=x+w*.39
        local hook=z+h*.50
        scene.bucket={x=hx,y=y,z=hook,node=assert(S.image(parent,"integrated/quarry-bucket",19,hx,y,hook,math.floor(-y)+1))}
        scene.bucket.node.anchor=Dora.Vec2(.5,1)
      elseif sprite=="quarry-forge" then
        local fx,fy=G.project(x+w*.13,y,z+h*.32)
        scene.forge={fx,fy}
      elseif floating then
        scene.floaters[#scene.floaters+1]={x=x,y=y,z=z,node=node,width=w,mooring=prop[5]}
      elseif kind=="wreck" then
        S.shadow(parent,x,y,z,w*.74)
      end
    elseif art[kind] then
      S.image(parent,kind,w,x,y,z)
    else
      local n=S.draw(parent,kind=="pool" and -1322 or math.floor(-y))
      S.at(n,x,y,z)
      draw[kind](n,w)
    end
  end
  for _,p in ipairs(ornaments[room.key] or {}) do
    S.image(parent,"integrated/"..p[1],p[4],p[2],p[3],T.height(room,p[3]))
  end
  local floor=T.footprint(room)
  for i,p in ipairs({{-11,121},{81,92},{302,57},{577,91},{755,154},{776,340},{641,451},{174,417}}) do
    local x,y=p[1],p[2]
    if room.key=="wreck" and i==3 then x,y=261,53 end
    if room.key=="reeds" and i==4 then x,y=689,104 end
    if not G.contains(floor,x,y) then
      local path=i%2==0 and "floating" or "lotus"
      local n=assert(S.image(parent,"integrated/"..path,path=="floating" and 14 or 24,x,y,0,-1170))
      n.anchor=Dora.Vec2(.5,.21)
      scene.floaters[#scene.floaters+1]={x=x,y=y,z=0,node=n,lit=path=="floating"}
    end
  end
  if room.key=="reeds" then
    for _,b in ipairs(room.obstacles) do
      for row=0,math.ceil(b[4]/16)-1 do
        for col=0,math.ceil(b[3]/16)-1 do
          local x,y=b[1]+7+col*15,b[2]+7+row*16
          S.image(parent,"reed",16+(row+col*2)%9,x,y,T.height(room,y))
        end
      end
    end
  end
  if room.key=="tower" then
    local n=S.draw(parent,-1321)
    local x,y=G.project(371,287,T.height(room,287))
    circle(n,x,y,117,67,0x454050)
    circle(n,x,y,110,60,0x967a6e)
    circle(n,x,y,105,56,0x646070)
    circle(n,x,y,56,30,0x77717b)
  end
  return scene
end

function L.update(scene,room,state,now)
  L.updateBraziers(scene,room,state,now)
  for i,light in ipairs(scene.lights) do light.opacity=.78+.14*math.sin(now*5+i*1.8) end
  local n=scene.water
  n:clear()
  local sparks=scene.sparks
  sparks:clear()
  if scene.bucket then
    local b=scene.bucket
    S.at(b.node,b.x+math.floor(math.sin(now*1.68)*2),b.y,b.z+math.floor(math.sin(now*.83)*3))
  end
  if scene.forge then
    local x,y=table.unpack(scene.forge)
    for i=1,8 do
      local p=(now*(.44+i*.063)+i*.37)%1
      S.pixel(sparks,x+math.sin(i+now)*p*10,y+p*(15+i),i%3==0 and 2 or 1,1,
        i%2==0 and 0xfdbb69 or 0xd97b4c,math.floor((1-p)*233))
    end
  end
  for i,p in ipairs(scene.floaters) do
    local bob=math.floor(math.sin(now*2.22+i)*2+.5)
    S.at(p.node,p.x,p.y,p.z+bob)
    if p.mooring then
      local x,y=G.project(p.mooring[1],p.mooring[2],3)
      local u,v=G.project(p.x+p.width*.23,p.y,p.z+bob+10)
      S.line(n,x,y,(x+u)*.5+3,(y+v)*.5-3,.58,0x9f7c55)
      S.line(n,(x+u)*.5+3,(y+v)*.5-3,u,v,.58,0x9f7c55)
    end
    if p.lit then
      local x,y=G.project(p.x,p.y)
      for row=1,6 do
        local f=.5+.5*math.sin(now*4+i+row*.8)
        S.pixel(n,x-4+math.sin(now+i)*2,y-row*3,2+math.floor(f*(8-row)),1,0xe49851,
          math.floor((125-row*13)*(.4+.6*f)))
      end
    end
  end
  if room.key=="gate" then
    local drained=state.worldFlags.gateOpened
    for i=1,26 do
      local x=377+(i*23)%116-58
      local y=350-(i*19+now*(drained and 19 or 53))%114
      local u,v=G.project(x,y,T.height(room,y))
      S.pixel(n,u,v,5+i%9,1,drained and 0x84a3a7 or 0x93bdc4,58+i%5*18)
    end
  elseif room.key=="seawall" and not state.worldFlags.seawallSealed then
    for i=1,24 do
      local x=140+(i*169)%510
      local y=313+(i*59+now*16)%54
      local u,v=G.project(x,y,T.height(room,y))
      S.pixel(n,u,v,6+i%8,1,0xa8cac8,54+i%5*16)
    end
  end
end

function L.home(parent)
  local stages={}
  for night=2,4 do
    local n=Dora.Node()
    parent:addChild(n)
    n.visible=false
    stages[night]=n
  end
  S.at(stages[2],324,239)
  draw.cargo(S.draw(stages[2],0),31)
  draw.herbs(S.draw(stages[2],1),26)
  S.at(stages[3],204,242)
  draw.rail(S.draw(stages[3],0),43)
  S.at(stages[4],264,264)
  draw.flags(S.draw(stages[4],0),144)
  for x=-74,98,43 do lantern(stages[4],x,-29,0,23) end
  return stages
end

return L
