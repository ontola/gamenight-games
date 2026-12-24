# Splitscreen Club LÖVE Party Pack

Four local multiplayer games sharing one Splitscreen Club integration. MIT licensed.
No assets or accounts to download, no internet connection during play.
Requires LÖVE 11.5; Splitscreen Club downloads this shared runtime separately.

| Game | Goal | Controls |
| --- | --- | --- |
| Neon Trails | Survive the trails; last rider earns +3, then everyone respawns | Turn; no reversing |
| Blast Party | Destroy crates, collect powers and be the last alive | Move, A to place a bomb, B to detonate remote bombs |
| Volley Trouble | Win volleyball rounds across four courts, with rotating rules | Move, A/LB jump, X/RB/RT smash, right stick aim |
| Bubble Buddies | Clear bubbles cooperatively and grab power-ups | Move, A fire |

Games own their round rules and score screens. Rounds repeat automatically after
results; only an explicit game switch ends the host session. Back/Select pauses
and opens the lobby. All four games use the same lifecycle, controller ownership,
prewarming, focus and continuous-play implementation. Volley Trouble adds its
own simulation, full-screen renderer, sounds and live setting declarations.

## Play

Run `love love-party` from the repository. Choose a game with 1–4 or
the controller D-pad, Enter/A to start, F2 to choose 2–4 players.
A packaged `.love` file opens its game directly. Escape/Back returns to the
standalone menu; rounds otherwise restart automatically.

Controllers use the left stick or D-pad and A. Keyboard seats:

1. WASD + Space
2. Arrows + Right Ctrl
3. IJKL + U
4. TFGH + R

Managed games match opaque host controller IDs to seats and consume host input.
They do not map SDL enumeration to seat order. Standalone mode uses local devices.
Unplugging a device must preserve ownership of the others; verify this with
physical controllers as well as synthetic input tests.
Games support local controllers and shared keyboard input; declared AI
seats use bots.

A game can give each player a screen on their phone. Put the page in a
folder of the game and set `phone` on the mode:

```lua
M.phone = {
	folder = "games/cards_phone",            -- copied to the save directory
	message = function(state, player, data, send)
		-- a tap from `player`; answer with send(view, player)
	end,
	presence = function(state, player, connected, send)
		if connected then send(view_for(state, player), player) end
	end,
}
```

The runner declares the page (`shared/phone.lua` copies it out of the
`.love` file and warns when it would not fit a hosted room) and routes
messages. See the Splitscreen Club docs page "Phone screens".

## Splitscreen Club

`GAMENIGHT=1` enables the shared adapter. It reads `GAMENIGHT_ADDR`,
`GAMENIGHT_GAME_ID` and `GAMENIGHT_TOKEN`; authenticates; prepares hidden;
reports ready; shows fullscreen on Start; freezes and hides on Pause;
resumes; reports round completion; and disposes without leaving a window.
Back/Escape requests the lobby. Daemon disconnection exits the game.

Use each game's ID in the table's source module or generated shelf.

## Build

Run packaging and integration commands below from the sibling Splitscreen Club host checkout, with `GAMENIGHT_GAMES_DIR` pointing to this game repository. The scripts live in the host repository.

```sh
python scripts/package-love-party.py --output dist/party --love /path/to/love
```

Produces four deterministic `.love` files, checksums, a collection ZIP and
an optional `shelf.json` with absolute local paths. Merge those shelf entries
with your lobby entry when configuring `GAMENIGHT_LIBRARY`. The build never
changes the Windows installer's contents or assumes an unpublished download URL.

For a release, pass `--base-url https://your-host/immutable-release` to also
generate Windows catalogue entries. Publish the `.love` files at that URL,
then add the generated entries to the starter catalogue. The shared LÖVE
runtime is reused, not included seven times.

## Develop and test

Pure simulation lives in `games/`; `shared/` owns rendering, devices and the
Splitscreen Club lifecycle. Copy a game module to add another game, then register it
in `main.lua` and the packaging script. Keep simulation free of LÖVE APIs.

```sh
python scripts/test-love-simulation.py
GNLOVE_DEMO=1 GNLOVE_GAME=neon-trails love love-party
```

