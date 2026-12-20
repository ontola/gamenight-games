-- Full-screen Bubble Buddies renderer. No words on screen: hearts, wave dots,
-- a time bar along the top and drawn power-up icons carry all information.
local Face=require("shared.face")
local B=require("games.coop.bubbles")
local V={}
local C={sky1={.05,.08,.16},sky2={.10,.07,.20},ink={.95,.96,.9},dim={.48,.56,.66},mint={.36,.9,.73},
  orange={1,.58,.36},gold={1,.81,.4},coral={.97,.44,.49},ice={.6,.88,1},violet={.72,.5,.91},ground={.07,.10,.17}}
local sizes={{.37,.86,.66},{.34,.79,.91},{.72,.50,.91},{1,.62,.33}}
local slots={{1,.58,.36},{.36,.9,.73},{1,.81,.4},{.61,.53,1}}
local icon={multi=C.gold,ghost=C.ice,rapid=C.orange,speed=C.mint,shield={.45,.7,1},freeze=C.ice,dynamite=C.coral,heart=C.coral}
local G
local function color(c,a) G.setColor(c[1],c[2],c[3],a or 1) end
local function hex(p)
  if p.color and p.color:match("^#%x%x%x%x%x%x$") then
    return {tonumber(p.color:sub(2,3),16)/255,tonumber(p.color:sub(4,5),16)/255,tonumber(p.color:sub(6,7),16)/255}
  end
  return slots[(p.slot-1)%4+1]
