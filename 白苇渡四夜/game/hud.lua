local Dora=require("Dora")
local S=require("scenery")
local Equipment=require("equipment")
local UI=require("pixel_ui")
local V=Dora.Vec2
local HUD={}
HUD.__index=HUD

local pale,soft,gold=UI.pale,UI.soft,UI.gold
local text=UI.text
local tides={"满潮","露滩","风暴潮","低潮"}
local herbs={
  "..h.h...",".hHhHh..","..HHH...",".hHHh...",
  "hHhh....",".HH.h...","..hh....","..h....."
}
local charm={
  "...hh...","..hHHh..",".hHhhHh.",".hHHhHh.",
  "..hHHh..","...hh...","...hh...","..h..h.."
}
local heart={
  ".oo...oo.","oHHoooHHo","oHhhhHHHo","oHhhhhHHo",
  ".ohhhhho.","..ohhho..","...oho...","....o...."
}

local function glyph(node,grid,x,y,scale,colors,fill)
  for row,line in ipairs(grid) do
    for col=1,#line do
      local symbol=line:sub(col,col)
      local color=colors[symbol]
      if color then
        if fill and symbol~="o" and col>fill then color=0x424451 end
        S.pixel(node,x+(col-1)*scale,y+(#grid-row)*scale,scale,scale,color)
      end
    end
  end
end

function HUD.new(parent)
  local self=setmetatable({},HUD)
  self.left,self.right,self.bottom=Dora.Node(),Dora.Node(),Dora.Node()
  parent:addChild(self.left)
  parent:addChild(self.right)
  parent:addChild(self.bottom)
  local left,right,bottom=self.left,self.right,self.bottom
  local tools=S.draw(left,0)
  self.slots=S.draw(left,1)
  self.meters=S.draw(right,0)
  self.toolIcons={}
  for index,key in ipairs(Equipment.order) do
    local x=3+(index-1)*40
    text(left,Equipment.keys[index],10,x+9,-7,pale)
    local icon=Equipment.sprite(left,key,33)
    icon.position,icon.order=V(x+18,-26),2
    self.toolIcons[key]=icon
  end
  UI.keycap(tools,5,-65,17,16)
  text(left,"Q",10,13,-57,pale)
  self.tool=text(left,"",13,27,-57,gold,0)
  self.briefing=S.draw(left,0)
  text(left,"守望任务便签",15,18,-92,UI.ink,0)
  self.questContext=text(left,"",13,304,-92,0x865334,1)
  self.objective=text(left,"",16,40,-109,UI.ink,0)
  self.objective.anchor=V(0,1)
  self.objective.alignment="Left"
  self.objective.textWidth=260
  self.objective.lineGap=5
  UI.plate(tools,169,-43,36,36,"slate")
  UI.plate(tools,209,-43,36,36,"slate")
  UI.keycap(tools,170,-14,17,14)
  UI.keycap(tools,210,-14,17,14)
  glyph(tools,herbs,177,-34,2,{h=0x94be89,H=0x4d805f})
  glyph(tools,charm,218,-34,2,{h=0xf0bc77,H=0xa77555})
  text(left,"H",10,178,-7,pale)
  text(left,"F",10,218,-7,pale)
  self.herbs=text(left,"",10,199,-36,pale,1)
  self.charm=text(left,"",10,239,-36,pale,1)
  local status=S.draw(right,-1)
  UI.plate(status,-150,-85,150,85,"slate")
  self.night=text(right,"",15,-10,-54,pale,1)
  self.weather=text(right,"",13,-10,-72,soft,1)
  self.life=text(right,"",12,-10,-29,soft,1)
  self.hintBack=S.draw(bottom,0)
  self.hint=text(bottom,"",13,0,14,pale,0)
  self.hintKey=text(bottom,"",11,0,14,pale)
  self.hint.visible=false
  self.hintBack.visible=false
  self.hintKey.visible=false
  self.dialog=S.draw(bottom,3)
  self.speaker=text(self.dialog,"",12,0,42,gold,0)
  self.line=text(self.dialog,"",16,0,22,pale,0)
  self.line.alignment="Left"
  self.line.lineGap=4
  self.dialog.visible=false
  return self
end

function HUD:layout(width,height,scale)
  local margin=13*scale
  local x,y=width/2-margin,height/2-margin
  self.left.position=V(-x,y)
  self.right.position=V(x,y-45*scale)
  self.bottom.position=V(0,-y)
  for _,group in ipairs({self.left,self.right,self.bottom}) do
    group.scaleX,group.scaleY=scale,scale
  end
end

function HUD:quest(context,message,complete)
  self.questContext.text=context
  if self.objective.text==message and self.questComplete==complete then return end
  self.objective.text=message
  self.questComplete=complete
  local h=math.max(73,self.objective.height+50)
  local note=self.briefing
  note:clear()
  UI.parchment(note,0,-72-h,322,h,5)
  S.pixel(note,17,-104,288,1,0xb98453,163)
  S.pixel(note,19,-123,12,12,0x9e6945)
  S.pixel(note,20,-122,10,10,0xf9e1b5)
  if complete then
    S.line(note,22,-117,25,-120,1,0x546648)
    S.line(note,25,-120,30,-114,1,0x546648)
  end
end

function HUD:say(message)
  local speaker,body=message:match("^([^：]+)：(.+)$")
  if not speaker or #speaker>36 then speaker,body="",message end
  if speaker=="" then
    local title,rest=message:match("^(.-) · (.+)$")
    if title and #title<=30 then speaker,body=title,rest end
  end
  self.message,self.elapsed=body,0
  local chars=utf8.len(body) or #body
  local width=math.max(226,math.min(556,chars*16+28))
  local lines=math.max(1,math.ceil(chars*16/(width-24)))
  local height=20+lines*19+(speaker~="" and 16 or 0)
  self.dialog:clear()
  UI.plate(self.dialog,-width*.5,24,width,height,"slate")
  self.speaker.text=speaker
  self.speaker.position=V(-width*.5+12,24+height-13)
  self.line.position=V(-width*.5+12,24+height-19-(speaker~="" and 15 or 0)-(lines-1)*9)
  self.line.textWidth=width-22
  self.line.text=""
  self.dialog.visible=true
end

function HUD:hintText(message, important)
  message=message or ""
  local visible=message~="" and (important or not self.dialog.visible)
  if message~=self.hintMessage then
    self.hintMessage=message
    local key,body=message:match("^(%u)  (.+)$")
    if not key then
      key,body=message:match("^按住 (%u)  (.+)$")
      if key then body="按住 · "..body end
    end
    body=body or message
    self.hint.text,self.hintKey.text=body,key or ""
    self.hintBack:clear()
    if message~="" then
      local lead=key and 30 or 0
      local width=(utf8.len(body) or 0)*13+20+lead
      local left=-width/2
      UI.plate(self.hintBack,left,1,width,26,"slate")
      self.hint.position=V(left+10+lead,14)
      if key then
        UI.keycap(self.hintBack,left+7,5,22,18)
        self.hintKey.position=V(left+18,14)
      end
    end
  end
  self.hint.visible,self.hintBack.visible=visible,visible
  self.hintKey.visible=visible and self.hintKey.text~=""
end

function HUD:advance(dt,visible)
  self.dialog.visible=visible and self.message~=nil
  if not self.dialog.visible then return end
  self.hint.visible,self.hintBack.visible,self.hintKey.visible=false,false,false
  self.elapsed=self.elapsed+dt
  local cut=utf8.offset(self.message,math.floor(self.elapsed*38)+2)
  local line=cut and self.message:sub(1,cut-1) or self.message
  if self.line.text~=line then self.line.text=line end
end

function HUD:status(state,tide,weather,dodgeCooldown)
  local tideLabel=state.night==1 and ("潮位 %d%%"):format(math.floor(tide*100+.5)) or tides[state.night]
  self.night.text=("第 %d 夜 · %s"):format(state.night,tideLabel)
  self.weather.text=weather
  self.herbs.text=tostring(state.inventory.herbs)
  self.charm.text=state.blessed and "护" or tostring(state.offerings.points)
  self.charm.color3=S.ink(state.blessed and 0xffdc80 or pale):toColor3()
  self.life.text=("%d / 100"):format(math.ceil(state.hp))
  local known=(state.inventory.hammer and 1 or 0)+(state.inventory.bow and 2 or 0)+(state.inventory.torch and 4 or 0)
  if self.prevTool~=state.tool or self.prevKnown~=known then
    self.prevTool,self.prevKnown=state.tool,known
    self.tool.text="切换 · "..(Equipment.names[state.tool] or Equipment.names.old)
    self.slots:clear()
    for i,key in ipairs(Equipment.order) do
      local x=3+(i-1)*40
      local selected=state.tool==key
      UI.plate(self.slots,x,-43,36,36,selected and "lantern" or "muted")
      UI.keycap(self.slots,x+1,-14,17,14,selected and "lantern" or "bronze")
      self.toolIcons[key].opacity=Equipment.available(state,key) and 1 or .23
    end
  end

  local gauge=dodgeCooldown and math.floor(96*(1-math.min(1,dodgeCooldown/.68)))
  if self.prevHp==state.hp and self.prevGauge==gauge then return end
  self.prevHp,self.prevGauge=state.hp,gauge
  self.meters:clear()
  for i=1,5 do
    local fill=math.floor(1+8*math.max(0,math.min(1,(state.hp-(i-1)*20)/20)))
    glyph(self.meters,heart,-130+(i-1)*24,-19,2,
      {o=0x432c3a,H=0xf48d78,h=0xc65d58},fill)
  end
  if gauge and gauge<96 then
    S.pixel(self.meters,-140,-35,97,3,0x2b3542,220)
    S.pixel(self.meters,-140,-35,gauge,3,0x8fb0a7)
  end
end

function HUD.pin(parent)
  local pin=S.draw(parent,1550)
  UI.keycap(pin,-12,35,24,17)
  S.poly(pin,{{-3,35},{3,35},{0,31}},UI.gold)
  pin.visible=false
  return {node=pin,key=text(pin,"E",10,0,43,pale)}
end

function HUD.showPin(pin,x,y,key)
  pin.node.visible=key~=nil
  if not key then return end
  pin.node.position=V(x,y)
  if pin.key.text~=key then pin.key.text=key end
end

return HUD
