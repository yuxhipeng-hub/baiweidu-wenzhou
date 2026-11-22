local Dora=require("Dora")
local G,S,T=require("geometry"),require("scenery"),require("terrain")
local N=require("land_network")
local V=Dora.Vec2
local W={}
W.__index=W

local function westBridgeRails(parent,road)
  local rails=S.draw(parent,-7)
  for _,seg in ipairs(road.segments) do
    for _,side in ipairs({-1,1}) do
      local offset=side*(road.width-2)
      local x,y=seg.a[1]-offset*seg.dy,seg.a[2]+offset*seg.dx
      local u,v=seg.b[1]-offset*seg.dy,seg.b[2]+offset*seg.dx
      local a,b=G.project(x,y,N.elevation(road,seg.start))
      local c,d=G.project(u,v,N.elevation(road,seg.start+seg.length))
      for _,height in ipairs({5,13}) do
        S.line(rails,a,b+height,c,d+height,1.9,0x513831)
        S.line(rails,a,b+height+1,c,d+height+1,.68,0xb1815e)
      end
      for s=math.ceil(seg.start/20)*20,seg.start+seg.length-.02,20 do
        local t=(s-seg.start)/seg.length
        local px,py=a+(c-a)*t,b+(d-b)*t
        S.pixel(rails,px-2,py-5,4,22,0x594036)
        S.pixel(rails,px-2,py+15,4,2,0xad7b57)
      end
    end
  end
end

local function drawRoad(parent,road)
  local art=road.art
  local deck=assert(S.image(parent,"integrated/"..art.file,art.width,0,0,0,-8))
  deck.anchor,deck.position=V(0,0),V(art.x,art.y)
  if road.a=="home" and road.b=="quarry" then westBridgeRails(parent,road) end
  local wood=road.kind=="boardwalk" or road.kind=="drawbridge"
  local marks=road.length<250 and {.42} or {.23,.57,.81}
  for i,mark in ipairs(marks) do
    local target=road.length*mark
    for _,seg in ipairs(road.segments) do
      if target<=seg.start+seg.length then
        local side=(i%2==0 and -1 or 1)*(road.width-3)
        local along=target-seg.start
        local x=seg.a[1]+along*seg.dx-side*seg.dy
        local y=seg.a[2]+along*seg.dy+side*seg.dx
        local z=N.elevation(road,target)
        S.lantern(parent,{x,y,wood and 20 or 18},z).order=-5
        local light=S.image(parent,"light_pool",43,x+6,y,z+10,-4)
        light.anchor=V(.5,.5)
        light.opacity=.57
        break
      end
    end
  end
end

function W.new(root)
  local canvas=Dora.Node()
  canvas.order=-2
  root:addChild(canvas)
  local self=setmetatable({canvas=canvas,zones={},banks={},bounds={-940,-590,3980,1900}},W)
  T.fullWater(canvas,-1550,-1050,6400,3900,-100)
  for _,road in ipairs(N.roads) do drawRoad(canvas,road) end
  self.walkers=Dora.Node()
  self.walkers.order=12
  canvas:addChild(self.walkers)
  return self
end

function W:mount(key)
  if self.zones[key] then return self.zones[key] end
  local node=Dora.Node()
  node.position=V(N.origin(key))
  self.canvas:addChild(node)
  self.zones[key]=node
  return node
end

function W:mountBank(key)
  if self.banks[key] then return self.banks[key] end
  local node=Dora.Node()
  node.position,node.order=V(N.origin(key)),-24
  self.canvas:addChild(node)
  self.banks[key]=node
  return node
end

function W:placeTraveler(node,key,x,y,height,crossing)
  local target=crossing and self.walkers or self:mount(key)
  if node.parent~=target then node:moveToParent(target) end
  if crossing then
    local gx,gy=N.global(key,x,y)
    node.position=V(G.project(gx,gy,height+N.areas[key][3]))
    node.order=math.floor(-gy)
  else
    S.at(node,x,y,height)
    node.order=math.floor(-y)
  end
end

function W:follow(key,x,y,dt,zoom,viewport,shakeX,shakeY,snap)
  local ox,oy=N.origin(key)
  local tx,ty=ox+x,oy+y
  if not self.x or snap then self.x,self.y=tx,ty end
  self.x,self.y=G.follow(self.x,self.y,tx,ty,snap and 1 or dt,zoom,self.bounds,viewport.width,viewport.height)
  self.canvas.scaleX,self.canvas.scaleY=zoom,zoom
  self.canvas.position=V(math.floor(-self.x*zoom+(shakeX or 0)+.5),math.floor(-self.y*zoom+(shakeY or 0)+.5))
  local hw,hh=viewport.width/(2*zoom)+42,viewport.height/(2*zoom)+52
  for area,node in pairs(self.zones) do
    local u,v=N.origin(area)
    local span=area=="home" and 1070 or 820
    node.visible=area==key or (self.x+hw>=u-50 and self.x-hw<=u+span
      and self.y+hh>=v+10 and self.y-hh<=v+590)
    if self.banks[area] then self.banks[area].visible=node.visible end
  end
  return self.x-ox,self.y-oy
end

function W:show(value)
  self.canvas.visible=value
end

return W
