local B={}
B.__index=B

local rules={
 boss_tide_sha={hp=150,windup=.90,charge=340,damage=22,open=4,sweepRange=88,sweepDamage=18,label="用石敢当挡住黑潮冲锋"},
 boss_mist_lantern={hp=145,windup=.62,charge=311,damage=17,open=4,label="点燃火盆或用猎弓射破假红灯"},
 boss_storm_bell={hp=185,windup=.92,charge=355,damage=25,open=4.5,label="引古钟撞石柱，听到共鸣后追击"},
}

local function distance(ax,ay,bx,by)
  return math.sqrt((ax-bx)^2+(ay-by)^2)
end

function B.new(id,x,y)
  local r=assert(rules[id],id)
  return setmetatable({
    id=id,r=r,x=x,y=y,hp=r.hp,displayHp=r.hp,
    phase="idle",age=0,pattern=0,hit=false,
    enraged=false,locked=false,dirX=0,dirY=-1,
  },B)
end

function B:phaseTo(nextPhase)
  self.phase,self.age,self.hit,self.locked=nextPhase,0,false,false
end

function B:windupTime()
  if self.enraged then return self.r.windup*.80 end
  return self.r.windup
end

function B:chargeSpeed()
  if self.enraged then return self.r.charge*1.14 end
  return self.r.charge
end

function B:expose(env,cover)
  self:phaseTo("exposed")
  if env.onBossStun then env.onBossStun(self,cover) end
  env.say(self.id=="boss_tide_sha" and "铁链落地！打浅青色水核。"
    or (self.id=="boss_mist_lantern" and "雾散了！打露出的破红灯。" or "石柱共鸣！趁古钟落地出手。"))
end

function B:attack(tool,px,py,env)
  if self.phase=="dead" then return false end
  local range=tool=="bow" and 205 or (tool=="hammer" and 66 or 54)
  if distance(self.x,self.y,px,py)>range then return false end
  if self.id=="boss_mist_lantern" and self.phase=="hidden" and tool=="bow" then
    self:expose(env)
  elseif self.id=="boss_storm_bell" and self.phase=="recover" and tool=="hammer" then
    self:expose(env)
  end
  local open=self.phase=="exposed"
  local damage=tool=="hammer" and 31 or (tool=="bow" and 21 or 16)
  damage=math.max(1,math.floor(damage*(open and 2 or .34)))
  self.hp=math.max(0,self.hp-damage)
  self.pop=.14
  if env.onBossHit then env.onBossHit(self,damage,open,tool) end
  if not self.enraged and self.hp>0 and self.hp<=self.r.hp*.5 then
    self.enraged=true
    if env.onBossEnrage then env.onBossEnrage(self) end
    env.say(self.id=="boss_tide_sha" and "黑潮翻涌！锁潮煞的冲锋更快了！"
      or (self.id=="boss_mist_lantern" and "浓雾更沉了！迷灯雾魅在加速游走！" or "雷声大作！惊雷古钟灵的撞击更猛烈了！"))
  end
  if self.hp==0 then self:phaseTo("dead"); env.defeat(self.id) end
  return true
end

