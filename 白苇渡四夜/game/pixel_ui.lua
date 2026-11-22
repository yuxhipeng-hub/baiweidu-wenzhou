local Dora=require("Dora")
local S=require("scenery")
local V=Dora.Vec2
local UI={
  pale=0xf5e6c8,
  soft=0xbbc9cb,
  gold=0xe3b87e,
  mint=0xaee5c8,
  ink=0x4a2612,
}

local styles={
  slate={0x10202b,0x354b55,0x1d303e,0x667a7e,238},
  muted={0x14212c,0x32404d,0x1d2c37,0x53616f,228},
  bronze={0x30252a,0x886049,0x45373b,0xd09b60,250},
  lantern={0x192932,0x99734e,0x345557,0xe3b87e,255},
}

function UI.text(parent,value,size,x,y,color,anchor)
  local node=assert(Dora.Label("sarasa-mono-sc-regular",size))
  node.text,node.position,node.anchor=value,V(x,y),V(anchor or .5,.5)
  node.color3=S.ink(color or UI.pale):toColor3()
  node.order=2
  parent:addChild(node)
  return node
end

local function stair(node,x,y,w,h,cut,color,alpha)
  S.pixel(node,x+cut,y,w-2*cut,2,color,alpha)
  S.pixel(node,x+2,y+2,w-4,cut-2,color,alpha)
  S.pixel(node,x,y+cut,w,h-2*cut,color,alpha)
  S.pixel(node,x+2,y+h-cut,w-4,cut-2,color,alpha)
  S.pixel(node,x+cut,y+h-2,w-2*cut,2,color,alpha)
end

function UI.plate(node,x,y,w,h,style)
  local dark,edge,fill,light,alpha=table.unpack(styles[style or "slate"])
  local cut=h<24 and 4 or 6
  stair(node,x,y-2,w,h,cut,dark,alpha)
  stair(node,x,y,w,h,cut,edge)
  stair(node,x+1,y+1,w-2,h-2,cut-1,fill)
  S.pixel(node,x+cut+1,y+h-2,w-2*cut-2,1,light,200)
  S.pixel(node,x+cut+1,y+1,w-2*cut-2,1,dark,210)
end

function UI.keycap(node,x,y,w,h,style)
  UI.plate(node,x,y,w,h,style or "bronze")
end

function UI.parchment(node,x,y,w,h,trim)
  stair(node,x,y-4,w,h,8,0x181f28,165)
  stair(node,x,y,w,h,8,0x5a341b)
  stair(node,x+trim,y+trim,w-2*trim,h-2*trim,6,0xd99b52)
  local margin=trim+4
  stair(node,x+margin,y+margin,w-2*margin,h-2*margin,5,0xf5d9a6)
  S.pixel(node,x+margin+5,y+margin,w-2*margin-10,2,0xe5be84)
  S.pixel(node,x+margin+5,y+h-margin-2,w-2*margin-10,2,0xffedc6)
end

return UI
