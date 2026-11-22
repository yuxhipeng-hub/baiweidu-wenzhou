-- Find a walkable approach when a shoreline, wall, or prop blocks a straight line.
local Path={}
local cell=12

local function within(x,y,target,reach)
  return (x-target[1])^2+(y-target[2])^2<=reach^2
end

local function clear(x,y,u,v,walk)
  local steps=math.max(1,math.ceil(math.sqrt((u-x)^2+(v-y)^2)/1.5))
  for i=1,steps do
    local t=i/steps
    if not walk(x+(u-x)*t,y+(v-y)*t) then return false end
  end
  return true
end

local directions={{1,0},{-1,0},{0,1},{0,-1},{1,1},{1,-1},{-1,1},{-1,-1}}

local function search(job,target,reach,walk)
  local queue,seen,x,y=job.queue,job.seen,job.x,job.y
  -- Spread searches around long shorelines over several frames.
  for _=1,32 do
    local point=queue[job.head]
    if not point then return nil,true end
    local a,b,parent=table.unpack(point)
    local u,v=x+a*cell,y+b*cell
    if within(u,v,target,reach) then
      local path={}
      while parent do
        path[#path+1]={u,v}
        a,b,parent=table.unpack(queue[parent])
        u,v=x+a*cell,y+b*cell
      end
      return path,true
    end
    for _,dir in ipairs(directions) do
      local nextA,nextB=a+dir[1],b+dir[2]
      local key=nextA..":"..nextB
      if not seen[key] then
        local nextX,nextY=x+nextA*cell,y+nextB*cell
        if clear(u,v,nextX,nextY,walk) then
          queue[#queue+1]={nextA,nextB,job.head}
          seen[key]=true
        elseif not walk(nextX,nextY) then
          seen[key]=true
        end
      end
    end
    job.head=job.head+1
  end
end

function Path.next(cache,x,y,target,reach,walk,now)
  if not target or within(x,y,target,reach) then
    cache.target,cache.job,cache.path=nil,nil,nil
    return nil
  end
  local dx,dy=target[1]-x,target[2]-y
  local fraction=1-(reach-2)/math.sqrt(dx*dx+dy*dy)
  if clear(x,y,x+dx*fraction,y+dy*fraction,walk) then return target,reach end
  local previous=cache.target
  if not previous or not within(previous[1],previous[2],target,cell) or cache.reach~=reach then
    cache.target,cache.reach=target,reach
    cache.job,cache.path,cache.refresh=nil,nil,now
  end
  local path=cache.path
  if path then
    -- Reuse the previous waypoint first. Search farther ahead when its approach changes.
    local index=cache.index
    local point=path[index]
    if index>1 and within(x,y,point,8) then index=index-1 end
    for i=index,#path do
      point=path[i]
      if not within(x,y,point,4) and clear(x,y,point[1],point[2],walk) then
        cache.index=i
        return point,4
      end
    end
    cache.path=nil
  end
  if not cache.job and now>=cache.refresh then
    cache.job={x=x,y=y,head=1,queue={{0,0}},seen={["0:0"]=true}}
  end
  if cache.job then
    local result,done=search(cache.job,cache.target,reach-2,walk)
    if done then
      cache.job,cache.refresh=nil,now+.4
      if result and #result>0 then cache.path,cache.index=result,1 end
    end
  end
end

return Path
