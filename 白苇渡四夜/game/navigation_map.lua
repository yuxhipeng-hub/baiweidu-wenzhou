local Dora=require("Dora")
local G,S=require("geometry"),require("scenery")
local hub=require("room")
local Atlas=require("atlas")
local Network=require("land_network")
local Quest=require("main_quest")
local WorldMap=require("config.world_map")
local UI=require("pixel_ui")
local V=Dora.Vec2

local Map={}
Map.__index=Map
local width,height=table.unpack(WorldMap.size)

local function chartWorld(x,y,z)
  local u,v=G.project(x,y,z)
  return WorldMap.origin[1]-width/2+u*WorldMap.scale,
    height/2-WorldMap.origin[2]+v*WorldMap.scale
end

local function chartPoint(area,x,y,localHeight)
  local gx,gy=Network.global(area,x,y)
  local z=localHeight and Network.areas[area][3]+localHeight or Network.height(area,x,y)
  return chartWorld(gx,gy,z)
end

local function shortTitle(area)
  return area=="home" and "白苇渡" or Atlas[area].title:match(" · (.+)$")
end

local trail,boat,closed=0xdab37d,0x84ced3,0x758795

local function line(node,x0,y0,x1,y1,color,dashed)
  local distance=math.sqrt((x1-x0)^2+(y1-y0)^2)
  local count=dashed and math.max(1,math.ceil(distance/6)) or 1
  local fraction=dashed and .56 or 1
  for i=0,count-1 do
    local a,b=i/count,(i+fraction)/count
    local ax,ay=x0+(x1-x0)*a,y0+(y1-y0)*a
    local bx,by=x0+(x1-x0)*b,y0+(y1-y0)*b
    S.line(node,ax,ay,bx,by,1.35,0x152735,194)
    S.line(node,ax,ay,bx,by,.62,color,245)
  end
end

local function drawRoutes(node,state)
  for _,road in ipairs(Network.roads) do
    local open=Network.open(road,state)
    for _,segment in ipairs(road.segments) do
      local x,y=chartWorld(segment.a[1],segment.a[2],Network.elevation(road,segment.start))
      local u,v=chartWorld(segment.b[1],segment.b[2],Network.elevation(road,segment.start+segment.length))
      line(node,x,y,u,v,open and trail or closed,not open)
    end
  end
  for _,ferry in ipairs(Network.ferries) do
    local a,p,b,q=table.unpack(ferry)
    local ax,ay=chartPoint(a,p[1],p[2])
    local bx,by=chartPoint(b,q[1],q[2])
    local open=a=="home"
    for _,exit in ipairs(Atlas[a] and Atlas[a].exits or {}) do
      if exit.to==b then open=Quest.ferryOpen(a,exit,state); break end
    end
    line(node,ax,ay,bx,by,open and boat or closed,true)
    if a=="village" and b=="wreck" and not open then
      local distance=math.sqrt((bx-ax)^2+(by-ay)^2)
      local dx,dy=(ax-bx)/distance,(ay-by)/distance
      local x,y=(ax+bx)*.5,(ay+by)*.5
      S.line(node,x-dx*6-dy*3,y-dy*6+dx*3,x,y,1.1,boat)
      S.line(node,x-dx*6+dy*3,y-dy*6-dx*3,x,y,1.1,boat)
    end
  end
end

local function locationMark(parent)
  local pin=S.draw(parent,5)
  -- Pixel lantern brackets and a cropped portrait of our own player sprite.
  S.pixel(pin,-14,-9,28,23,0xffcf6c,75)
  S.pixel(pin,-10,-13,20,31,0xffcf6c,75)
  S.pixel(pin,-12,-8,24,17,0x10212b)
  S.pixel(pin,-9,-11,18,23,0x10212b)
  S.pixel(pin,-10,9,5,2,0xffdd92)
  S.pixel(pin,5,9,5,2,0xffdd92)
  S.pixel(pin,-11,3,2,7,0xffdd92)
  S.pixel(pin,9,3,2,7,0xffdd92)
  S.pixel(pin,-10,-8,6,2,0xffdd92)
  S.pixel(pin,4,-8,6,2,0xffdd92)
  S.pixel(pin,-11,-7,2,6,0xffdd92)
  S.pixel(pin,9,-7,2,6,0xffdd92)
  S.poly(pin,{{-4,-9},{4,-9},{0,-15}},0xffdd92)
  local portrait=assert(Dora.Sprite("assets/map_fisher.png"))
  portrait.position=V(0,1)
  portrait.order=1
  portrait.filter="Point"
  pin:addChild(portrait)
  return pin
end

local function hits(button,x,y,scale)
  local p=button.node.position
  return x>=p.x-button.width*scale and x<=p.x and y>=p.y-button.height*scale and y<=p.y
