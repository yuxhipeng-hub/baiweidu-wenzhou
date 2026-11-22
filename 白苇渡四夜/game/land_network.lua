local G=require("geometry")
local Data=require("config.land_world")
local Atlas=require("atlas")
local Art=require("config.road_art")
local Reference=require("reference_map")
local N={areas=Data.areas, ferries=Data.ferries, roads={}}

function N.global(key,x,y)
  local a=Data.areas[key]
  return x+a[1],y+a[2]
end

function N.localXY(key,x,y)
  local a=Data.areas[key]
  return x-a[1],y-a[2]
end

function N.origin(key)
  return G.project(table.unpack(Data.areas[key],1,3))
end

function N.height(key,x,y)
  local localHeight=Reference.authored[key] and Reference.height(key,x,y)
    or (Atlas[key] and Atlas[key].rise*math.max(0,math.min(1,(y-218)/72)) or 0)
  return Data.areas[key][3]+localHeight
end

for _,r in ipairs(Data.roads) do
  r.art=assert(Art[r.a..":"..r.b])
  local path=r.art.path
  r.path,r.segments,r.length=path,{},0
  r.z0,r.z1=N.height(r.a,table.unpack(r.from)),N.height(r.b,table.unpack(r.to))
  for i=1,#path-1 do
    local a,b=path[i],path[i+1]
    local dx,dy=b[1]-a[1],b[2]-a[2]
    local length=math.sqrt(dx*dx+dy*dy)
    assert(length>0)
    r.segments[i]={a=a,b=b,dx=dx/length,dy=dy/length,start=r.length,length=length}
    r.length=r.length+length
  end
  local left,top,right,bottom=path[1][1],path[1][2],path[1][1],path[1][2]
  for _,p in ipairs(path) do
    left,top=math.min(left,p[1]),math.min(top,p[2])
    right,bottom=math.max(right,p[1]),math.max(bottom,p[2])
  end
  r.bounds={left,top,right,bottom}
  N.roads[#N.roads+1]=r
end

function N.towerOpen(state)
  return state.night>=4 or (state.night==3 and state.defeated.boss_storm_bell)
end

function N.open(road,state)
  if road.night and state.night<road.night then return false end
  if road.flag and not state.worldFlags[road.flag] then return false end
  if road.gate=="tower" then return N.towerOpen(state) end
  return true
end

function N.elevation(road,s)
  local t=s/road.length
  if road.levelEnds then
    local start,finish=table.unpack(road.levelEnds)
    t=math.max(0,math.min(1,(s-start)/(road.length-start-finish)))
    t=t*t*(3-2*t)
  end
  return road.z0+(road.z1-road.z0)*t
end

local function nearest(road,x,y)
  local best,along
  for _,s in ipairs(road.segments) do
    local dx,dy=x-s.a[1],y-s.a[2]
    local d=math.max(0,math.min(s.length,dx*s.dx+dy*s.dy))
    local dist=(dx-d*s.dx)^2+(dy-d*s.dy)^2
    if not best or dist<best then best,along=dist,s.start+d end
  end
  return best,along
end

function N.match(key,x,y,pad)
  local best,found,along
  for _,r in ipairs(N.roads) do
    local width=r.width+(pad or (r.levelEnds and -3 or -7))
    local left,top,right,bottom=table.unpack(r.bounds)
    if (r.a==key or r.b==key) and x>=left-width and x<=right+width
        and y>=top-width and y<=bottom+width then
      local d,s=nearest(r,x,y)
      if d<=width^2 and (not best or d<best) then
        best,found,along=d,r,s
      end
    end
  end
  return found,along
end

function N.distanceFrom(road,key,s)
  return road.a==key and s or road.length-s
end

function N.lockDistance(road)
  return math.min(95,road.length*.32)
end

function N.trace(key,x,y,state)
  local gx,gy=N.global(key,x,y)
  local r,s=N.match(key,gx,gy)
  if not r then return false end
  if not N.open(r,state) and N.distanceFrom(r,key,s)>N.lockDistance(r) then return false,r.hint end
  return true,nil,N.elevation(r,s)-N.areas[key][3]
end

function N.destination(key,x,y,state,walkable)
  local gx,gy=N.global(key,x,y)
  local r,s=N.match(key,gx,gy)
  if not r or not N.open(r,state) then return end
  local towardB=r.a==key
  local arrivalReach=towardB and r.arrivalReach or 72
  if r.length-N.distanceFrom(r,key,s)>arrivalReach then return end
  local nextKey=towardB and r.b or r.a
  local nx,ny=N.localXY(nextKey,gx,gy)
  if walkable(nextKey,nx,ny) then return nextKey,nx,ny end

end

function N.nextPoint(key,x,y,target,state)
  for _,road in ipairs(N.roads) do
    local source=road.a==key and road.b==target
    local destination=road.b==key and road.a==target
    if (source or destination) and N.open(road,state) then
      local gx,gy=N.global(key,x,y)
      local d,along=nearest(road,gx,gy)
      if d>road.width^2 then return source and road.from or road.to end
      local nextS=math.max(0,math.min(road.length,along+(source and 112 or -112)))
      for _,segment in ipairs(road.segments) do
        if nextS<=segment.start+segment.length then
          local step=nextS-segment.start
          return {N.localXY(key,segment.a[1]+segment.dx*step,segment.a[2]+segment.dy*step)}
        end
      end
    end
  end
end

function N.guide(key,x,y,state)
  local gx,gy=N.global(key,x,y)
  local r,s=N.match(key,gx,gy,14)
  if not r then return end
  if not N.open(r,state) then return r.hint,true end
  local target=r.a==key and r.b or r.a
  return "沿路步行 · "..N.areas[target][4]
end

return N
