local G,S=require("geometry"),require("scenery")
local Water={}
Water.__index=Water

function Water.new(parent,order,x0,y0,width,height,wetAt)
  local step=23
  local self=setmetatable({draw=S.draw(parent,order),x=x0,y=y0,
    w=math.floor(width/step)+1,h=math.floor(height/step)+1,step=step,
    cells={},v={},mask={},shoals={},acc=0,time=0,seed=47193,dropClock=0,fill=nil,wetAt=wetAt},Water)
  self:setTide(0)
  return self
end

function Water:index(i,j)
  if i<1 or i>self.w or j<1 or j>self.h then return nil end
  return (j-1)*self.w+i
end

function Water:setTide(progress)
  if self.fill and math.abs(progress-self.fill)<.04 then return end
  self.fill=progress
  self.shoals={}
  local edge=self.step*.58
  local offsets={{-edge,0},{edge,0},{0,-edge},{0,edge}}
  for j=1,self.h do
    for i=1,self.w do
      local k=self:index(i,j)
      local x,y=self.x+(i-1)*self.step,self.y+(j-1)*self.step
      local wet=self.wetAt(x,y,progress)
      if not wet or self.cells[k]==nil then
        self.cells[k],self.v[k]=0,0
      end
      self.mask[k]=wet
      if wet then
        for _,offset in ipairs(offsets) do
          if not self.wetAt(x+offset[1],y+offset[2],progress) then
            self.shoals[#self.shoals+1]={x,y,offset[1],offset[2]}
            break
          end
        end
      end
    end
  end
end

function Water:clear()
  for i=1,#self.cells do self.cells[i],self.v[i]=0,0 end
  self.dropClock,self.acc=0,0
  self.lastPaint=nil
  self.draw:clear()
end

function Water:impact(x,y,strength)
  local i=math.floor((x-self.x)/self.step+1.5)
  local j=math.floor((y-self.y)/self.step+1.5)
  for a=-1,1 do
    for b=-1,1 do
      local k=self:index(i+a,j+b)
      if k and self.mask[k] then self.v[k]=self.v[k]+strength/(1+3*(a*a+b*b)) end
    end
  end
end

local function read(self,i,j,edge)
  local k=self:index(i,j)
  return k and self.mask[k] and self.cells[k] or edge
end

function Water:sample(x,y)
  local u,v=(x-self.x)/self.step+1,(y-self.y)/self.step+1
  local i,j=math.floor(u),math.floor(v)
  local sx,sy=u-i,v-j
  return (read(self,i,j,0)*(1-sx)+read(self,i+1,j,0)*sx)*(1-sy)
    +(read(self,i,j+1,0)*(1-sx)+read(self,i+1,j+1,0)*sx)*sy
end

function Water:advance(dt,tide,rain,cx,cy)
  self.time=self.time+dt
  self:setTide(tide)
  self.dropClock=self.dropClock+dt*rain
  while self.dropClock>.075 do
    self.dropClock=self.dropClock-.075
    self.seed=(self.seed*16807)%2147483647
    local x=cx+((self.seed%700)-350)
    self.seed=(self.seed*16807)%2147483647
    local y=cy+((self.seed%422)-211)
    self:impact(x,y,5+rain*3)
  end
  self.acc=self.acc+math.min(dt,.05)
  local h,v=self.cells,self.v
  local step=1/30
  while self.acc>=step do
    self.acc=self.acc-step
    -- Update all velocities from one coherent height snapshot, then move the surface.
    for j=1,self.h do
      for i=1,self.w do
        local k=(j-1)*self.w+i
        if self.mask[k] then
          local center=h[k]
          local laplace=read(self,i-1,j,center)+read(self,i+1,j,center)
            +read(self,i,j-1,center)+read(self,i,j+1,center)-4*center
          v[k]=(v[k]+(laplace*41-center*1.5)*step)*.943
        end
      end
    end
    for k,value in ipairs(h) do
      h[k]=math.max(-5,math.min(5,value+v[k]*step))
    end
  end
end

function Water:paint(cx,cy)
  if self.lastPaint and self.time-self.lastPaint<1/30 then return end
  self.lastPaint=self.time
  self.draw:clear()
  local draw,clock=self.draw,self.time
  local step=self.step
  -- Moving two-tone crests stay on the water even across the retracting bridge.
  local firstX=math.max(1,math.floor((cx-430-self.x)/step)+1)
  local lastX=math.min(self.w,math.ceil((cx+430-self.x)/step)+1)
  local firstY=math.max(1,math.floor((cy-272-self.y)/step)+1)
  local lastY=math.min(self.h,math.ceil((cy+272-self.y)/step)+1)
  for j=firstY,lastY do
    for i=firstX,lastX do
      local k=(j-1)*self.w+i
      local motion=self.cells[k]
      if self.mask[k] and ((i*11+j*17)%7==0 or math.abs(motion)>.28) then
        local x=self.x+(i-1)*step+math.floor((clock*6+i*11+j*13)%14)-7
        local y=self.y+(j-1)*step+((i*7+j*3)%9)-4
        if self.wetAt(x+4,y,self.fill) then
          local sx,sy=G.project(x,y)
          local alpha=math.floor(35+22*math.sin(i*2.2+j*3.8+clock*1.7)+math.min(100,math.abs(motion)*43))
          local width=5+(k%7)
          S.pixel(draw,sx,sy,width,1,0x84bbcd,alpha)
          S.pixel(draw,sx+2,sy-1,width-3,1,0x276582,alpha)
        end
      end
    end
  end
  -- Broken foam follows the wet side of the real shore, including as the tide recedes.
  for i,s in ipairs(self.shoals) do
    local x,y,dx,dy=table.unpack(s)
    if math.abs(x-cx)<437 and math.abs(y-cy)<272 then
      local phase=.5+.5*math.sin(clock*2.7+x*.038+y*.017)
      for segment=0,2 do
        local along=(segment-1)*6
        local wx=x+dx*(.20+phase*.33)-dy*along/step
        local wy=y+dy*(.20+phase*.33)+dx*along/step
        if self.wetAt(wx,wy,self.fill) then
          local sx,sy=G.project(wx,wy)
          S.pixel(draw,sx-2,sy-2,7+(i+segment)%6,2,0x3b8c88,62)
          S.pixel(draw,sx,sy,3+(i+segment)%4,1,0xb0d6d2,math.floor(36+94*phase))
        end
      end
    end
  end
end

function Water:float(item,dt,level)
  local target=self:sample(item.x,item.y)+level
  item.vy=((item.vy or 0)+(target-(item.height or 0))*dt*23)*math.exp(-dt*2.5)
  item.height=(item.height or 0)+item.vy*dt
  local slope=self:sample(item.x+10,item.y)-self:sample(item.x-10,item.y)
  return item.height,math.deg(math.atan(slope/20))
end

return Water

