return function()
  local B=require("games.coop.bubbles")
  local seats={{slot=1,name="P1"},{slot=2,name="P2"}}
  local n=0
  local function check(name,f) f(); n=n+1; print("PASS "..name) end
  check("large bubbles split into exactly two smaller bubbles",function()
    local g=B.new(seats); g.phase="play"
    g.bubbles={{size=3,x=600,y=300,r=52,vx=0,vy=0}}
    g.ropes={{slot=1,x=600,y=280,life=1}}
    B.step(g,{},1/120)
    assert(#g.bubbles==2 and g.bubbles[1].size==2 and g.bubbles[2].size==2 and g.popped==1)
  end)
  check("last small bubble clears wave and restores a shared heart",function()
    local g=B.new(seats); g.phase="play"; g.hearts=4
    g.bubbles={{size=1,x=600,y=300,r=18,vx=0,vy=0}}; g.ropes={{slot=1,x=600,y=280,life=1}}
    B.step(g,{},1/120); assert(g.phase=="clear")
    B.step(g,{},1.6); assert(g.wave==2 and g.hearts==5)
  end)
  check("damage shares hearts and respects invulnerability",function()
    local g=B.new(seats); g.phase="play"; local p=g.players[1]; p.invuln=0
    g.bubbles={{size=1,x=p.x,y=B.floor-25,r=18,vx=0,vy=0}}
    B.step(g,{},1/120); assert(g.hearts==5 and p.out>0)
    B.step(g,{},1/120); assert(g.hearts==5)
  end)
  check("timer and fifth wave produce terminal results",function()
    local g=B.new(seats); g.phase="play"; g.clock=.001; B.step(g,{},1/120); assert(g.phase=="lost")
    g=B.new(seats); g.phase="clear"; g.wave=g.settings.waves; g.timer=.001; B.step(g,{},1/120); assert(g.phase=="won")
  end)
  check("multi rope power fires three parallel ropes",function()
    local g=B.new(seats); g.phase="play"; g.bubbles={{size=1,x=40,y=100,r=20,vx=0,vy=0}}
    local p=g.players[1]; p.power.multi=5
    B.step(g,{[1]={fire=true}},1/120); assert(#g.ropes==3)
    B.step(g,{[1]={fire=true}},.3); assert(#g.ropes==3)
  end)
  check("no power makes the next shot wait longer than a plain rope",function()
    local function wait(power)
      local g=B.new(seats); g.phase="play"; g.bubbles={{size=1,x=40,y=100,r=20,vx=0,vy=0}}
      local p=g.players[1]; if power then p.power[power]=30 end
      B.step(g,{[1]={fire=true}},1/120); local first=#g.ropes
      for i=1,600 do B.step(g,{[1]={fire=true}},1/120); if #g.ropes>first then return i end end
      return math.huge
    end
    local plain=wait()
    for _,power in ipairs({"multi","ghost","rapid","speed"}) do assert(wait(power)<=plain,power) end
  end)
  check("ghost rope lingers and pops more than one bubble",function()
    local g=B.new(seats); g.phase="play"
    g.bubbles={{size=1,x=600,y=300,r=20,vx=0,vy=0},{size=1,x=600,y=500,r=20,vx=0,vy=0},{size=1,x=40,y=60,r=20,vx=0,vy=0}}
    g.ropes={{slot=1,x=600,y=200,life=3,ghost=true}}
    B.step(g,{},1/120); assert(g.popped==2 and #g.ropes==1)
    for _=1,120 do B.step(g,{},1/120) end; assert(#g.ropes==1)
  end)
  check("shield absorbs a hit and dynamite splits every bubble",function()
    local g=B.new(seats); g.phase="play"; local p=g.players[1]; p.invuln=0; p.shield=true
    g.bubbles={{size=1,x=p.x,y=B.floor-25,r=20,vx=0,vy=0}}
    B.step(g,{},1/120); assert(g.hearts==6 and not p.shield and p.out==0)
    g=B.new(seats); g.phase="play"; g.settings.powerups=false
    g.bubbles={{size=3,x=300,y=200,r=54,vx=0,vy=0}}
    g.pickups={{kind="dynamite",x=g.players[1].x,y=B.floor-18,vy=0,life=5}}
    B.step(g,{},1/120); assert(#g.bubbles==4)
    for _,b in ipairs(g.bubbles) do assert(b.size==1) end
  end)
  check("the arena follows the screen aspect",function()
    local g=B.new(seats); local x=g.players[2].x
    B.resize(g,1920,1080); assert(math.abs(g.width-800*16/9)<.01 and math.abs(g.players[2].x-x*g.width/1280)<.01)
  end)
  check("restart from the start menu keeps players and applies settings",function()
    local M=require("games.coop")(B); local U=require("shared.util")
    local s=M.new({{slot=1,name="A",id="a"},{slot=2,name="B",id="b"}},U.rng(5))
    s.popped=3; assert(M.setting("hearts",8)); M.restart(s)
    assert(s.popped==0 and s.hearts==8 and s.restarted and s.players[2].id=="b")
    M.setting("hearts",6)
  end)
  check("bubble waves keep getting harder",function()
    local last=0
    for n=1,40 do
      local sizes,pace=B.layout(n); local cost=0
      for _,size in ipairs(sizes) do cost=cost+2^(size-1) end
      assert(cost>=last and pace>=1 and #sizes<=7); last=cost
    end
    local big=B.layout(8); assert(big[1]==4)
    -- The bigger the crew, the more there is to do, and increasingly so.
    local function cost(n,crew) local sum=0; for _,size in ipairs((B.layout(n,crew))) do sum=sum+2^(size-1) end; return sum end
    for n=1,20 do
      assert(cost(n,1)==cost(n,2) and cost(n,3)>cost(n,2) and cost(n,4)>cost(n,3))
      assert(select(2,B.layout(n,4))>=select(2,B.layout(n,2)))
    end
    assert(cost(10,4)-cost(10,2)>cost(3,4)-cost(3,2))
    local g=B.new({{slot=1},{slot=2},{slot=3},{slot=4}}); B.wave(g,5); g.phase="play"
    for _,p in ipairs(g.players) do p.invuln=999 end
    local before=#g.bubbles; for _=1,120*13 do B.step(g,{},1/120) end
    assert(#g.bubbles==before+2,"late visitors join a crew of four")
    for _=1,240 do B.step(g,{},1/120) end
    for _,b in ipairs(g.bubbles) do assert(b.y>0 and not b.entering) end
    g=B.new(seats); B.wave(g,5); g.phase="play"; for _,p in ipairs(g.players) do p.invuln=999 end
    before=#g.bubbles; for _=1,120*13 do B.step(g,{},1/120) end; assert(#g.bubbles==before,"two players keep the old pace")
  end)
  check("CPU crews pop bubbles",function()
    local bots={{slot=1,bot=true},{slot=2,bot=true}}
    local pops=0
    local g=B.new(bots)
    for _=1,14400 do B.step(g,{},1/120); g.events={} end
    pops=g.popped
    print("CPU bubbles:",pops,"wave:",g.wave)
    assert(pops>=8)
  end)
  print(n.." co-op checks passed")
end
