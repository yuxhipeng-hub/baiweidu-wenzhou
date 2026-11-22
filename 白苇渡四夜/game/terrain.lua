local Dora=require("Dora")
local G=require("geometry")
local S=require("scenery")
local Coasts=require("config.coasts")
local Reference=require("reference_map")
local T={}
local V=Dora.Vec2

T.bounds={0,0,760,510}
T.cameraBounds={-203,-195,963,715}
function T.footprint(room)
  if room.key=="quarry" then return Reference.ring("quarry",Reference.authored.quarry.floor) end
  return assert(Coasts[room.key],room.key)
end

function T.openWater(room,x,y)
  return not G.contains(T.footprint(room),x,y)
end

function T.shallow(room,x,y)
  local key=room.key
  return (key=="village" and y<238 and not G.contains(Coasts.villageDeck,x,y))
    or (key=="reeds" and y<197) or (key=="wreck" and y<215)
end

local flat=function() return 0 end

function T.height(room,y,x)
  if room.key=="quarry" then return Reference.height("quarry",x,y) end
  return room.rise*math.max(0,math.min(1,(y-218)/72))
end

function T.visibleFile(name)
  return Dora.Content:exist("assets/"..name..".png")
end

-- Stamp material sprites inside a footprint. Animation and collisions remain independent.
function T.patch(parent, material, x,y,w,h,order,inside,z,opacity,step)
  if not T.visibleFile(material) then return end
  inside=inside or function()return true end
  z=z or flat
  step=step or 62
  local across,down=math.ceil(w/step),math.ceil(h/step)
  local ux,uy=w/across,h/down
  for i=0,across-1 do
    for j=0,down-1 do
      local px,py=x+ux*(i+.5),y+uy*(j+.5)
      if inside(px,py,ux*.53,uy*.52) then
        local ax,ay=G.project(px,py,z(py))
        local n=assert(Dora.Sprite("assets/"..material..".png"))
        n.position=V(ax,ay)
        n.scaleX=ux/n.texture.width*((i+j)%2==0 and 1 or -1)
        n.scaleY=(uy*.81+z(py+uy*.5)-z(py-uy*.5))/n.texture.height
        n.opacity=opacity or 1
        n.order=order
        n.filter="Point"
        parent:addChild(n)
      end
    end
  end
end

function T.fullWater(parent,x,y,w,h,order)
  local strideX,strideY=760,520
  for row=0,math.ceil(h/strideY)-1 do
    for col=0,math.ceil(w/strideX)-1 do
      local n=assert(Dora.Sprite("assets/integrated/sea-wide.png"))
      n.scaleX=2*(col%2==0 and 1 or -1)
      n.scaleY=2*(row%2==0 and 1 or -1)
      n.position=V(x+(col+.5)*strideX,y+(row+.5)*strideY)
      n.opacity=1
      n.order=order
      n.filter="Point"
      parent:addChild(n)
    end
  end
end

function T.groundArt(parent,name,order)
  local n=assert(S.image(parent,"integrated/ground-"..name,1160,0,0,0,order))
  n.anchor=V(0,0)
  return n
end

function T.shoreArt(parent,name,order)
  local n=assert(S.image(parent,"integrated/bank-"..name,1160,0,0,0,order))
  n.anchor=V(0,0)
end

function T.build(parent,room,bankLayer)
  if room.key=="quarry" then
    Reference.buildQuarryTerrain(parent,bankLayer or parent)
    return
  end
  if not bankLayer then T.fullWater(parent,-400,-360,1600,1350,-1510) end
  local z=function(y) return T.height(room,y) end
  T.shoreArt(bankLayer or parent,room.key,-1360)
  T.groundArt(parent,room.key,-1340)
  local detail=S.draw(parent,-1330)
  local stairs=Coasts.stairs[room.key]
  if stairs then
    local x,width,start,finish=table.unpack(stairs)
    for y=start,finish,9 do
      local _,bottom=G.project(x,y,z(y))
      local _,top=G.project(x,y+9,z(y+9))
      local tread=math.max(4,top-bottom-2)
      S.pixel(detail,x-2,bottom-2,width+4,tread+3,0x393343)
      S.pixel(detail,x,bottom,width,tread,0x756b7b)
      S.pixel(detail,x+1,bottom+tread-1,width-2,1,0xb29a96)
      for cut=x+9+(math.floor(y/9)%2)*9,x+width-2,18 do
        S.pixel(detail,cut,bottom+1,1,tread-2,0x51485d)
        S.pixel(detail,cut+1,bottom+2,1,tread-3,0x8d7a88)
      end
    end
  end
end

return T