`GNLOVE_MATCH_SECONDS` and `GNLOVE_SEED` support reproducible tests. Native
Windows CI runs simulation tests and Splitscreen Club certification for every archive.
Physical controller/focus testing is still needed before calling these stable.

Transport/window helpers derive from Polle Pas's MIT-licensed Pinpals
Splitscreen Club integration. Its license is retained in `vendor/PINPALS-LICENSE`.
`vendor/json.lua` is rxi's MIT JSON library and retains its license header.
All other game code and geometric artwork are original Splitscreen Club contributions.

## Blast Party

A Bomberman-inspired arena game with original artwork. Each round generates a
new symmetric 19×11 arena, with destroyable crates and safe spawn exits. Fixed
walls never divide the arena into inaccessible regions. Some pillars are absent,
creating different lanes and open spaces. Five visible prizes invite an early
scramble; further power-ups drop from crates.

- **Remote (R):** new bombs wait for B rather than a timer. B detonates all your
  remote bombs. Enemy explosions can still set them off. If their owner is
  eliminated, they arm a normal fuse.
- **Kick (K):** walk into a bomb to kick it. It slides until it hits terrain,
  another bomb or a player, preserving its owner and remaining fuse.
- **Diagonal (X):** four diagonal rays instead of the ordinary cross.
- **Beam (I):** two long rays along the direction you faced when placing it.
- **Star (*):** eight rays, cardinal and diagonal.
- **Range (+), capacity (2), speed (S):** increase blast reach, simultaneous
  bombs or movement speed, with caps. Cross (C) restores the classic shape.

Upgrades apply to newly placed bombs. Bomb markings show the explosion shape;
cyan antennas mark remote bombs. Bomb shapes, boots and remote antennas show your equipped powers.
Walls stop every ray. Crates absorb a ray and reveal loot; other bombs chain.
Flames are briefly dangerous, so wait for the fire to clear before grabbing loot.

Normal fuses last 2.3 seconds. Placement and detonation trigger once per press.
The last survivor earns +3, knocking someone out gives +1, elimination costs -1.
Everyone returns for the next arena after a short pause; upgrades reset and
scores persist until the match ends. Shared match ties remain shared victories.

Keyboard secondary buttons: P1 Left Shift, P2 Right Shift, P3 O, P4 Y.
Use the normal action keys for placement (Space, Right Ctrl, U, R).
There is no friendly-fire immunity; your own explosions are dangerous too.

The tests cover 120 seeded arenas, blast shapes, walls/crates, chain reactions,
remote ownership, kicking, press edges, upgrades and round resets. Bot soak tests
exercise all four games with 2, 3 and 4 players.

## Presentation

During play, games show a compact player/score/timer row and the arena. Titles,
taglines, control bars and power-up legends stay off the playfield. The standalone
selection screen shows the selected game's controls; full keyboard bindings and
power-up details are documented above. Other arenas enlarge without changing simulation
coordinates or stretching their shapes.

Neon Siege and Stack Together are Warp games now, in ontola/warp-game-engine. Bumper Royale has been retired after playtesting. Its source remains in version control for reference, but it is excluded from the playable collection and release packages. Ricochet Club, Paint Rush, Meteor Dash and Anticonception were removed entirely.

## Executable integration observations

`python scripts/test-love-integration.py --love /path/to/love --pack dist/party --output dist/observations`
launches two real packaged processes per game. It checks silent hidden preparation,
frozen simulation on pause, switching/resuming/disposal, reversed controller ordinals,
and separately names, outfit/skin colours, and drawn faces. Profile data must both
reach the simulation and appear in actual rendering calls to pass.

The controller fixture is synthetic: physical Windows/Linux/macOS device enumeration
still needs hardware testing. Visibility is measured, not foreground focus ownership.
Missing renderer support is a failed check, never inferred from accepting protocol fields.
`game-contract.py` imports each result with hashed raw observations into catalog evidence.

## Party settings

All four active modes declare game-specific settings. See [the settings reference](https://splitscreen.club/docs/settings) for keys, ranges and when changes apply. The shared test runner checks declarations, validation and gameplay effects.
