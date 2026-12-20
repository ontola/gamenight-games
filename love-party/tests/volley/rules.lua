return function()
  local S=require("games.volley.sim")
  local g=S.new({variety=true,seats={}})
  for i=1,#S.rules*2+1 do
    assert(g.rule==S.rules[(i-1)%#S.rules+1])
    assert(#g.balls==(g.rule=="double" and 2 or 1))
    S.serve(g,1)
  end
  g=S.new({rule="double",seats={}}); g.phase="play"
  g.balls[2].x,g.balls[2].y=1100,680
  S.step(g,{},1/120); assert(g.score[1]==1 and g.phase=="point","second ball scores")
  g=S.new({rule="double",seats={}}); g.phase="play"
  for _,b in ipairs(g.balls) do b.y=680 end
  S.step(g,{},1/120); assert(g.score[1]+g.score[2]==1,"one point per rally")
  g=S.new({rule="lava",seats={}}); g.phase="play"; g.ball.x,g.ball.y=250,680
  S.step(g,{},1/120); assert(g.ball.vy<0 and g.score[1]+g.score[2]==0 and g.phase=="play")
  g.ball.x,g.ball.y=100,680; S.step(g,{},1/120); assert(g.score[2]==1,"ordinary floor still scores")
  local moon=S.new({rule="moon",seats={{slot=1}}}); local normal=S.new({seats={{slot=1}}})
  moon.phase,normal.phase="play","play"
  for _=1,25 do S.step(moon,{[1]={jump=true}},1/120); S.step(normal,{[1]={jump=true}},1/120) end
  assert(moon.players[1].y<normal.players[1].y and moon.ball.y<normal.ball.y)
  g=S.new({rule="speed",seats={}}); assert(g.ball.r==14)
  g=S.new({seats={{slot=1}}}); for _=1,30 do S.step(g,{[1]={move=1}},1/120) end
  assert(g.players[1].vx==650,"increased movement speed")
  assert(S.hazard(290) and S.hazard(990))
  assert(not S.hazard(220) and not S.hazard(360) and not S.hazard(915) and not S.hazard(1060),"smaller lava patches leave safe floor")
  for _,rule in ipairs(S.rules) do assert(S.ruleNames[rule] and S.ruleHints[rule],"named and explained: "..rule) end
  -- Seeded matches shuffle: every rule once per pass, never twice in a row.
  for seed=1,40 do
    g=S.new({variety=true,seats={},seed=seed}); local last
    for _=1,3 do
      local seen={}
      for _=1,#S.rules do assert(g.rule~=last and not seen[g.rule]); last=g.rule; seen[last]=true; S.serve(g,1) end
    end
  end
  -- Bots know that lava is final: they play rallies, and rarely burn.
  local burnt,hits,rounds=0,0,0
  g=S.new({rule="lava",target=999,seats={{slot=1,bot=true},{slot=2,bot=true},{slot=3,bot=true},{slot=4,bot=true}}})
  for _=1,120*180 do
    S.step(g,{},1/120)
    for _,e in ipairs(g.events) do
      if e.kind=="lava" then burnt=burnt+1 elseif e.kind=="point" then rounds=rounds+1
      elseif e.kind=="hit" or e.kind=="spike" or e.kind=="smash" then hits=hits+1 end
    end
    g.events={}
  end
  print(("Lava bots: %d burnt, %d hits in %d rounds"):format(burnt,hits,rounds))
  assert(burnt<rounds and hits>rounds*2,"bots respect the lava")
  g=S.new({rule="giant",seats={{slot=1}}}); assert(g.ball.r==48)
  g=S.new({rule="bomb",seats={{slot=1}}}); assert(g.bomb); g.fixedRule="classic"; S.serve(g,1); assert(not g.bomb,"only that round explodes")
  local function slide(rule) local s=S.new({rule=rule,seats={{slot=1}}}); s.phase="play"; s.balls={}
    s.players[1].vx=400; for _=1,40 do S.step(s,{},1/120) end; return s.players[1].vx end
  assert(slide("classic")==0 and slide("ice")>150,"ice is slippery")
  g=S.new({rule="bounce",seats={{slot=1}}}); g.phase="play"; g.balls={}; local top=g.players[1].y
  for _=1,120 do S.step(g,{},1/120); top=math.min(top,g.players[1].y) end
  assert(top<S.floor-S.radius-45,"the trampoline bounces by itself")
  g=S.new({rule="wind",seats={}}); g.phase="play"; g.time=1; for _=1,30 do S.step(g,{},1/120) end; assert(g.ball.vx>30,"wind pushes the ball")
  g=S.new({rule="ghost",seats={}}); assert(S.visible(g,{x=640})==0 and S.visible(g,{x=300})==1)
  g=S.new({rule="pinball",seats={}}); g.phase="play"; g.ball.x,g.ball.y,g.ball.vy=640,160,300
  S.step(g,{},1/30); S.step(g,{},1/30); assert(g.ball.vy<300 and g.ball.vx~=0,"bumpers kick the ball away")
  g=S.new({rule="net",seats={}}); local low,high=999,0
  for i=1,600 do g.time=i/60; low,high=math.min(low,S.netTop(g)),math.max(high,S.netTop(g)) end
  assert(low<380 and high>580 and S.netTop(normal)==S.net,"only this net moves")
  for _,rule in ipairs(S.rules) do
    for _,bomb in ipairs({false,true}) do
      g=S.new({rule=rule,bomb=bomb,target=21,seats={{slot=1,bot=true},{slot=2,bot=true}}})
      for _=1,7200 do
        S.step(g,{},1/120); g.events={}
        for _,b in ipairs(g.balls) do assert(b.x==b.x and b.y==b.y and b.y<800) end
      end
    end
  end
end
