local Dora=require("Dora")
local G,S=require("geometry"),require("scenery")
local Home,Quarry=require("reference.home"),require("reference.quarry")
local Landings=require("reference.landings")
local Route=require("config.routes")
local V=Dora.Vec2
local R={}

-- Match the authored plates to the campaign's x, .81*y + z projection.
local scale=1.45
local sx,sy,sz=Home.scale*scale,Home.row*scale/.81,Home.level*scale
local placement={home={390,265,1},quarry={965,252,1.1}}
local authored={home=Home,quarry=Quarry}
local feet={{0,0},{-7,0},{7,0},{0,-7},{0,7}}
R.authored=authored

function R.xy(key,x,y)
  local p=placement[key]
  return p[1]+x*sx,p[2]+y*sy
end

local function coordinates(key,x,y)
  local p=placement[key]
  return (x-p[1])/sx,(y-p[2])/sy
end

function R.height(key,x,y)
  local u,v=coordinates(key,x,y)
  return (authored[key].heightAt(u,v)-placement[key][3])*sz
end

function R.ground(key,x,y)
  if authored[key].landAt(coordinates(key,x,y)) then return true end
  if key=="home" and G.inRect(Route.villageDeck,x,y) then return true end
  for _,landing in ipairs(Landings) do
    if landing.area==key and G.contains(landing.outline,x,y) then return true end
  end
  return false
end

function R.footprint(key,x,y)
  for _,p in ipairs(feet) do
    if not R.ground(key,x+p[1],y+p[2]) then return false end
  end
  return true
end

function R.walkable(key,x,y)
  local z=R.height(key,x,y)
  for _,p in ipairs(feet) do
    local px,py=x+p[1],y+p[2]
    local u,v=coordinates(key,px,py)
    if math.abs(R.height(key,px,py)-z)>9 then return false end
    if key=="home" then
      if not Home.solidFree(u,v) then return false end
    elseif Quarry.landAt(u,v) and not Quarry.walkable(u,v) then return false end
  end
  return true
end

