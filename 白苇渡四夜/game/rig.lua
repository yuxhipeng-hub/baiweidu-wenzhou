local Dora=require("Dora")
local S=require("scenery")
local Equipment=require("equipment")
local V,C=Dora.Vec2,Dora.Color
local cycle=2*math.pi
local Rig={}
Rig.__index=Rig

local function joint(parent,x,y,order)
  local node=Dora.Node()
  node.position=V(x,y)
  node.order=order or 0
  parent:addChild(node)
  return node
end

local function sprite(parent,path,scale,vertical,order)
  local n=assert(Dora.Sprite("assets/"..path..".png"),path)
  n.anchor=V(.5,vertical)
  n.scaleX,n.scaleY,n.order=scale,scale,order or 0
  n.filter="Point"
  parent:addChild(n)
  return n
end

function Rig.new(parent,kind,withLamp)
  local self=setmetatable({root=joint(parent,0,0),phase=0,energy=0,clock=0,
    facing="front",sideSign=1,state="idle",lanternAngle=0,lanternSpeed=0,
    pulse=0,step=0,particles={}},Rig)
  local shadow=Dora.DrawNode()
  local ellipse={}
  for i=0,15 do
    local a=i*math.pi/8
    ellipse[#ellipse+1]=V(math.cos(a)*9,math.sin(a)*3)
  end
  shadow:drawPolygon(ellipse,C(0x63201d2a))
  shadow.order=-15
  self.root:addChild(shadow)
  self.stepArt=S.draw(self.root,-18)
  self.pivot=joint(self.root,0,0)
  self.bowSocket=joint(self.root,0,0,8)
  self.reactionArt=S.draw(self.root,10)
  for i=0,2 do
    S.pixel(self.reactionArt,-2-i,54+i,5+i*2,1,0xffd996)
  end
  S.pixel(self.reactionArt,-7,59,3,2,0xffd996)
  S.pixel(self.reactionArt,5,60,3,2,0xffd996)
  self.reactionArt.visible=false
  self.hip=joint(self.pivot,0,17)
  self.chest=joint(self.hip,0,5,1)
  self.head=joint(self.chest,0,8.4,5)
  local base="rig/"..kind.."/"
  self.tops={}
  local hasSheet=Dora.Content:exist("assets/sprites/"..kind.."_front.png")
  if hasSheet then
    self.sheetSprites={}
    self.walkSheets={}
    local targetH=kind=="alan" and 44 or 46
    for _,view in ipairs({"front","back","side"}) do
      local stem="assets/sprites/"..kind.."_"..view
      local hasWalk=Dora.Content:exist(stem.."_walk.png")
      local n=assert(Dora.Sprite(stem..(hasWalk and "_walk.png" or ".png")),stem)
      n.anchor=V(.5,0)
      local sc=targetH/(hasWalk and 64 or n.texture.height)
      n.scaleX,n.scaleY=sc,sc
      n.filter="Point"
      n.order=2
      self.pivot:addChild(n)
      self.sheetSprites[view]=n
      if hasWalk then
        local width,height=n.texture.width/9,n.texture.height
        n.textureRect=Dora.Rect(0,0,width,height)
        n.size=Dora.Size(width,height)
        self.walkSheets[view]={w=width,h=height,frame=0}
      end
    end
  else
    for _,view in ipairs({"front","back","side"}) do
      local torso=sprite(self.chest,base.."torso_"..view,.84,.38,2)
      local face=sprite(self.head,base.."head_"..view,.83,.15)
      self.tops[view]={torso,face}
    end
  end
  self.limbs={}
  for i,side in ipairs({-1,1}) do
    local thigh=joint(self.hip,side*4.3,-.1,0)
    if not hasSheet then sprite(thigh,base.."thigh",.90,.91) end
    local shin=joint(thigh,0,-7.2,1)
    if not hasSheet then sprite(shin,base.."shin",.86,.92) end
    local shoulder=joint(self.chest,side*8,5.3,3-i*2)
    if not hasSheet then sprite(shoulder,base.."upper",.81,.90) end
    local elbow=joint(shoulder,0,-7,2)
    if not hasSheet then sprite(elbow,base.."fore",.82,.90) end
    self.limbs[i]={thigh=thigh,shin=shin,shoulder=shoulder,elbow=elbow}
  end
  if withLamp then
    local limb=self.limbs[2]
    self.handle=joint(limb.elbow,.8,-7.7,8)
    local lamp=sprite(self.handle,"carried_lamp",.052,.96)
    local scale=8/lamp.texture.width
    lamp.scaleX,lamp.scaleY=scale,scale
    lamp.visible=false
    self.lamp=lamp
  end
  self:update(0,0,0,false)
  return self
end

function Rig:setLantern(visible)
  if self.lamp then self.lanternWanted=visible; self.lamp.visible=visible end
end

function Rig:setTool(key)
  if self.toolKey==key then return end
  if self.tool then self.tool:removeFromParent() end
  if self.hookGripArt then
    self.hookGripArt:removeFromParent()
    self.hookGripArt,self.hookGripFrame=nil,nil
  end
  local hand=key=="bow" and self.bowSocket or self.limbs[2].elbow
  if key=="old" then hand=self.pivot end
  self.tool=Equipment.sprite(hand,key,key=="hammer" and 35 or 32)
  self.tool.position=key=="bow" and V(0,0) or V(4,-9)
  self.tool.order=7
  self.toolKey=key
  if key=="old" then Equipment.poseHook(self) end
end

function Rig:arrowOrigin(parent,aim)
  return parent:convertToNodeSpace(self.bowSocket:convertToWorldSpace(V(aim.x*8,aim.y*8)))
end

function Rig:lampPoint(parent,zOffset)
  if not self.handle or not self.lamp.visible then return end
  return parent:convertToNodeSpace(self.handle:convertToWorldSpace(V(0,zOffset or -6)))
end

function Rig:react()
  self.pulse=.33
end

function Rig:steps(dt,speed,wet,vx,vy)
  local art=self.stepArt
  local position=self.root.position
  if speed>4 then
    self.step=self.step+speed*dt
    if self.step>=36 then
      self.step=self.step%36
      for i=1,3 do
        self.particles[#self.particles+1]={
          x=position.x+(i-2)*3-vx/speed*5, y=position.y-vy/speed*3,
          vx=(i-2)*17-vx/speed*17, vy=8+i*12, age=.25, wet=wet
        }
      end
    end
  else
    self.step=0
  end
  if #self.particles==0 and not art.visible then return end
  art:clear()
  art.visible=#self.particles>0
  for i=#self.particles,1,-1 do
    local p=self.particles[i]
    p.age=p.age-dt
    if p.age<=0 then
      table.remove(self.particles,i)
    else
      p.x,p.y=p.x+p.vx*dt,p.y+p.vy*dt
      p.vy=p.vy-(p.wet and 138 or 83)*dt
      local alpha=math.floor(159*p.age/.25)
      S.pixel(art,p.x-position.x,p.y-position.y,p.wet and 2 or 3,2,
        p.wet and 0x9ccbd1 or 0xb7a079,alpha)
    end
  end
end

-- vx/vy use the actual displacement after collision, so feet stop against walls.
function Rig:update(dt,vx,vy,wet,bellTime,swing,aim)
  self.clock=self.clock+dt
  local speed=math.sqrt(vx*vx+vy*vy)
  local moving=speed>4
  local attacking=swing and swing>0
  if moving or attacking and aim then
    local dx,dy=vx,vy
    if attacking and aim then dx,dy=aim.x,aim.y end
    local sideThreshold=self.facing=="side" and .82 or 1.12
    if math.abs(dx)>math.abs(dy)*sideThreshold then
      self.facing,self.sideSign="side",dx>0 and 1 or -1
    else
      self.facing,self.sideSign=dy>0 and "back" or "front",1
    end
  end
  local ringing=bellTime and bellTime<.86
  self.state=ringing and "ring_bell" or (swing and swing>0 and "attack" or (moving and (wet and "wade" or "walk") or "idle"))
  local blend=1-math.exp(-dt*15)
  self.energy=self.energy+((moving and 1 or 0)-self.energy)*blend
  self.phase=(self.phase+speed*dt*math.pi/36)%cycle
  local s=math.sin(self.phase)
  local f=self.energy
  local side=self.facing=="side"
  self:steps(dt,speed,wet,vx,vy)
  self.pulse=math.max(0,self.pulse-dt)
  local bounce=math.sin((1-self.pulse/.33)*2*math.pi)*(self.pulse/.33)
  self.pivot.scaleX=self.sideSign*(1-bounce*.11)
  self.pivot.scaleY=1+bounce*.15
  self.reactionArt.visible=self.pulse>.12
  self.reactionArt.y=(1-self.pulse/.33)*9
  self.hip.y=17+math.floor(.5+math.abs(s)*f*(wet and 1.15 or 2.65))
  self.chest.angle=s*f*(side and 3 or 1.8)
  self.head.angle=-self.chest.angle*.5+(1-f)*math.sin(self.clock*2.8)*.8
  if self.sheetSprites then
    local frame=moving and math.floor(self.phase/cycle*8)+1 or 0
    for view,sp in pairs(self.sheetSprites) do
      sp.visible=self.facing==view
      local sheet=self.walkSheets[view]
      if sheet and sp.visible and sheet.frame~=frame then
        sp.textureRect=Dora.Rect(frame*sheet.w,0,sheet.w,sheet.h)
        sheet.frame=frame
      end
      sp.y=0
      sp.angle=attacking and self.toolKey~="bow" and 3 or 0
    end
  end
  for view,parts in pairs(self.tops) do
    parts[1].visible,parts[2].visible=self.facing==view,self.facing==view
  end
  for i,limb in ipairs(self.limbs) do
    local direction=i==1 and -1 or 1
    local travel=s*direction*f
    limb.thigh.angle=travel*(side and 31 or 8)
    limb.thigh.y=-.1+(side and 0 or math.max(0,travel)*(wet and 3.4 or 2.6))
    limb.thigh.x=(side and 2.45 or 4.3)*direction
    limb.shin.angle=math.max(0,-travel)*(side and 25 or 9)
    limb.shoulder.x=(side and 5.2 or 8)*direction
    limb.shoulder.angle=-travel*(wet and 11 or 23)+direction*2
    limb.shoulder.order=(self.facing=="back" or side and i==1) and 0 or 3
    limb.elbow.angle=-math.abs(travel)*13
  end
  local own=self.limbs[2]
  if self.lamp then self.lamp.visible=self.lanternWanted and not attacking or false end
  if self.tool then
    self.tool.visible=not ringing and (not self.lanternWanted or attacking)
    if self.toolKey=="bow" then
      local dx,dy=self.sideSign,0
      if attacking and aim then dx,dy=aim.x,aim.y end
      self.bowSocket.position=V(dx*(attacking and 13 or 10),attacking and 29+dy*12 or 17)
      self.tool.scaleX=-math.abs(self.tool.scaleX)
      self.tool.angle=-math.deg(math.atan(dy,dx))
      self.bowSocket.order=self.facing=="back" and 0 or 8
    elseif self.toolKey=="old" then
      Equipment.poseHook(self,swing,aim)
    else
      self.tool.angle=attacking and 71 or (self.toolKey=="torch" and 10 or -37)
    end
  end
  if ringing then
    local lift=math.sin(math.pi*math.min(1,(bellTime+.075)/.935))
    own.shoulder.angle=-48*lift
    own.elbow.angle=-64*lift+math.sin(bellTime*28)*17*lift
  elseif swing and swing>0 then
    local progress=math.max(0,math.min(1,swing/.22))
    own.shoulder.angle=self.toolKey=="bow" and -54 or -22-97*progress
    own.elbow.angle=self.toolKey=="bow" and -38 or -24+40*progress
  elseif self.lamp and self.lamp.visible then
    own.shoulder.angle=-22
    own.elbow.angle=-32+2.7*s*f
    local target=s*f*12
    self.lanternSpeed=(self.lanternSpeed+(target-self.lanternAngle)*dt*41)*math.exp(-dt*5)
    self.lanternAngle=self.lanternAngle+self.lanternSpeed*dt
    self.handle.angle=-own.shoulder.angle-own.elbow.angle-self.chest.angle+self.lanternAngle
  end
end

return Rig

