local Dora=require("Dora")
local G,S=require("geometry"),require("scenery")
local V=Dora.Vec2
local R={}
local pierLength,boardingReach=37,6
local waterDeck=5
local plankColors={0x7e5d49,0x89644a,0x936f54,0x87634f,0x765847}

local function basis(spec)
  local dx,dy=spec[2],spec[3]
  local length=math.sqrt(dx*dx+dy*dy)
  return dx/length,dy/length
end

function R.endPoint(spec,x,y,offset)
  local dx,dy=basis(spec)
  local length=(spec[1]=="boat" and pierLength+boardingReach or 26)+(offset or 0)
  return x+dx*length,y+dy*length,spec[1]=="boat" and waterDeck or nil
end

function R.mooringOffset(spec,x,y,isWater)
  local dx,dy=basis(spec)
  local hull={{25,0},{37,-16},{37,16},{56,-16},{56,16},{72,-16},{72,16},{89,0}}
  for offset=0,120,4 do
    local fits=true
    for _,p in ipairs(hull) do
      local along,side=p[1]+offset,p[2]
      local u,v=x+dx*along-dy*side,y+dy*along+dx*side
      if not isWater(u,v-2) or not isWater(u,v+2) then fits=false; break end
    end
    if fits then return offset end
  end
  error(("no open water off the wharf at %.1f,%.1f"):format(x,y))
end