function R.ring(key,flat)
  local result={}
  for i=1,#flat,2 do
    result[#result+1]={R.xy(key,flat[i],flat[i+1])}
  end
  return result
end

local function sprite(parent,name,x,y,order,factor,anchor)
  local node=assert(Dora.Sprite("assets/reference/"..name..".png"),name)
  node.position,node.order,node.anchor=V(x,y),order,anchor or V(.5,0)
  node.scaleX,node.scaleY,node.filter=scale*(factor or 1),scale*(factor or 1),"Point"
  parent:addChild(node)
  return node
end

local function plateOrigin(key)
  local x,y=R.xy(key,Home.centerX,Home.centerY)
  return G.project(x,y,-placement[key][3]*sz)
end

local function plate(parent,key,name,order)
  local x,y=plateOrigin(key)
  local left=key=="home" and -Home.width/2 or Quarry.artLeft
  return sprite(parent,name,x+left*scale,y-Home.height*.5*scale,order,1,V(0,0))
end

local function prop(parent,key,name,u,v,level,factor,anchor)
  local x,y=R.xy(key,u,v)
  local z=(level-placement[key][3])*sz
  local px,py=G.project(x,y,z)
  return sprite(parent,name,px,py,math.floor(-y),factor,anchor),x,y,z
end

local function landings(world,bank,key)
  for _,landing in ipairs(Landings) do
    if landing.area==key then
      for _,layer in ipairs({{bank,"bank",-1420},{world,"ground",-1400},
        {world,"trail",key=="home" and -1291 or -1330}}) do
        local node=assert(S.image(layer[1],"integrated/"..layer[2].."-"..landing.name,1160,0,0,0,layer[3]))
        node.anchor=V(0,0)
      end
      for _,p in ipairs(landing.decor or {}) do
        S.image(world,"reference/"..p[1],p[4],p[2],p[3],0)
      end
    end
  end
end

function R.buildHome(world,bank)
  landings(world,bank,"home")
  for i,name in ipairs({"home","north","beacon"}) do
    plate(name=="north" and world or bank,"home","cliff-"..name,-1312+i*3)
    plate(world,"home","ground-"..name,-1311+i*3)
  end
  for i,name in ipairs({"paths-bank","stairs","east-deck"}) do
    plate(world,"home",name,-1290+i)
  end
  local _,eastY=R.xy("home",0,-3.19)
  local _,fenceY=R.xy("home",0,-5.62)
  plate(world,"home","east-rail",math.floor(-eastY))
  plate(world,"home","fence",math.floor(-fenceY))
  local willow,tower
  for _,p in ipairs(Home.props) do
    local node,x,y,z=prop(world,"home",table.unpack(p))
    if p[1]=="willow" then willow=node end
    if p[1]=="tower" then tower=node.texture.height*scale end
    if p[1]=="house" or p[1]=="tower" then S.shadow(world,x,y,z,(p[1]=="house" and 93 or 39)*scale) end
  end
  local nodes={}
  for i,p in ipairs(Home.reeds) do
    local group=i%4==0 and "grass-" or "reeds-"
    local node=prop(world,"home",group.."2",p[1],p[2],p[3],.64+(i*11%7)*.077)
    if i%3==0 then node.scaleX=-node.scaleX end
    nodes[i]=node
  end
  return willow,tower,nodes
end

function R.tideBridge(world,span)
  local wet=plate(world,"home","stone-flooded",-1294)
  local dry={}
  for i=1,span.segments do
    dry[i]=plate(world,"home","stone-open-"..i,-1285)
  end
  return function(tide)
    wet.opacity=1-tide
    for i,node in ipairs(dry) do node.visible=tide>=S.bridgeThreshold(i,#dry) end
  end
end

function R.buildQuarryTerrain(world,bank)
  landings(world,bank,"quarry")
  plate(bank,"quarry","quarry-cliff-base",-1360)
  plate(world,"quarry","quarry-ground-base",-1340)
  plate(world,"quarry","quarry-cliff-shelf",-1339)
  plate(world,"quarry","quarry-ground-shelf",-1338)
  plate(world,"quarry","quarry-cliff-lookout",-1337)
  plate(world,"quarry","quarry-ground-lookout",-1336)
  plate(world,"quarry","quarry-road-bank",-1335)
  plate(world,"quarry","quarry-stairs",-1334)
  plate(world,"quarry","quarry-track",-1333)
end

function R.buildQuarryProps(world,scene)
  for _,p in ipairs(Quarry.props) do
    local name,u,v,level,factor,anchor,flag=table.unpack(p,1,7)
    if not flag then
      local node,x,y,z=prop(world,"quarry",name,u,v,level,factor,anchor and V(anchor,0))
      if name=="quarry-crane" then
        local hx,hz=x+46*scale,z+31*scale
        local px,py=G.project(hx,y,hz)
        scene.bucket={x=hx,y=y,z=hz,node=sprite(world,"quarry-bucket",px,py,node.order+1,1,V(.5,1))}
      elseif name=="quarry-forge" then
        scene.forge={G.project(x+15*scale,y,z+16*scale)}
      end
      if name=="quarry-mine" or name=="quarry-forge" or name=="quarry-pine" then
        S.shadow(world,x,y,z,(name=="quarry-pine" and 36 or 75)*scale)
      end
    end
  end
  scene.reeds={}
  for i,p in ipairs(Quarry.reeds) do
    local group=i%4==0 and "grass-" or "reeds-"
    local node,x,y=prop(world,"quarry",group.."2",p[1],p[2],p[3],.64+(i*11%7)*.077)
    if i%3==0 then node.scaleX=-node.scaleX end
    scene.reeds[i]={node,{x,y}}
  end
  for _,p in ipairs(Quarry.waterProps) do
    local node,x,y,z=prop(world,"quarry",p[1],p[2],p[3],.02,1,V(.5,.25))
    node.order=-1370
    scene.floaters[#scene.floaters+1]={node=node,x=x,y=y,z=z,lit=p[1]=="floating"}
  end
end

return R
