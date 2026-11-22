local Dora=require("Dora")
local S,UI=require("scenery"),require("pixel_ui")
local story=require("config.story")
local V=Dora.Vec2

local Letter={}
Letter.__index=Letter
local width,height=774,360
local nightWords={"第一夜","第二夜","第三夜","第四夜"}
local paperInk=UI.ink
local buttonWidth,buttonHeight=210,37
local buttonX,buttonY=width/2-34,-height/2+35

local function hand(parent,size,x,y,anchor)
  local node=assert(Dora.Label("assets/fonts/WatchLetter.ttf",size,false))
  node.position,node.anchor=V(x,y),V(anchor,.5)
  node.color3=S.ink(paperInk):toColor3()
  node.order=2
  parent:addChild(node)
  return node
end

function Letter.new(parent)
  local self=setmetatable({},Letter)
  self.shade=S.draw(parent,40)
  self.panel=S.draw(self.shade,1)
  local panel=self.panel
  UI.parchment(panel,-width/2,-height/2,width,height,11)
  local left=-width/2+47
  self.night=UI.text(panel,"",16,left,122,0x8c5332,0)
  self.title=hand(panel,38,left,79,0)
  for _,y in ipairs({48,-106}) do
    S.pixel(panel,left,y,width-94,1,0xb98453,150)
  end
  -- Heat-stamped lantern in the upper corner.
  local stamp=width/2-76
  S.pixel(panel,stamp-19,77,38,40,0xf0cc96)
  S.pixel(panel,stamp-14,80,28,32,0x924f34)
  S.pixel(panel,stamp-11,83,22,26,0xf8db9e)
  S.pixel(panel,stamp-3,105,6,7,0x924f34)
  S.pixel(panel,stamp-8,90,3,11,0x924f34)
  S.pixel(panel,stamp+5,90,3,11,0x924f34)
  S.pixel(panel,stamp-7,92,14,7,0xc36b3d)
  S.pixel(panel,stamp-2,94,4,4,0xffe6a4)
  self.lines={}
  for i=1,4 do self.lines[i]=hand(panel,27,left,23-(i-1)*33,0) end
  UI.keycap(panel,buttonX-buttonWidth,buttonY,buttonWidth,buttonHeight)
  self.prompt=UI.text(panel,"",17,buttonX-buttonWidth/2,buttonY+buttonHeight/2)
  self.count=UI.text(panel,"",14,left,buttonY+buttonHeight/2,0x8c5332,0)
  self.shade.visible=false

  self.ribbon=S.draw(parent,12)
  self.subtitle=UI.text(self.ribbon,"",22,0,0,0xffe5b6)
  self.subtitle.alignment="Center"
  self.subtitle.textWidth=722
  self.subtitle.lineGap=6
  self.ribbon.visible=false
  return self
end

function Letter:layout(w,h,uiScale)
  self.shade:clear()
  S.pixel(self.shade,-w/2,-h/2,w,h,0x0d1b30,190)
  self.scale=math.min(w*.94/width,h*.86/height,uiScale*1.14)
  self.panel.scaleX,self.panel.scaleY=self.scale,self.scale
  local captionScale=math.min(uiScale,w*.94/780)
  self.ribbon.scaleX,self.ribbon.scaleY=captionScale,captionScale
  self.ribbon.position=V(0,-h/2+78*captionScale)
end

function Letter:showPage()
  local page=self.pages[self.index]
  self.title.text=page.title
  for i,label in ipairs(self.lines) do
    local isSignature=page.signed and i==#page.lines
    label.text=page.lines[i] or ""
    label.anchor=V(isSignature and 1 or 0,.5)
    label.x=isSignature and width/2-50 or -width/2+47
  end
  self.prompt.text=self.index<#self.pages and "按 E / Space 继续" or "按 E / Space 收起信笺"
  self.count.text=#self.pages>1 and ("%d / %d"):format(self.index,#self.pages) or ""
end

function Letter:open(night)
  self.pages,self.index=story.Letters[night],1
  self.night.text=nightWords[night].." · 守望来信"
  self:showPage()
  self.shade.visible=true
end

function Letter:close()
  self.pages=nil
  self.shade.visible=false
end

function Letter:advance()
  if self.index<#self.pages then
    self.index=self.index+1
    self:showPage()
    return false
  end
  self:close()
  return true
end

function Letter:continueAt(x,y)
  x,y=x/self.scale,y/self.scale
  return x>=buttonX-buttonWidth and x<=buttonX and y>=buttonY and y<=buttonY+buttonHeight
end

function Letter:caption(message)
  self.ribbon.visible=message~=nil
  if not message then return end
  self.subtitle.text=message
  local h=math.max(49,self.subtitle.height+23)
  self.ribbon:clear()
  UI.plate(self.ribbon,-380,-h/2,760,h,"slate")
  S.pixel(self.ribbon,-367,-h/2+11,3,h-22,0xc78954)
  S.pixel(self.ribbon,364,-h/2+11,3,h-22,0xc78954)
end

return Letter