function B:update(dt,env)
  if self.phase=="dead" then return end
  self.age=self.age+dt
  self.pop=math.max(0,(self.pop or 0)-dt)
  self.displayHp=self.displayHp+(self.hp-self.displayHp)*math.min(1,dt*7)
  local d=distance(self.x,self.y,env.x,env.y)
  if self.phase=="idle" then
    if d<235 then
      self:phaseTo("chase")
      env.say(self.r.label)
    end
  elseif self.phase=="chase" then
    if d>97 and d>.1 then
      local stride=dt*(self.enraged and 78 or 65)
      self.x,self.y=env.bossMove(self.x,self.y,(env.x-self.x)/d*stride,(env.y-self.y)/d*stride)
    end
    local wait=self.enraged and 1.0 or 1.25
    if self.age>wait then
      self.pattern=self.pattern+1
      self.tx,self.ty=env.x,env.y
      local len=math.max(1,distance(self.x,self.y,self.tx,self.ty))
      self.dirX,self.dirY=(self.tx-self.x)/len,(self.ty-self.y)/len
      if self.id=="boss_mist_lantern" and self.pattern%2==1 then self:phaseTo("hidden")
      elseif self.id=="boss_tide_sha" and d<86 and self.pattern%2==1 then self:phaseTo("sweepPrep")
      elseif self.pattern%3==0 then self:phaseTo("pulsePrep")
      else self:phaseTo("windup") end
    end
  elseif self.phase=="sweepPrep" then
    if self.age>=.58 then
      self:phaseTo("sweep")
      if env.onBossSweep then env.onBossSweep(self) end
    end
  elseif self.phase=="sweep" then
    if not self.hit and d<=(self.r.sweepRange or 88) then
      local len=math.max(1,d)
      local dot=((env.x-self.x)/len)*self.dirX+((env.y-self.y)/len)*self.dirY
      if dot>=.35 then
        self.hit=true
        env.damage(self.r.sweepDamage or 18)
      end
    end
    if self.age>=.26 then self:phaseTo("recover") end
  elseif self.phase=="hidden" then
    if env.inFire(self.x,self.y,66) then self:expose(env); return end
    if d>25 then
      local spd=self.enraged and 112 or 92
      local ux,uy=(env.x-self.x)/d,(env.y-self.y)/d
      local sway=math.sin(self.age*3.2)*.48
      local vx,vy=ux-uy*sway,uy+ux*sway
      local vl=math.max(1,math.sqrt(vx*vx+vy*vy))
      self.dirX,self.dirY=vx/vl,vy/vl
      self.x,self.y=env.bossMove(self.x,self.y,self.dirX*dt*spd,self.dirY*dt*spd)
    end
    if self.age>(self.enraged and 2.5 or 3.1) then
      local len=math.max(1,distance(self.x,self.y,env.x,env.y))
      self.dirX,self.dirY=(env.x-self.x)/len,(env.y-self.y)/len
      self:phaseTo("windup")
    end
  elseif self.phase=="windup" then
    local wt=self:windupTime()
    if self.age<wt*.55 and d>1 then
      local tx,ty=(env.x-self.x)/d,(env.y-self.y)/d
      local blend=math.min(1,dt*4.5)
      local nx,ny=self.dirX+(tx-self.dirX)*blend,self.dirY+(ty-self.dirY)*blend
      local nl=math.max(1,math.sqrt(nx*nx+ny*ny))
      self.dirX,self.dirY=nx/nl,ny/nl
    elseif self.age>=wt*.55 then
      self.locked=true
    end
    if self.age>=wt then self:phaseTo("charge") end
  elseif self.phase=="charge" then
    local spd=self:chargeSpeed()
    local nx,ny=self.x+self.dirX*spd*dt,self.y+self.dirY*spd*dt
    local cover=env.hitCover(nx,ny)
    if cover then
      if self.id=="boss_mist_lantern" then self:phaseTo("recover")
      else
        env.strikeCover(cover)
        self:expose(env,cover)
      end
      return
    end
    local mx,my=env.bossMove(self.x,self.y,nx-self.x,ny-self.y)
    if mx==self.x and my==self.y then self:phaseTo("recover"); return end
    self.x,self.y=mx,my
    if not self.hit and distance(self.x,self.y,env.x,env.y)<30 then
      self.hit=true
      env.damage(self.r.damage)
    end
    if self.age>.88 then self:phaseTo("recover") end
  elseif self.phase=="pulsePrep" then
    if self.age>1.0 then
      self:phaseTo("pulse")
      if d<111 and not env.coverBetween(self.x,self.y,env.x,env.y) then env.damage(self.r.damage-5,self.id=="boss_storm_bell") end
    end
  elseif self.phase=="pulse" then
    if self.age>.36 then self:phaseTo("recover") end
  elseif self.phase=="exposed" then
    if self.age>=self.r.open then self:phaseTo("recover") end
  elseif self.phase=="recover" then
    if self.age>(self.enraged and .78 or .98) then self:phaseTo("chase") end
  end
end

return B

