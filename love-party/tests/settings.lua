-- Exercise the same declaration/change path as the host, then check gameplay.
local U=require('shared.util')
local Lifecycle=require('shared.lifecycle')
local games={require('games.blast')}
local function roster() return {{slot=1,name='A',score=0},{slot=2,name='B',score=0}} end
local idle={{x=0,y=0},{x=0,y=0}}
local function defaults(game) for _,spec in ipairs(game.settings) do assert(game.setting(spec.key,spec.default)) end end
for _,game in ipairs(games) do
 assert(#game.settings>0,game.id..' must expose settings')
 local sent={}
 local bridge=Lifecycle.new({send=function(_,m) sent[#sent+1]=m end},{hide=function()end,settings=game.settings,setting=game.setting},game.id)
 bridge:receive({type='welcome',protocol_version=1})
 assert(sent[1].type=='declare_settings' and sent[1].settings==game.settings)
 assert(not game.setting('unknown',true))
 for _,spec in ipairs(game.settings) do
  local old=game.preferences()
  local changed=spec.kind=='toggle' and not spec.default or spec.kind=='choice' and spec.options[#spec.options] or spec.max
  if spec.kind=='toggle' then changed=not spec.default end
  bridge:receive({type='setting_changed',key=spec.key,value=changed})
  assert(game.preferences()[spec.key]==changed,game.id..':'..spec.key)
  assert(old[spec.key]==spec.default,'preferences must be a snapshot')
  assert(not game.setting(spec.key,{}))
  if spec.kind=='number' then
   for _,bad in ipairs({spec.min-1,spec.max+1,spec.min+.5,math.huge,'2'}) do assert(not game.setting(spec.key,bad)) end
   assert(not game.setting(spec.key,0/0))
  elseif spec.kind=='choice' then assert(not game.setting(spec.key,'not-an-option'))
  else assert(not game.setting(spec.key,1)) end
  assert(game.preferences()[spec.key]==changed,'invalid change must preserve last accepted value')
  assert(game.setting(spec.key,spec.default))
 end
 print('PASS settings declaration, routing and validation: '..game.id)
end
local blast=games[1]
blast.setting('pickups',0);blast.setting('fuse','1.0 s')
local bombs=blast.new(roster(),U.rng(1))
assert(next(bombs.drops)==nil)
blast.placeBomb(bombs,bombs.players[1]);assert(bombs.bombs[1].fuse==1)
blast.setting('fuse','4.0 s');assert(bombs.bombs[1].fuse==1)
local function crates(density)
 blast.setting('crates',density)
 local count=0
 for seed=1,20 do local tiles=blast.generate(U.rng(seed));for _,tile in pairs(tiles) do if tile=='crate' then count=count+1 end end end
 return count
end
assert(crates(85)>crates(20));defaults(blast)
print('PASS settings affect gameplay and respect round boundaries')

local output=os.getenv('GNLOVE_SETTINGS_OUTPUT')
if output then
 local result={};for _,game in ipairs(games) do result[game.id]=game.settings end
 local file=assert(io.open(output,'w'));file:write(require('vendor.json').encode(result));file:close()
end
