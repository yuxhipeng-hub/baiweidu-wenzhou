local Dora=require("Dora")
local V=Dora.Vec2
local E={}
E.order={"old","hammer","bow","torch"}
E.names={old="旧船钩",hammer="硬青石重锤",bow="旧猎弓",torch="驱雾火把"}
E.keys={"1","2","3","4"}
E.hookDuration=.28
E.hookContact=.105

-- The texture wraps the grip near its lower end. Offsets are the free fist
-- locations in the front, side and back player sheets, in rig units.
local hookGrip=V(24/48,11/48)
local hookStances={
  front={x=-8.6,y=17.6,angle=-40,mirror=-1,sweep=-1},
  side={x=.4,y=17.6,angle=44,mirror=1,sweep=1},
  back={x=8.6,y=17.6,angle=40,mirror=1,sweep=-1},
}

local function angleBetween(from,to,t)
  local turn=(to-from+180)%360-180
  local eased=t*t*(3-2*t)
  return from+turn*eased
end

local function sideGrip(rig,sheet,walk,tilt,c,s)
  local grip=rig.hookGripArt
  if not grip then
    grip=assert(Dora.Sprite(sheet.texture,Dora.Rect(24,39,6,7)))
    grip.anchor,grip.order,grip.filter=V(0,0),8,"Point"
    rig.pivot:addChild(grip)
    rig.hookGripArt=grip
  end
  if rig.hookGripFrame~=walk.frame then
    grip.textureRect=Dora.Rect(walk.frame*walk.w+24,39,6,7)
    grip.size=Dora.Size(6,7)
    rig.hookGripFrame=walk.frame
  end
  local scale=sheet.scaleY
  local x,y=(24-walk.w/2)*scale,(walk.h-46)*scale
  grip.scaleX,grip.scaleY=scale,scale
  grip.position=V(x*c+y*s,y*c-x*s)
  grip.angle,grip.visible=tilt,rig.tool.visible
end

function E.poseHook(rig,swing,aim)
  local hook=rig.tool
  local stance=hookStances[rig.facing]
  local sheet=rig.sheetSprites and rig.sheetSprites[rig.facing]
  local tilt=sheet and sheet.angle or 0
  local c,s=math.cos(math.rad(tilt)),math.sin(math.rad(tilt))
  hook.anchor=hookGrip
  hook.position=V(stance.x*c+stance.y*s,stance.y*c-stance.x*s)
  hook.scaleX=math.abs(hook.scaleX)*stance.mirror
  hook.order=sheet and 1 or 7
  local sideWalk=rig.facing=="side" and rig.walkSheets and rig.walkSheets.side
  if sideWalk then
    -- Place the handle between the coat and the fingers when seen in profile.
    hook.order=7
    sideGrip(rig,sheet,sideWalk,tilt,c,s)
  elseif rig.hookGripArt then
    rig.hookGripArt.visible=false
  end
  local angle=stance.angle
  if aim and swing and swing>0 then
    local elapsed=E.hookDuration-swing
    local target=90-math.deg(math.atan(aim.y,aim.x*rig.sideSign))
    local windup=target-stance.sweep*68
    local follow=target+stance.sweep*30
    if elapsed<.06 then
      angle=angleBetween(angle,windup,elapsed/.06)
    elseif elapsed<E.hookContact then
      local t=(elapsed-.06)/(E.hookContact-.06)
      angle=windup+(target-windup)*t
    elseif elapsed<.16 then
      angle=angleBetween(target,follow,(elapsed-E.hookContact)/(.16-E.hookContact))
    else
      angle=angleBetween(follow,angle,(elapsed-.16)/(E.hookDuration-.16))
    end
  end
  hook.angle=angle
end

function E.hookHead(rig,parent)
  local hook=rig.tool
  local angle=math.rad(hook.angle)
  local c,s=math.cos(angle),math.sin(angle)
  local x,y=5*hook.scaleX,27*hook.scaleY
  local p=V(hook.x+x*c+y*s,hook.y+y*c-x*s)
  return parent:convertToNodeSpace(rig.pivot:convertToWorldSpace(p))
end

function E.available(state,key)
  return key=="old" or state.inventory[key]
end

function E.sprite(parent,key,size)
  local file="assets/equipment/"..key..".png"
  local node=assert(Dora.Sprite(file),file)
  node.filter="Point"
  node.scaleX=size/node.texture.width
  node.scaleY=node.scaleX
  parent:addChild(node)
  return node
end

return E
