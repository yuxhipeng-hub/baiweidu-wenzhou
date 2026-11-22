local Dora = require("Dora")
local S = require("scenery")
local G = require("geometry")
local Rig = require("rig")
local H = {}
local V = Dora.Vec2

local floor={-259,-148,518,277}
local furniture={{-208,30,115,70},{-42,57,84,44},{67,44,124,42},{151,-39,64,34}}
local sites={
  {id="note",x=122,y=28,radius=48,prompt="读阿澜的字条"},
  {id="chest",x=177,y=-53,radius=41,prompt="开木箱"},
  {id="altar",x=0,y=39,radius=45,prompt="在妈祖香案上香"},
  {id="bed",x=-153,y=11,radius=44,prompt="查看木床"},
  {id="door",x=0,y=-121,radius=37,prompt="出门"},
}
H.spawn={119,16}
H.frame={width=572,height=361,centerY=9.5}
H.guideTargets={desk=sites[1],bed=sites[4],door=sites[5]}

function H.canWalk(x,y)
  if not G.inRect(floor,x,y,-8) then return false end
  for _,box in ipairs(furniture) do
    if G.inRect(box,x,y,7) then return false end
  end
  return true
end

function H.siteAt(x,y)
  for _,s in ipairs(sites) do
    if (x-s.x)^2+(y-s.y)^2<=s.radius^2 then return s end
  end
end

local function timber(n,x,y,w,h)
  S.pixel(n,x,y,w,h,0x372a31)
  S.pixel(n,x+2,y+2,w-4,h-4,0x694839)
  S.pixel(n,x+3,y+h-4,w-6,2,0x9c6c4a)
  S.pixel(n,x+3,y+4,w-6,1,0x80583e)
end

local function ceramic(n,x,y,r,color)
  S.poly(n,{{x-r,y+3},{x-r+2,y+9},{x-3,y+11},{x-3,y+15},
    {x+3,y+15},{x+3,y+11},{x+r-2,y+9},{x+r,y+3},{x+r-3,y},{x-r+3,y}},
    0x392c34)
  S.pixel(n,x-r+2,y+3,r*2-4,5,color)
  S.pixel(n,x-r+3,y+8,r*2-6,2,color)
  S.pixel(n,x-3,y+13,6,2,0xb69f7f)
  S.pixel(n,x-r+3,y+6,3,2,0xc8aa87)
end

local function warmPool(n,x,y,r)
  for i=3,1,-1 do
    local h=math.floor(r*i*.21)
    local w=math.floor(r*i*.56)
    for row=-3,3 do
      local span=math.floor(math.sqrt(15-row*row)*w*.27)
      S.pixel(n,x-span,y+row*h/4,span*2,math.max(1,math.ceil(h/4)),0xe6a75d,10+i*3)
    end
  end
end

local function wallWindow(n,x,y)
  timber(n,x-4,y-4,64,51)
  S.pixel(n,x,y,56,43,0x243742)
  for i=0,3 do
    for j=0,2 do
      local u,v=x+3+i*13,y+4+j*12
      S.pixel(n,u,v,11,10,({0x355970,0x3e657a,0x304b62})[(i+j)%3+1])
      S.pixel(n,u+1,v+7,4,1,0x759cab,155)
      if (i+j)%2==0 then
        S.pixel(n,u+5,v+2,2,4,0x648b9f,133)
        S.pixel(n,u+8,v+1,1,2,0xa7c0bd,90)
      end
    end
  end
  S.pixel(n,x-6,y-4,68,4,0x9b704e)
end

local function wallLamp(n,x,y)
  S.pixel(n,x-2,y+8,4,10,0x4b332e)
  S.pixel(n,x-6,y-7,12,16,0x4a2c2a)
  S.pixel(n,x-4,y-5,8,12,0xb7653b)
  S.pixel(n,x-2,y-4,4,9,0xffcf86)
  S.pixelGlow(n,x,y-1,22,0xf3a352,23)
  S.pixel(n,x-5,y-8,10,3,0x8f5742)
end

local function textile(n,x,y,w,h)
  S.pixel(n,x+3,y-3,w,h,0x342931,138)
  S.pixel(n,x,y,w,h,0x5d363a)
  S.pixel(n,x+4,y+4,w-8,h-8,0xa1674e)
  S.pixel(n,x+8,y+8,w-16,h-16,0x795552)
  for col=0,math.floor((w-34)/16) do
    local u=x+15+col*16
    for row=0,math.floor((h-29)/13) do
      local v=y+12+row*13
      S.pixel(n,u,v+2,10,2,0xa67a59)
      S.pixel(n,u+4,v,2,6,0xa67a59)
      S.pixel(n,u+4,v+2,2,2,0xd49b66)
    end
  end
  for u=x+4,x+w-4,6 do
    S.pixel(n,u,y-3,2,3,0xb99168)
    S.pixel(n,u,y+h,2,3,0xb99168)
  end