end
-- Shapes are meshes fanned out from their middle: filling a hollow outline as
-- one polygon paints triangles over each other, which shows when see-through.
local function fan(points,cy)
  local vertices={{0,cy or 0}}
  for i=1,#points,2 do vertices[#vertices+1]={points[i],points[i+1]} end
  vertices[#vertices+1]={points[1],points[2]}
  return G.newMesh({{"VertexPosition","float",2}},vertices,"fan","static")
end
local shapes={}
local function heart(x,y,s,c,a)
  if not shapes.heart then
    local pts={}
    for i=0,63 do
      local t=i/64*math.pi*2
      pts[#pts+1]=math.sin(t)^3
      pts[#pts+1]=-(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/16
    end
    shapes.heart=fan(pts,-.05)
  end
  color(c,a); G.draw(shapes.heart,x,y,0,s*1.05)
end
-- A heart in two halves along a jagged crack, `open` from 0 to 1 apart.
local function broken(x,y,s,c,a,open)
  if not shapes.left then
    local crack={{0,-.31},{.13,-.08},{-.12,.16},{.12,.42},{-.06,.66},{0,1.06}}
    for side,name in pairs({[-1]="left",[1]="right"}) do
      local pts={}
      for i=0,40 do
        local t=i/40*math.pi
        pts[#pts+1]=side*math.sin(t)^3
        pts[#pts+1]=-(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/16
      end
      for i=#crack,1,-1 do pts[#pts+1]=crack[i][1]; pts[#pts+1]=crack[i][2] end
      shapes[name]=G.newMesh({{"VertexPosition","float",2}},(function()
        local v={}
        for _,tri in ipairs(love.math.triangulate(pts)) do for i=1,6,2 do v[#v+1]={tri[i],tri[i+1]} end end
        return v end)(),"triangles","static")
    end
  end
  color(c,a)
  G.draw(shapes.left,x-open*s*.14,y+open*s*.05,-open*.16,s)
  G.draw(shapes.right,x+open*s*.14,y+open*s*.05,open*.16,s)
end
-- Plump star with rounded points.
local function star(x,y,r,c,a,turn)
  if not shapes.star then
    local pts={}
    for i=0,119 do
      local ang=-math.pi/2+i/120*math.pi*2
      local d=math.abs(((i/24)+.5)%1-.5)*2
      local rr=.52+.48*(1-d)^1.35
      if d<.14 then rr=rr-.06*(1-d/.14)^2 end
      pts[#pts+1]=math.cos(ang)*rr; pts[#pts+1]=math.sin(ang)*rr
    end
    shapes.star=fan(pts)
  end
  color(c,a); G.draw(shapes.star,x,y,turn or 0,r)
end
-- Soft round glow, strongest in the middle.
local function glow(x,y,r,c,a)
  if not shapes.glow then
    local v={{0,0,0,0,1,1,1,1}}
    for i=0,40 do local ang=i/40*math.pi*2; v[#v+1]={math.cos(ang),math.sin(ang),0,0,1,1,1,0} end
    shapes.glow=G.newMesh(v,"fan","static")
  end
  color(c,a); G.draw(shapes.glow,x,y,0,r)
end
-- One small glyph per power, drawn inside a pickup bubble or above a player.
function V.glyph(kind,x,y,s,a)
  local c=icon[kind]; G.setLineWidth(math.max(2,s*.16))
  if kind=="multi" then
    for i=-1,1 do color(c,a); G.rectangle("fill",x+i*s*.42-s*.07,y-s*.55,s*.14,s*1.1); G.polygon("fill",x+i*s*.42,y-s*.8,x+i*s*.42-s*.17,y-s*.5,x+i*s*.42+s*.17,y-s*.5) end
  elseif kind=="ghost" then
    color(c,a*.35); G.rectangle("fill",x-s*.2,y-s*.8,s*.4,s*1.5,s*.15)
    color(c,a); G.rectangle("line",x-s*.2,y-s*.8,s*.4,s*1.5,s*.15)
  elseif kind=="rapid" then
    color(c,a); for i=0,2 do local yy=y-s*.6+i*s*.45; G.polygon("fill",x-s*.55,yy+s*.35,x,yy,x+s*.55,yy+s*.35) end
  elseif kind=="speed" then
    color(c,a); for i=0,1 do local xx=x-s*.45+i*s*.5; G.polygon("fill",xx,y-s*.6,xx+s*.5,y,xx,y+s*.6) end
  elseif kind=="shield" then
    color(c,a); G.polygon("fill",x-s*.6,y-s*.6,x+s*.6,y-s*.6,x+s*.55,y+s*.05,x,y+s*.75,x-s*.55,y+s*.05)
    color(C.ink,a*.5); G.polygon("fill",x-s*.35,y-s*.42,x,y-s*.42,x,y+s*.45,x-s*.32,y)
  elseif kind=="freeze" then
    color(c,a); for i=0,2 do local ang=i*math.pi/3; G.line(x-math.cos(ang)*s*.75,y-math.sin(ang)*s*.75,x+math.cos(ang)*s*.75,y+math.sin(ang)*s*.75) end
  elseif kind=="dynamite" then
    color(c,a); G.rectangle("fill",x-s*.3,y-s*.4,s*.6,s*1.05,s*.1)
    color(C.gold,a); G.line(x,y-s*.4,x+s*.25,y-s*.75); star(x+s*.3,y-s*.8,s*.25,C.gold,a)
  elseif kind=="heart" then heart(x,y-s*.15,s*.6,c,a) end
end
local function background(g,w)
  local h=800
  if not shapes.sky then
    local top,mid,low={.04,.06,.17},{.13,.11,.31},{.36,.20,.42}
    local v={}
    for _,band in ipairs({{0,top},{.55,mid},{1,low}}) do
      local y,c=band[1],band[2]
      v[#v+1]={0,y,0,0,c[1],c[2],c[3],1}; v[#v+1]={1,y,0,0,c[1],c[2],c[3],1}
    end
    shapes.sky=G.newMesh(v,"strip","static")
  end
  G.setColor(1,1,1); G.draw(shapes.sky,0,0,0,w,h)
  for i=1,60 do
    local x=(i*211)%w; local y=(i*97)%430
    color(C.ink,.22+.18*math.sin(g.time*1.3+i*1.7)); G.circle("fill",x,y,1+(i%3)*.5)
  end
  -- A big moon and slow, far bubbles of light.
  glow(w*.78,190,250,{.95,.82,.95},.22); color({.97,.91,.92},.95); G.circle("fill",w*.78,190,58)
  color({.86,.78,.86},.5); G.circle("fill",w*.78-18,178,11); G.circle("fill",w*.78+20,208,15); G.circle("fill",w*.78+12,166,7)
  for i=1,12 do
    local x=(i*397+g.time*(8+i%5*3))%(w+300)-150; local y=80+(i*173)%520
    glow(x,y,80+(i*37)%90,sizes[i%4+1],.10)
  end
  -- Three rows of hills, darker towards the front.
  for k=1,3 do
    local c=({{.24,.15,.36},{.16,.12,.30},{.09,.10,.23}})[k]
    local base,height=560+k*52,90-k*14
    color(c)
    local last
    for x=0,w+24,24 do
      local y=base-height*(.5+.5*math.sin(x*.0052*(1+k*.35)+k*2.1))-18*math.sin(x*.017+k)
      if last then G.polygon("fill",x-24,last,x,y,x,g.floor,x-24,g.floor) end
      last=y
    end
  end
end
local function hud(g,w)
  -- Time bar along the very top edge.
  local t=math.max(0,g.clock/B.seconds(g))
  color(C.ink,.08); G.rectangle("fill",0,0,w,6)
  color(t<.2 and C.coral or C.mint,.85); G.rectangle("fill",0,0,w*t,6)
  local healed=g.healed and g.time-g.healed.at<.9 and g.healed
  for i=1,g.settings.hearts do
    local hx,full=34+(i-1)*34,i<=g.hearts
    if healed and healed.slot==i then
      -- A restored heart swells once and sends out a soft ring.
      local t=(g.time-healed.at)/.9
      G.setLineWidth(2); color(C.coral,(1-t)*.6); G.circle("line",hx,36,12+t*22)
      heart(hx,38,11*(1+.45*math.sin(math.min(1,t*1.6)*math.pi)),C.coral,.95)
    else
      heart(hx,38,11,full and C.coral or C.ink,full and .95 or .14)
    end
  end
  local gap=math.min(24,(w*.4)/math.max(1,g.settings.waves))
  local dot=math.min(7,gap*.32)
  for i=1,g.settings.waves do
    local x=w-30-(g.settings.waves-i)*gap
    color(C.gold,i<=g.wave and .95 or .16)
    if i==g.wave then G.setLineWidth(math.max(2,dot*.4)); G.circle("line",x,36,dot+1) else G.circle("fill",x,36,dot) end
  end
end
local function bubble(b,frozen)
  local c=frozen and C.ice or sizes[b.size]
  if not shapes.soap then
    -- Clear in the middle, colour gathering towards the rim.
    local v={}
    local rings={{0,.10},{.55,.16},{.82,.36},{.96,.80},{1,.95}}
    for k=2,#rings do
      local a,z=rings[k-1],rings[k]
      for i=0,47 do
        local p,q=i/48*math.pi*2,(i+1)/48*math.pi*2
        local function at(ring,ang) return {math.cos(ang)*ring[1],math.sin(ang)*ring[1],0,0,1,1,1,ring[2]} end
        for _,vertex in ipairs({at(a,p),at(z,p),at(z,q),at(a,p),at(z,q),at(a,q)}) do v[#v+1]=vertex end
      end
    end
    shapes.soap=G.newMesh(v,"triangles","static")
  end
  -- A little wobble, as if it were really made of soap.
  local wob=frozen and 0 or math.sin(b.x*.02+b.y*.013)*.035
  glow(b.x,b.y,b.r*1.45,c,.16)
  color(c,1); G.draw(shapes.soap,b.x,b.y,0,b.r*(1+wob),b.r*(1-wob))
  G.setLineWidth(math.max(2,b.r*.07)); color({1,1,1},.75)
  G.arc("line","open",b.x,b.y,b.r*.76,math.pi*1.08,math.pi*1.42)
  color({1,1,1},.85); G.circle("fill",b.x+b.r*.12,b.y-b.r*.74,math.max(1.5,b.r*.045))
  G.setLineWidth(math.max(1.5,b.r*.04)); color({1,1,1},.28)
  G.arc("line","open",b.x,b.y,b.r*.78,math.pi*.15,math.pi*.4)
end
-- Each player's harpoon is drawn in their own colour; a ghost rope glows.
-- `thin` runs from 1 to 0 while a spent rope shrinks to a thread and fades.
local function rope(g,r,c,thin)
  thin=thin or 1
  local a=(r.ghost and (.75+.25*math.sin(g.time*14+r.x)) * math.min(1,r.life*2) or 1)*thin
  if r.ghost then color(c,a*.18); G.rectangle("fill",r.x-12*thin,r.y,24*thin,g.floor-r.y,10*thin); color(c,a*.3); G.rectangle("fill",r.x-6*thin,r.y,12*thin,g.floor-r.y,6*thin) end
  local half=.5+1.5*thin
  color(c,a); G.rectangle("fill",r.x-half,r.y,half*2,g.floor-r.y,half)
  G.polygon("fill",r.x,r.y-10*thin,r.x-9*thin,r.y+5,r.x+9*thin,r.y+5)
end
local function player(g,p)
  local x,y=p.x,g.floor-27; local c=hex(p)
  if p.out>0 then
    -- Knocked out: a faded face with a ring that fills until they are back.
    color(c,.25); G.circle("fill",x,y,27)
    G.setLineWidth(4); color(c,.9); G.arc("line","open",x,y,33,-math.pi/2,-math.pi/2+math.pi*2*(1-p.out/1.2))
    return
  end
  color(C.ground,.6); G.ellipse("fill",x,g.floor+3,26,6)
  if p.shield then color(icon.shield,.25+.1*math.sin(g.time*6)); G.circle("fill",x,y,40); G.setLineWidth(2); color(icon.shield,.8); G.circle("line",x,y,40) end
  if (p.power.speed or 0)>0 then for i=1,3 do color(C.mint,.25/i); G.circle("fill",x-p.facing*i*12,y,26) end end
  Face.drawFace(p,x,y,27,{outline=p.color or string.format("#%02x%02x%02x",c[1]*255,c[2]*255,c[3]*255),facing=p.facing})
  if p.invuln>0 and not p.shield then
    -- Just back in: a soft protective bubble that thins out as it wears off.
    local a=math.min(1,p.invuln)
    color(C.ink,.08*a); G.circle("fill",x,y,37)
    G.setLineWidth(2); color(C.ink,.45*a); G.circle("line",x,y,37)
    color(C.ink,.6*a); G.circle("fill",x-14,y-20,3)
  end
  -- Active timed powers float above the head with a shrinking bar.
  local list={}; for _,k in ipairs(B.kinds) do if p.power[k] then list[#list+1]=k end end
  for i,k in ipairs(list) do
    local ix=x+(i-(#list+1)/2)*30; local left=p.power[k]/B.duration[k]
    local a=left<.25 and .35+2.6*left or 1
    V.glyph(k,ix,y-56,11,a)
    color(icon[k],.85); G.rectangle("fill",ix-11,y-40,22*left,3)
  end
end
function V.draw(g)
  G=love.graphics
  local w=g.width
  background(g,w)
  local frozen=g.freeze>0
  for _,r in ipairs(B.obstacles(g)) do
    -- Floating ledge: warm top, darker underside.
    color({.05,.05,.12},.45); G.rectangle("fill",r.x+3,r.y+6,r.w-6,r.h+4,9)
    color({.62,.38,.30}); G.rectangle("fill",r.x,r.y,r.w,r.h,8)
    color(C.gold); G.rectangle("fill",r.x,r.y,r.w,r.h*.5,6)
    color({1,1,1},.35); G.rectangle("fill",r.x+8,r.y+2,r.w-16,2,1)
  end
  color(C.ground); G.rectangle("fill",0,g.floor,w,800-g.floor)
  color({.16,.42,.42}); G.rectangle("fill",0,g.floor,w,10)
  color(C.mint,.95); G.rectangle("fill",0,g.floor,w,4)
  for i=0,math.floor(w/26) do
    local x=i*26+(i*7)%11; local lean=math.sin(g.time*1.4+i)*2
    color(C.mint,.75); G.polygon("fill",x,g.floor+2,x+6,g.floor+2,x+3+lean,g.floor-7-(i*5)%6)
  end
  local colors={}; for _,p in ipairs(g.players) do colors[p.slot]=hex(p) end
  for _,r in ipairs(g.ropes) do rope(g,r,colors[r.slot] or C.gold) end
  for _,r in ipairs(g.spent or {}) do rope(g,r,colors[r.slot] or C.gold,1-r.t/B.SPENT) end
  for _,f in ipairs(g.bursts) do
    local t=f.t/.6
    if f.kind then color(icon[f.kind],1-t); G.setLineWidth(3); G.circle("line",f.x,f.y,f.r*(1+t*1.5))
    else
      -- A real bubble's skin tears into a ring of droplets: the rim breaks
      -- into dashes that drift outward, shrink to dots and fall away.
      local c=sizes[f.size]; local n=math.floor(f.r*.55)+6
      local radius=f.r*(1+t*.45); local dash=(1-t)^1.5*math.pi/n*1.3
      G.setLineWidth(3*(1-t)+1)
      for i=0,n-1 do
        local ang=i*2*math.pi/n+f.size*.7
        local fall=t*t*60
        color(c,(1-t)*.95)
        if dash>.02 then
          G.arc("line","open",f.x,f.y+fall,radius,ang-dash/2,ang+dash/2,4)
        else
          G.circle("fill",f.x+math.cos(ang)*radius,f.y+fall+math.sin(ang)*radius,1.5)
        end
      end
    end
  end
  for _,b in ipairs(g.bubbles) do bubble(b,frozen) end
  if frozen then color(C.ice,.06+.04*math.sin(g.time*5)); G.rectangle("fill",0,0,w,g.floor) end
  for _,k in ipairs(g.pickups) do
    do
      local bob=math.sin(g.time*5+k.x)*3
      local a=math.min(1,k.life/1.5); local r=18*(.6+.4*a)
      color(icon[k.kind],.18*a); G.circle("fill",k.x,k.y+bob,r)
      G.setLineWidth(2); color(icon[k.kind],.9*a); G.circle("line",k.x,k.y+bob,r)
      V.glyph(k.kind,k.x,k.y+bob,12*(.6+.4*a),a)
    end
  end
  for _,p in ipairs(g.players) do player(g,p) end
  hud(g,w)
  if g.phase=="ready" then
    -- Wave intro: the wave dot pulses in the middle of the screen.
    local t=1-g.timer/1.5
    for i=1,g.wave do color(C.gold,math.sin(t*math.pi)*.9); G.circle("fill",w/2+(i-(g.wave+1)/2)*40,330,12) end
  elseif g.phase=="won" then
    color(C.sky1,.55); G.rectangle("fill",0,0,w,800)
    -- Little stars fly out from behind one big golden one.
    local t=love.timer and love.timer.getTime() or g.time
    glow(w/2,370,330,C.gold,.35)
    for i=1,60 do
      local ang=i*2.4; local d=90+(t*90+i*23)%400
      star(w/2+math.cos(ang)*d,370+math.sin(ang)*d*.75,7+(i%4)*4,sizes[i%4+1],1-(d-90)/400,t*(i%2==0 and 1 or -1)+i)
    end
    local beat=1+.04*math.sin(t*3)
    star(w/2,376,118*beat,{.80,.45,.16},1,math.sin(t*1.5)*.08)
    star(w/2,370,112*beat,C.gold,1,math.sin(t*1.5)*.08)
    glow(w/2-28,338,46,{1,1,1},.55)
    for i=1,g.hearts do heart(w/2+(i-(g.hearts+1)/2)*46,540,17,C.coral,1) end
  elseif g.phase=="lost" then
    color({.14,.03,.10},.6); G.rectangle("fill",0,0,w,800)
    local now=love.timer and love.timer.getTime() or 1
    g.lostAt=g.lostAt or now
    local open=1-(1-math.min(1,(now-g.lostAt)/.5))^3
    glow(w/2,370,280,C.coral,.28)
    broken(w/2,376,108,{.55,.16,.26},1,open); broken(w/2,368,108,C.coral,1,open)
    glow(w/2-60,318,40,{1,1,1},.4)
  end
  if g.flash>0 then color(C.coral,g.flash*.45); G.rectangle("fill",0,0,w,800) end
end
function V.render(g,overlay)
  G=love.graphics
  local w,h=G.getDimensions(); local scale=math.min(w/g.width,h/800)
  G.clear(C.sky1[1],C.sky1[2],C.sky1[3]); G.push()
  G.translate((w-g.width*scale)/2,(h-800*scale)/2); G.scale(scale)
  V.draw(g); if overlay then overlay(G) end; G.pop()
end
return V