local function ferryDeck(ground,posts,quad,stroke,edge,half)
  quad(ground,-11,edge+1,-half-2,half+2,0x34303a,-4)
  quad(ground,-11,edge,-half-1,half+1,0x523e37)
  for n=-10,edge-1,6 do
    local stop=math.min(n+5,edge)
    local i=math.floor((n+10)/6)
    quad(ground,n,stop,-half,half,plankColors[i%#plankColors+1])
    stroke(ground,n+.75,-half+1,n+.75,half-1,0xab8766,.48)
    if stop-n>3 then
      local cross=(i*7)%(half+2)-half*.5
      stroke(ground,n+2,cross,n+2,math.min(half-2,cross+4+i%4),0x654b40,.50)
      for _,side in ipairs({-1,1}) do
        local c=side*(half-2)
        quad(ground,n+2,n+3,c,c+1,0x47383a)
      end
    end
  end
  quad(ground,-10,edge,-half-1,-half+1,0x624b40,1)
  quad(ground,-10,edge,half-1,half+1,0x705446,1)

  -- A narrow hinged boarding board leaves a clear lane between the end posts.
  quad(ground,edge-2,edge+10,-4,4,0x41333a,-1)
  quad(ground,edge-2,edge+9,-3.5,3.5,0x8e6b51,1)
  stroke(ground,edge-1,-.25,edge+8,-.25,0x62483e,.42,1)
  stroke(ground,edge+5,-3,edge+5,3,0xaa845d,.48,1)
  for _,a in ipairs({-3,edge-3}) do
    for _,side in ipairs({-1,1}) do
      local c=side*(half+.5)
      stroke(posts,a,c,a,c,0x49363a,2.1,-5,6)
      stroke(posts,a,c+.6,a,c+.6,0x987454,.58,-2,6)
      if a==edge-3 then stroke(posts,a-1,c,a+1,c,0xb49773,.65,3) end
    end
  end
end

function R.build(parent,spec,x,y,height,label,closed,offset)
  local dx,dy=basis(spec)
  offset=offset or 0
  local z=height(y,x)
  local ground=S.draw(parent,-1130)
  local prop=S.draw(parent,math.floor(-y)-1)
  local kind=spec[1]
  local edge=pierLength+offset
  local function point(along,cross,raised)
    local deck=z
    if kind=="boat" then
      local ramp=math.max(0,math.min(1,along/edge))
      deck=z+(waterDeck-z)*ramp
    end
    return {G.project(x+dx*along-dy*cross,y+dy*along+dx*cross,deck+(raised or 0))}
  end
  local function quad(node,a,b,c,d,rgb,rise,alpha)
    S.poly(node,{point(a,c,rise),point(b,c,rise),point(b,d,rise),point(a,d,rise)},rgb,alpha)
  end
  local function stroke(node,a,b,c,d,rgb,width,riseA,riseB)
    local p,q=point(a,b,riseA),point(c,d,riseB or riseA)
    S.line(node,p[1],p[2],q[1],q[2],width,rgb)
  end
  if kind=="boat" then
    ferryDeck(ground,prop,quad,stroke,edge,spec.halfWidth or 12)
    local c=(spec.halfWidth or 12)-3
    stroke(prop,edge-3,c,edge+12,c-2,0x51423d,.85,3,-2)
    stroke(prop,edge-3,c,edge+12,c-2,0xa0886c,.45,4,-1)
  elseif kind=="boardwalk" or kind=="drawbridge" then
    local edge=61
    local half=spec.halfWidth or 12
    if closed then edge=17 end
    quad(ground,-11,edge+3,-half-2,half+2,0x342c35,-5)
    for n=-10,edge,5 do
      quad(ground,n,n+4,-half,half,({0x875c43,0x926849,0x77513c})[math.floor(n/5)%3+1])
      stroke(ground,n,1-half,n,half-1,0xb18455,.46)
      for _,c in ipairs({2-half,half-2}) do
        local p=point(n+2,c)
        S.pixel(ground,p[1],p[2],1,1,0x432f31)
      end
    end
    local posts={-6}
    for a=17,edge-5,22 do posts[#posts+1]=a end
    posts[#posts+1]=edge
    for _,a in ipairs(posts) do
      for _,c in ipairs({-half-1,half+1}) do
        stroke(prop,a,c,a,c,0x3e2c2c,2.6,-6,9)
        stroke(prop,a,c+1,a,c+1,0xaa7b56,.65,-4,8)
      end
    end
    if closed then
      stroke(prop,edge,-12,edge+5,-12,0x7a5340,2,4,25)
      stroke(prop,edge,12,edge+5,12,0x7a5340,2,4,25)
      stroke(prop,edge+5,-12,edge+5,12,0xa36b4c,2,25)
    end
  else
    local edge=kind=="trail" and 55 or 62
    local core=kind=="trail" and 0x7a6651 or 0x696372
    quad(ground,-13,edge,-12,12,0x353544,-3)
    for n=-12,edge-4,6 do
      for c=-11,5,8 do
        local tone=(n+math.floor(c/2))%5==0 and 0x817785 or core
        quad(ground,n,n+5,c,c+7,tone)
        stroke(ground,n+1,c+1,n+1,c+6,kind=="trail" and 0x967858 or 0x92838a,.45)
      end
    end
    if kind=="stairs" or kind=="causeway" then
      for _,a in ipairs({3,25,47}) do
        for _,c in ipairs({-13,13}) do
          stroke(prop,a,c,a,c,0x454554,2.3,-3,8)
          stroke(prop,a,c+.5,a,c+.5,0x8c808c,.65,2,8)
        end
      end
    end
  end

  local sign=point(kind=="boat" and -15 or -4,kind=="boat" and 38 or -30,13)
  local sx,sy=table.unpack(sign)
  S.pixel(prop,sx-2,sy-13,4,18,0x392c31)
  S.pixel(prop,sx-1,sy-12,1,15,0xa57453)
  local w=math.max(36,(utf8.len(label) or 3)*9+11)
  S.pixel(prop,sx-w*.5,sy+2,w,16,0x3a2c32)
  S.pixel(prop,sx-w*.5+1,sy+3,w-2,14,0x886044)
  S.pixel(prop,sx-w*.5+1,sy+16,w-2,1,0xbc8d61)
  local text=assert(Dora.Label("sarasa-mono-sc-regular",9))
  text.text,text.position,text.color3=label,V(sx,sy+10),S.ink(0xf3deb2):toColor3()
  prop:addChild(text)
  if kind~="boat" then return end

  -- The hull runs along the face of the pier. Keep the deck opening aligned
  -- with the gangway and facing the land side of the berth.
  local upright=math.abs(dx)>math.abs(dy)
  local baseWidth=upright and 37 or 81
  local width=spec.boatWidth or baseWidth
  local berth=edge+(upright and 20 or 14)+(width-baseWidth)*.16
  local shipX,shipY=x+dx*berth,y+dy*berth
  local ship=Dora.Node()
  ship.order=math.floor(-shipY)
  parent:addChild(ship)
  local style=upright and "upright" or "side"
  local model=assert(S.image(ship,"integrated/wupeng-ferry-"..style,width,shipX,shipY,waterDeck))
  model.anchor=upright and V(.5,.65) or V(.41,.27)
  if upright and dx>0 then model.scaleX=-model.scaleX end
  return ship
end

return R