end

local function button(parent,label,w)
  local node=S.draw(parent,21)
  return {node=node,label=UI.text(node,label,15,-w/2,-16),width=w,height=32}
end

local function buttonStyle(button,hot,icon)
  local node,w,h=button.node,button.width,button.height
  node:clear()
  UI.plate(node,-w,-h,w,h,hot and "lantern" or "bronze")
  if icon=="map" then
    for i=0,2 do
      local x=-w+12+i*4
      S.pixel(node,x,-21+i%2*2,3,10,UI.gold)
    end
  elseif icon=="close" then
    for i=0,6 do
      S.pixel(node,-w+14+i,-20+i,2,2,UI.gold)
      S.pixel(node,-w+14+i,-14-i,2,2,UI.gold)
    end
  else
    S.pixel(node,-w+13,-20,10,8,UI.gold)
    S.pixel(node,-w+15,-18,6,4,0x283943)
  end
end

function Map.new(parent)
  local self=setmetatable({},Map)
  self.overlay=S.draw(parent,20)
  self.chart=Dora.Node()
  self.overlay:addChild(self.chart)
  local art=assert(Dora.Sprite("assets/world_atlas.png"))
  art.filter="Point"
  self.chart:addChild(art)
  self.paths=S.draw(self.chart,1)
  self.labels=Dora.Node()
  self.labels.order=2
  self.overlay:addChild(self.labels)
  self.tags={}
  for _,region in ipairs(WorldMap.regions) do
    local node=S.draw(self.labels,1)
    local name=shortTitle(region[1])
    self.tags[region[1]]={node=node,text=UI.text(node,name,14,0,0),width=utf8.len(name)*14+17}
  end
  self.player=locationMark(self.labels)
  self.playerTag=S.draw(self.labels,6)
  self.playerText=UI.text(self.playerTag,"",15,0,0,0xffe2a1)
  self.header=S.draw(self.overlay,9)
  UI.text(self.header,"白苇渡全图",24,0,-12,UI.pale,0)
  self.location=UI.text(self.header,"",14,0,-39,UI.gold,0)
  self.legend=S.draw(self.overlay,9)
  S.line(self.legend,2,28,15,28,1,trail)
  UI.text(self.legend,"陆路",12,21,28,UI.soft,0)
  for i=0,2 do S.pixel(self.legend,60+i*5,27,3,2,boat) end
  UI.text(self.legend,"水路",12,80,28,UI.soft,0)
  for i=0,2 do S.pixel(self.legend,118+i*5,27,3,2,closed) end
  UI.text(self.legend,"未通",12,139,28,UI.soft,0)
  UI.text(self.legend,"滚轮缩放  ·  拖动平移",13,1,7,UI.soft,0)
  self.compass=S.draw(self.overlay,9)
  S.poly(self.compass,{{-5,-4},{0,13},{0,-1}},UI.gold)
  S.poly(self.compass,{{0,-1},{0,13},{5,-4}},0x8f7154)
  UI.text(self.compass,"北",14,0,24,UI.pale)
  self.toggle=button(parent,"世界地图",134)
  self.toggle.label.position=V(-72,-16)
  UI.text(self.toggle.node,"M",13,-13,-16,UI.gold,1)
  self.reset=button(self.overlay,"全图",76)
  self.reset.label.position=V(-31,-16)
  self.input=Dora.Node()
  self.overlay:addChild(self.input)
  self.input:onTapFilter(function(touch)
    local p=touch.location
    if not self.open or not touch.first or (touch.fromMouse and touch.mouseButton~=1)
      or hits(self.toggle,p.x,p.y,self.ui) or hits(self.reset,p.x,p.y,self.ui) then
      touch.enabled=false
    end
  end)
  self.input:onTapMoved(function(touch)
    if not self.open then return end
    local delta=touch.delta
    self:pan(delta.x,delta.y)
  end)
  self:setOpen(false)
  return self
end

function Map:setOpen(value)
  self.open,self.overlay.visible=value,value
  self.toggle.label.text=value and "关闭地图" or "世界地图"
  buttonStyle(self.toggle,false,value and "close" or "map")
  buttonStyle(self.reset,false,"fit")
  self.hot=nil
  self.zoom,self.panX,self.panY=1,0,0
  if value then self:applyCamera() end
end