end

function H.decorateExterior(world,house)
  local x,y=table.unpack(house)
  local threshold=S.draw(world,-1160)
  S.at(threshold,x,y)
  S.pixel(threshold,-57,-19,114,22,0x383443,192)
  for row=0,2 do
    local width=40+row*12
    for col=-2,2 do
      local u=col*width/5
      S.pixel(threshold,u-width/11,-(row+1)*6,width/5-1,6,0x78707a)
      S.pixel(threshold,u-width/11,-(row+1)*6+4,width/5-1,1,0xa59388)
    end
  end

end

function H.build(root)
  local node=Dora.Node()
  node.visible=false
  root:addChild(node)
  local n=S.draw(node,-1600)
  S.pixel(n,-286,-171,572,346,0x121723,158)
  S.pixel(n,-279,-163,558,336,0x302a36)
  S.pixel(n,-268,-154,536,315,0x47343a)
  S.pixel(n,-259,-148,518,277,0x553c35)
  for i=0,19 do
    local y=-147+i*14
    for j=0,6 do
      local x=-258+j*92-(i*19)%64
      local start,finish=math.max(-257,x),math.min(257,x+89)
      local color=({0x70503f,0x795540,0x674936,0x715044})[(i*3+j)%4+1]
      S.pixel(n,start,y,finish-start,12,color)
      S.pixel(n,start,y+11,finish-start,1,0x8a644b)
      for k=1,4 do
        local u=math.max(-257,x+3+(k*23+i*13+j*11)%76)
        S.pixel(n,u,y+(k*3)%10,math.min(8+(i+k)%10,257-u),1,0x64463a)
      end
    end
  end
  for _,x in ipairs({-242,-155,-69,18,105,192}) do
    S.pixel(n,x,117,68,63,0x654b46)
    S.pixel(n,x,117,68,8,0x4d3940)
    S.pixel(n,x+3,133,63,44,0x76584c)
    S.pixel(n,x+3,175,63,2,0x8b6957)
  end
  for _,x in ipairs({-266,-162,-58,53,158,258}) do timber(n,x,113,9,74) end
  timber(n,-267,178,535,12)
  timber(n,-267,112,535,8)
  wallWindow(n,-235,126)
  wallWindow(n,175,126)
  wallLamp(n,-113,145)
  wallLamp(n,118,145)
  for _,x in ipairs({-258,248}) do timber(n,x,-149,12,327) end
  for i=0,22 do
    local x=-263+i*23
    S.pixel(n,x,-156,22,10,({0x514750,0x5b4b51,0x645059})[i%3+1])
    S.pixel(n,x+2,-148,17,2,0x836962)
  end
  S.pixel(n,-34,-161,68,16,0x282936)
  timber(n,-34,-151,68,8)
  textile(n,-67,-106,134,75)
  warmPool(n,-105,93,49)
  warmPool(n,122,93,53)
  warmPool(n,-4,46,44)

  local corner=S.draw(node,72)
  ceramic(corner,-231,-84,13,0x926447)
  ceramic(corner,-208,-95,9,0x697b77)
  ceramic(corner,233,-82,13,0x875b49)
  for j=0,3 do
    local y=-90+j*3
    S.line(corner,205,y,225,y,1.15,j%2==0 and 0xa7865e or 0x7a6248)
  end
  local hooks=S.draw(node,-143)
  timber(hooks,130,143,41,7)
  for j=0,2 do
    local x=138+j*12
    S.line(hooks,x,143,x,129,1,0x6b4938)
    S.poly(hooks,{{x-2,129},{x+2,129},{x+4,125},{x+1,119},{x-1,116},{x-3,122}},0x966e52)
    S.pixel(hooks,x,124,1,5,0xcba37b)
  end

  local artwork={"interior-bed","interior-altar","interior-desk","interior-chest"}
  for i,box in ipairs(furniture) do
    local x,y,w=table.unpack(box)
    local shade=S.draw(node,-1588)
    S.pixel(shade,x-5,y-8,w+10,12,0x27212d,138)
    local sprite=assert(S.image(node,"integrated/"..artwork[i],w,x+w/2,y,0,-y))
    sprite.position=V(x+w/2,y-4)
  end

  local peaceBell=S.draw(node,-furniture[3][2]+1)
  S.pixel(peaceBell,142,59,13,2,0x694735)
  S.poly(peaceBell,{{142,61},{145,66},{145,70},{151,70},{152,65},{155,61}},0x9b5e2f)
  S.pixel(peaceBell,145,62,6,5,0xe4a85a)
  S.pixel(peaceBell,147,69,3,4,0xc68a45)
  S.pixel(peaceBell,145,66,2,2,0xffe3a2)

  local avatar=Rig.new(node,"fisher")
  avatar.root.scaleX,avatar.root.scaleY=1.28,1.28
  return node,avatar,peaceBell
end

return H

