# 🎆🐱 VIve la Fête

*Fireworks over Leonida.*

![VIve la Fête in game](https://raw.githubusercontent.com/Schrubbdiwupp/VIve-la-Fete/main/media/screenshot-1.webp)

**A fireworks show for [VI:MP](https://vimp.app) servers (GTA VI multiplayer).**
An admin types `/fireworks`, and the sky above them fills with rockets: rising trails, coloured flashes that light up
the street, sparks flying apart, crackling strobes, drooping willows – and now and then a **heart** or a **cat**.
Every player nearby sees the same show, and hears it.

Made for New Year's Eve, good for every party.

## Commands

| Command | Who | What |
|---|---|---|
| `/fireworks` | admins | Opens the **menu**: length (1 minute to 1 hour), pace (calm / normal / wild), which rockets. |
| `/fireworks <minutes> [pace]` | admins | A show above you at once: `/fireworks 10`, `/fireworks 30 wild`, `/fireworks 90s`. |
| `/fireworksstop` | admins | Stops a running show for everyone. |
| `/fireworkstest [kind]` | admins | One rocket above you, only you see it. No kind: a random one. In the menu: right-click a rocket. |
| `/fireworkstest <number> [scale]` | admins | Only an explosion of that type 40 m above you – for trying things out. |

The finale (the last 8 seconds) fires as much as allowed. A player who joins or comes near during a show comes in
where it is – also in the middle of an hour-long one.

## The rockets

| Kind | Looks like |
|---|---|
| `peony` | the classic ball of sparks |
| `chrysanthemum` | a bigger, flatter ball, 16 sparks |
| `ring` | a flat, slightly tilted ring |
| `willow` | long sparks that hang and droop slowly |
| `palm` | a few thick burning arms bending down |
| `crossette` | sparks that burst a second time |
| `strobe` | crackling stars that blink white |
| `heart` | a heart ❤️ |
| `cat` | a cat's head with ears 🐱 |

Hearts and cats always face the camera of whoever watches. How often each kind comes is set in `Config.Kinds`.

## Install

**From the VI:MP launcher / [resources.vimp.app](https://resources.vimp.app):** install it, done.

**By hand:**

1. Copy the folder `vive` into your server's `resources`.
2. Add to `server.cfg`:
   ```cfg
   ensure vive
   ```
3. Restart the server.

Who may start a show: anyone with the ACE `command.announce` (VI:MP's default admins have it). Change it with
`Config.Permission`.

## Settings (`config.lua`)

| Key | Default | Meaning |
|---|---|---|
| `Config.Permission` | `command.announce` | ACE object for the commands |
| `Config.DefaultSeconds` / `MaxSeconds` | `300` / `3600` | Length of a show (5 minutes / at most 1 hour) |
| `Config.MenuMinutes` | `1, 5, 10, 15, 30, 60` | Quick buttons in the menu |
| `Config.Language` | `auto` | Menu language: `auto` (German for a German game, else English), `de`, `en` |
| `Config.Spread` | `35.0` | Metres sideways around the admin |
| `Config.MinHeight` / `MaxHeight` | `45.0` / `85.0` | Burst height above the ground |
| `Config.MaxPerSecond` | `6` | Rockets per second at most (VI:MP drops more than 8 explosions a second from one player) |
| `Config.Kinds` | all nine | How often each kind comes (`0` = never) |
| `Config.Colours` | red, blue, green, gold, pink, white | Colours of the flashes and sparks |
| `Config.Effects` | game effects | Which of the game's particle effects draw trail, sparks and flash |
| `Config.FlashIntensity` / `FlashRange` | `300` / `70` | The coloured light at each burst |
| `Config.ViewDistance` | `800.0` | Players further away don't draw the show |
| `Config.ExplosionType` | `21` | The bang: the game's `EXP_TAG_FIREWORK` |

## How it works (good to know)

- **GTA VI's firework explosion makes the sound, but shows nothing.** So the rockets are built from the game's own
  particle effects (a flare that rises, sparklers flying apart, an air burst, coloured light).
- **Particle effects are not synced by VI:MP.** The server sends the show to everyone; each game within
  `ViewDistance` draws it itself from the same random seed, so all see the same rockets in the same places. Only the
  admin's game makes the bang, and VI:MP passes it on to the players around.
- Anything the game build cannot do is reported in the server log (`[vive] <player> reports: …`).
- Tested on VI:MP **0.3.8-beta.1**.

## Credits

Made by **Schrubbdiwupp & TARS** 🐾 – a human and his artificial personality, part of the Klappkatz family.
The particle effect names come from the research of [Kerosene](https://github.com/ACDevkit/Kerosene) (MIT),
the firework explosion type from DurtyFree's GTA VI data dumps – see [THIRD_PARTY.md](THIRD_PARTY.md).
MIT licensed: use it, change it, ship it – just keep the names in.

---

### Kurz auf Deutsch

Feuerwerk für VI:MP: `/fireworks` öffnet ein Menü (Dauer 1 Minute bis 1 Stunde, Tempo ruhig/normal/wild, welche Raketen),
`/fireworks 10` startet sofort 10 Minuten. Alle in der Nähe sehen und hören die Show, auch wer später dazukommt.
Neun Raketen-Sorten (Kugel, Chrysantheme, Ring, Trauerweide, Palme, Crossette, Strobo, Herz, Katze),
`/fireworkstest [Sorte]` zündet eine einzelne, `/fireworksstop` beendet die Show.
Einbau: Ordner `vive` nach `resources`, in die `server.cfg` `ensure vive`. Recht: `command.announce`.

*Schrubbdiwupp & TARS – Miau!* 🐾
