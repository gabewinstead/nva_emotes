# nva_emotes

A free FiveM emote menu built in Lua and rendered with `nva_lib`. Emotes, dances, prop emotes, shared two-player animations, walk styles and facial expressions in one standalone, keyboard-only menu.

**Requires NVA Lib - UI Library**, available free on our store.

<table>
  <tr>
    <td>
      <img src="https://nva-studio.store/emotemenu.png" alt="nva_emotes Preview" width="260" />
    </td>
    <td valign="middle">
      <a href="https://nva-studio.store/">
        <img src="https://nva-studio.store/button-nva-studio-store.png" alt="NVA Studio Store" width="220" />
      </a>
      <br /><br />
      <a href="https://discord.gg/RpmfNkMaTZ">
        <img src="https://nva-studio.store/button-nva-studio-discord.png" alt="NVA Studio Discord" width="220" />
      </a>
    </td>
  </tr>
</table>

## Features

- **660 emotes and scenarios**, sorted into Emotes, Dances and Props.
- **21 shared emotes** sent to the closest player, who accepts or declines.
- **150 walk styles and 61 facial expressions**, saved between sessions.
- **Favorites and search.** Enter plays an emote, Right arrow favorites it, Left arrow removes it.
- **Hands up on one key.** Press `X` to raise your hands while still able to walk, and again to lower them. `X` also cancels the current emote.
- **Game build aware.** The menu hides animations that your game build doesn't have.
- **Custom emotes.** Add your own `.ycd` files, or paste in RPEmotes / DPEmotes style entries.

## Install

1. Put `nva_lib` and `nva_emotes` in your server's `resources` folder.
2. Add to `server.cfg`, in this order:

```cfg
ensure nva_lib
ensure nva_emotes
```

## Controls and commands

| Key or command | Action |
|---|---|
| `F3`, `/emotemenu`, `/emotes` | Open the menu |
| `X`, `/handsup` | Hands up, or cancel the current emote |
| `/hu` | Toggle hands up |
| `/e [name]` | Play an emote, e.g. `/e dance` |
| `/ec`, `/emotecancel` | Cancel the emote |
| `/walk [name]` | Set a walk style |
| `/mood [name]` | Set a facial expression |
| `Y` / `N` | Accept or decline a shared emote |

Keys can be rebound in `GTA Settings > Key Bindings > FiveM` (except `Y` / `N`).

## Configuration

Edit `config.lua` to change the menu side, default keys, command names, weapon holstering, vehicle use, shared emote distance and timeout, and whether walks and expressions are saved.

## Custom emotes

Add entries to `data/custom_emotes.lua`. Put any `.ycd` files in a `stream/` folder.

## Exports (client)

```lua
exports.nva_emotes:PlayEmote('dance')
exports.nva_emotes:CancelEmote()
exports.nva_emotes:ToggleHandsUp()
exports.nva_emotes:IsPlayingEmote()
```

## Credits and license

Licensed under **GPL-3.0** (see `LICENSE`).

`data/dpemotes.lua` is converted from [dpemotes](https://github.com/andristum/dpemotes) by andristum, also GPL-3.0. Changes made in December 2026: converted to the nva_emotes format, duplicate and unavailable entries removed, and particle effects not carried over.

### NVA Studio name and logo

The GPL-3.0 covers the code, not the NVA Studio brand. If you share a changed version, give it your own name and
don't use "NVA Studio", "Next Visionary Arts", the NVA logo or the NVA Studio store images for it, or suggest that
NVA Studio made or supports it. Keep the original credits, as the GPL requires.

## Links

- **Store:** [nva-studio.store/products/emote-menu](https://nva-studio.store/products/emote-menu)
- **Docs:** [nva-studio.store/docs/emotes](https://nva-studio.store/docs/emotes)
- **Support:** [Discord](https://discord.gg/RpmfNkMaTZ)
