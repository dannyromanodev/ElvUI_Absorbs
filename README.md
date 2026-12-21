# ElvUI Absorbs

Shows absorb shields (Power Word: Shield, Divine Aegis, Sacred Shield, Ice Barrier, Mana Shield, Anti-Magic Shell, Val'anyr, ...) as a bar on **ElvUI unit frames** in **WoW 3.3.5a (Wrath of the Lich King)**.

ElvUI for 3.3.5a can show incoming heals but not shields. This add-on adds the missing shield bar: by default a white bar that uses your ElvUI unit frame texture, so it matches the rest of your frames.

## Features

- Shield bar on player, target, target of target, focus, pet, party, raid, raid-40, tank, assist, arena and boss frames, with an on/off switch for each.
- Three styles:
  - **Auto** (default): the shield sits in the missing-health part of the bar. If the shield is bigger than the missing health, it is pinned to the end of the bar and overlaps the health, so the whole shield stays visible.
  - **After Health**: always after the health and incoming heals, cut off at the end of the bar.
  - **Over Health**: drawn over the health, growing back from where the health ends.
- Works with ElvUI's heal prediction: the shield is drawn after the incoming-heal bars.
- Over-absorb tick: a thin line at the end of the bar when the shield is bigger than the missing health.
- Colour, opacity and texture settings, saved in your ElvUI profile.
- `[absorbs]` text tag for any ElvUI unit frame text.
- Preview mode, to adjust the look without needing someone to shield you.

## Installation

1. Download `ElvUI_Absorbs-vX.Y.Z.zip` from the [Releases](https://github.com/dannyromanodev/ElvUI_Absorbs/releases) page.
2. Extract it into `World of Warcraft\Interface\AddOns\`. You should end up with `Interface\AddOns\ElvUI_Absorbs\ElvUI_Absorbs.toc`.
3. Restart the game and make sure **ElvUI Absorbs** is enabled in the AddOns list on the character screen.

> If you use GitHub's green **Code > Download ZIP** button instead, the folder is called `ElvUI_Absorbs-main`. Rename it to `ElvUI_Absorbs`, or WoW will not load it.

Requires **ElvUI** for 3.3.5a. Written for ElvUI Rebuffed 6.10.

## Usage

Type `/ec` and open **Absorbs** in the left-hand list.

- **Preview**: shows a test shield of 30% max health on every enabled frame. It turns off on reload.
- **Style**, **Shield Color**, **Texture** and **Over-Absorb Tick** change the look.
- **Unit Frames** switches the bar on or off for each frame type.

To show the shield as a number, add `[absorbs]` to any unit frame text. For example, in Health > Text Format: `[health:current] [absorbs]`

## How accurate is it?

The 3.3.5a client does not tell add-ons how big a shield is. The shield amounts are estimated from the combat log by the bundled [AbsorbsMonitor-1.0](Libs/AbsorbsMonitor-1.0) library, using each spell's formula, the caster's stats and talents, and the damage the shield has absorbed so far.

- **Your own shields** are the most accurate.
- **Other players' shields** are exact when the caster also runs an add-on with AbsorbsMonitor (this one or DragonUI). Otherwise they are a close estimate.

To make that work, AbsorbsMonitor shares your spell power and related stats with your party or raid through hidden add-on messages (prefixes `Absorbs_UnitStats` and `Absorbs_Scaling`).

## Credits

- **AbsorbsMonitor-1.0**: Copyright (C) 2010 Philipp Schmidt, with 2026 changes by the [DragonUI](https://github.com/NeticSoul/DragonUI) contributors. GPL-2.0-or-later. It is bundled unchanged.
- DragonUI's unit frame shield layer inspired this add-on.
- [ElvUI](https://github.com/tukui-org/ElvUI) and its 3.3.5a ports. ElvUI is not included in this repository.

## License

GPL-2.0-or-later, see [LICENSE](LICENSE). This add-on bundles the GPL-licensed AbsorbsMonitor library, so the add-on as a whole is distributed under the same license.