function Map:layout(w,h,scale)
  local margin=13*scale
  self.viewW,self.viewH,self.ui=w,h,scale
  self.input.size=Dora.Size(w,h)
  self.fit=math.min((w-18*scale)/width,(h-91*scale)/height)
  self.overlay:clear()
  S.pixel(self.overlay,-w/2,-h/2,w,h,0x101e30)
  self.header.position=V(-w/2+margin,h/2-margin)
  self.legend.position=V(-w/2+margin,-h/2+margin)
  self.toggle.node.position=V(w/2-margin,h/2-margin)
  self.reset.node.position=V(w/2-margin,-h/2+margin+32*scale)
  self.compass.position=V(w/2-margin-21*scale,h/2-margin-78*scale)
  for _,node in ipairs({self.header,self.legend,self.toggle.node,self.reset.node,self.compass,self.labels}) do
    node.scaleX,node.scaleY=scale,scale
  end
  if self.open then self:applyCamera() end
end

function Map:applyCamera()
  local scale=self.fit*self.zoom
  local limitX,limitY=width*(scale-self.fit)/2,height*(scale-self.fit)/2
  self.panX=math.max(-limitX,math.min(limitX,self.panX))
  self.panY=math.max(-limitY,math.min(limitY,self.panY))
  self.chart.scaleX,self.chart.scaleY=scale,scale
  self.chart.position=V(self.panX,self.panY)
  local function screen(x,y)
    return (x*scale+self.panX)/self.ui,(y*scale+self.panY)/self.ui
  end
  for _,region in ipairs(WorldMap.regions) do
    local x,y=chartPoint(region[1],region[2],region[3])
    local u,v=screen(x+region[4],y-region[5])
    local tag=self.tags[region[1]]
    tag.node.position=V(u,v)
    tag.node.visible=math.abs(u)<self.viewW/self.ui/2-32 and math.abs(v)<self.viewH/self.ui/2-36
  end
  local x,y=screen(self.playerX,self.playerY)
  local halfW,halfH=self.viewW/self.ui/2,self.viewH/self.ui/2
  local visible=math.abs(x)<halfW-14 and math.abs(y)<halfH-22
  self.player.visible,self.playerTag.visible=visible,visible
  self.player.position=V(x,y+14)
  local labelX=math.max(-halfW+self.tagWidth/2+12, math.min(halfW-self.tagWidth/2-12,x))
  local labelY=y+44
  if labelY>halfH-58 then labelY=y-22 end
  self.playerTag.position=V(labelX,labelY)
end

function Map:pan(x,y)
  self.panX,self.panY=self.panX+x,self.panY+y
  self:applyCamera()
end

function Map:pointer(x,y,clicked,wheel)
  local hot=hits(self.toggle,x,y,self.ui) and self.toggle
    or (self.open and hits(self.reset,x,y,self.ui) and self.reset) or nil
  if hot~=self.hot then
    buttonStyle(self.toggle,hot==self.toggle,self.open and "close" or "map")
    buttonStyle(self.reset,hot==self.reset,"fit")
    self.hot=hot
  end
  if clicked and hot==self.toggle then return true end
  if not self.open then return false end

  if clicked and hot==self.reset then
    self.zoom,self.panX,self.panY=1,0,0
    self:applyCamera()
  elseif wheel~=0 and not hot then
    local zoom=math.max(1,math.min(3,self.zoom*(wheel>0 and 1.19 or 1/1.19)))
    local ratio=zoom/self.zoom
    self.panX=x-(x-self.panX)*ratio
    self.panY=y-(y-self.panY)*ratio
    self.zoom=zoom
    self:applyCamera()
  end
  return false
end

function Map:locate(area,x,y,tide,state,localHeight)
  local current=area=="interior" and "安全屋 · 室内" or shortTitle(area)
  if area=="interior" then
    local door=hub.entrances[1]
    area,x,y="home",door.x,door.y
  end
  self.location.text="当前位置 · "..current
  self.playerX,self.playerY=chartPoint(area,x,y,localHeight)
  self.playerText.text="◆ 你在这里"
  self.tagWidth=99
  self.playerTag:clear()
  UI.plate(self.playerTag,-self.tagWidth/2,-12,self.tagWidth,24,"lantern")
  for id,tag in pairs(self.tags) do
    tag.node:clear()
    UI.plate(tag.node,-tag.width/2,-10,tag.width,20,id==area and "lantern" or "slate")
    tag.text.color3=S.ink(id==area and 0xffedb3 or UI.pale):toColor3()
  end
  self.paths:clear()
  drawRoutes(self.paths,state)
  local bridge=hub.bridge
  local span=(bridge.finish-bridge.start)/bridge.segments
  for i=1,bridge.segments do
    local bx=bridge.start+(i-1)*span
    local u,v=chartPoint("home",bx,bridge.y+bridge.width/2)
    local revealed=tide>=S.bridgeThreshold(i,bridge.segments)
    S.pixel(self.paths,u,v-3,span*WorldMap.scale-1,7,revealed and trail or 0x3d5966)
    S.pixel(self.paths,u,v+3,span*WorldMap.scale-1,1,revealed and 0xe4c995 or 0x67878b)
  end
end

return Map
