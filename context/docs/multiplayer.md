# Multiplayer

**Decision (Dec 24, 2026): the host runs the game.** Every player plans on a private copy, sends orders, and gets back only what their nation may
know. This replaces the lockstep in `core/net.gd`, where every computer ran the whole game.

## Why

| | Lockstep (before) | Host runs the game (chosen) |
| --- | --- | --- |
| Secrets | Every computer holds every hand and army | A client never receives what it can't see. The host player still could |
| Staying in step | Any difference in arithmetic between Mac and Windows splits the game | One copy counts, so there is nothing to split |
| Reconnecting | Replay every command | Send the current view |
| Traffic | Orders only | About 44 KB a round for each player (measured, packed): nothing for a turn-based game |
| Cost | Little code | Views have to be filtered, and tested for leaks |

- Lockstep pays off with thousands of moving units and little bandwidth, which is an RTS's problem. Its known failure is the desync: Supreme Commander's
  engine hashed the whole state each second and could not recover once it differed ([Forrest Smith](https://www.gamedeveloper.com/design/opinion-synchronous-rts-engines-and-a-tale-of-desyncs)).
- Dominions, the closest relative (secret simultaneous orders), has a host that takes in every player's turn file and makes the new turn ([technical manual](https://www.illwinter.com/dom5/techmanual.html)).
- Old World offers network play, and games that live on a server so players can come and go ([Epic](https://store.epicgames.com/news/old-world-multiplayer-available-now)). Our host-run design can later run on a server without a screen.
- Godot's docs say to treat all client input as untrusted and to let the server decide ([docs](https://docs.godotengine.org/en/4.8/tutorials/networking/high_level_multiplayer.html)).
- Steam's relay hides players' addresses and needs no router setup ([Steamworks](https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay)). One message may be 512 KB and the send buffer is 512 KB by default
  ([types](https://partner.steamgames.com/doc/api/steamnetworkingtypes)), so we cut messages into pieces.

Not found: a developer's own account of how Old World or Slay the Spire 2 keep players in step.

## Parts

| File | What |
| --- | --- |
| `core/net/server.gd` | Owns the real `Match`. Knows nothing of sockets: takes messages from seats, gives messages to seats |
| `core/net/view.gd` | `for_seat(state, pid)`: the state as plain data with everything secret taken out; and back into a `GameState` |
| `core/net/client.gd` | Holds the last view and the planning copy; sends orders; same calls for the screens as `Match` |
| `core/net/wire.gd` | Packing (`var_to_bytes`, never objects), zstd, pieces of 60 KB, size limits, version |
| `core/net/link.gd` | A Godot `MultiplayerPeer`: ENet today, Steam later, and a loopback for solo tests |

The host's own player goes through the same client and view, so there is one path to test.

## A round

1. The host starts the round and sends each seat its **view**: `{round, view, playback}`.
2. Each client asks for one order at a time. The host does it on that seat's planning copy and sends the view back, so the host's own record is the draft, and a card drawn or a spy's result can't be peeked at and taken back.
   Marches, sailings, missions and priorities also show at once on the client; the rest waits one trip there and back.
3. **Offers, answers and choices** happen at once: the client asks, the host does it on the real state, and sends fresh views to those concerned.
   Every planning copy is then made again with its own orders on top; the player is told if one no longer works.
4. **Seal** sends the final orders. A player may unseal until the last seat has sealed.
5. When all are in, or the timer ends (unsealed orders count), the host resolves its own record of the orders, saves, and sends new views.

## What a client never gets

Other nations' hands, decks and discards, stores (unless a fresh Dossier shows them), objectives, plans, priorities, pending choices and CPU memory; armies and fleets out of sight; people, developments and
projects on land out of sight; secret treaties and offers between others; relics, circles and wonders not found; private events and log lines; the playback of what they could not see; and the **seed**. Every roll is a hash of
`world_seed`, so a client that had it could work out battles and spying beforehand: rolls use `s.secret_seed`, which stays with the host, while the map and one's own forecasts use `world_seed`.
Own draws: the client gets its own hand and what is in its deck, sorted, but not the order.

`view.gd` lists what is sent. A new variable of `GameState` or `PlayerState` must be put in one of its lists, or the test fails. A rival's units in sight are counted, not named: they arrive as "Levy", and the odds use
`unseen_power` a unit, as they do offline. Still visible to all: who owns what land, roads and rail, estate favour, laws other than Watch, Renown, score, relics.

## Staying up

- **Hello:** version, a hash of the content files, name, and a token kept in `user://`. A mismatch is refused with a plain reason.
- **Dropping out:** the seat is kept, the others see who is missing, and the drafts count. The host may wait or let the computer play the seat. Coming back with the token gives the seat and a full view.
- **Saving:** the host saves the whole real state after each round, so a table can be taken up again another day.
- **Computers:** they plan on worker threads from the deal on (`core/plan_ahead.gd`), so that sealing doesn't wait for them. An offer, answer or choice that changes the real game starts their plans again.
- **Round timer:** off, 2, 4, 8 minutes or a day; the host can pause.
- **Host leaves:** the game stops, and is resumed from the save. Handing over to another host would hand over all secrets, so it isn't offered.
- **Guards:** seat checked for each message, sizes and rates limited, `server_relay` off, no object decoding, every argument checked by the rules.

## Stages

- [x] 1. Server, view, client, wire; tests in one process, with a search for leaks (Dec 24)
- [x] 2. ENet between processes; dropping out and coming back; saves; timer (Dec 24)
- [x] 3. Lobby, who has sealed, waiting, reconnecting on screen (Dec 24)
- [ ] 4. Steam: GodotSteam's own `SteamMultiplayerPeer` (`host_with_lobby`, `connect_to_lobby`), invites, builds for Windows and Mac. Needs the user's Steamworks app id.
  GodotSteam's editor builds are made for Godot 4.8; for its plug-in (GDExtension) check 4.8 support first ([blog](https://godotsteam.com/blog/2026/12/13/godot-48-and-godotsteam-5/))
- [ ] 5. A server without a screen, for games over days

## On screen (stage 3)

- `ui/lobby.gd`: host, join or resume; the table and its seats. World options are shared with the solo setup (`ui/world_options.gd`).
- `ui/online_bar.gd`: in the game, who has sealed or is missing, the clocks, the host's menu, notices, the lost-line and host-gone covers, and asking before leaving.
- An order that waits for the host shows as pending at once and can't be sent twice; a refused card goes back to the hand with the reason.
- A resumed table matches seats by the kept token, else by name (the host sees who sat down before pressing Start).
- A march is planned by what the player sees: hidden armies neither block it nor enter the odds; the round's resolution deals with meeting them.
