# CharStats

Made for 1.12 and for 1.14 client, showing your and inspected characters extended stats and talents.
Other character stats are only 100% accuired if they also using the addon, and checking others talent is not possible if they not using the addon!

**CharStats window**

<img width="723" height="568" alt="CharStats window" src="https://github.com/user-attachments/assets/e1e30637-25c9-421e-8985-71a2b9b714d2" />

**Detailed Spell School & Crit Tooltips**

<img width="902" height="556" alt="Detailed Spell School & Crit Tooltips" src="https://github.com/user-attachments/assets/b8f282b9-4c29-48cd-8970-030fa7119468" />

**Inspect Talent Trees**

<img width="706" height="560" alt="image" src="https://github.com/user-attachments/assets/5a5e0e97-e611-4f99-a830-ab51f8d6dba5" />

## Installation

1. Click the green **Code** button above and select **Download ZIP**.
2. Extract the zip file.
3. Rename the folder from `CharStats-main` to `CharStats` (remove `-main`!).
4. Move it into your `Interface\AddOns\` folder.
5. On the character selection screen, click **AddOns** in the bottom-left corner and check **Load out of date AddOns**.

## Slash Commands

| Command | Description |
| :--- | :--- |
| `/cs debug` | Print your active buffs and synced buff-enhancing talents (e.g., Improved Blessing of Wisdom, Restorative Totems) to your chat frame |
| `/cs missing` (or `/cs users`, `/cs check`) | Ping party/raid members and list who is missing the addon and who has it (along with their 1.12 or 1.14 client version) |
| `/cs ammo` | Check equipped ammo for all Hunters, Warriors, and Rogues in your party/raid regardless of range and print results locally (highlighting sub-level 55 ammo on level 60 players in red) |
| `/cs ammo say` (or `/cs ammo raid`, `/cs ammo party`) | Same as `/cs ammo`, but publicly announces warnings in party/raid chat if any level 60 player is using low-level ammo |

## Features

- **Extended Character Stats Panel:** Displays detailed General, Melee, Ranged/Wand, Defense, and Spell & Mana stats right next to your character frame, including boss miss chance (+3 levels), total avoidance, and MP5 (while regenerating and while casting).
- **Smart Class-Based Filtering:** Automatically hides irrelevant stat sections and lines based on class and equipped gear—for example, Warriors, Rogues, and Hunters will only see Spell Damage, Healing Power, Spell Crit, or Spell Hit if they (or the inspected target) actually have items or buffs providing those bonuses.
- **Inspect Stats & Talent Trees:** Adds a stat panel and a full **Talents** tab to the Inspect window. Calculates stats from visible gear, buffs, and racial/talent modifiers, or syncs exact stats and full talent trees in real time if the target also uses the addon.
- **Detailed Spell School & Crit Tooltips:** Automatically breaks down school-specific spell damage (Arcane, Fire, Frost, Holy, Nature, Shadow) and talent-modified spell crit chances, complete with hover tooltips showing affected spells and icons.
- **Group Talent Synchronization:** Automatically broadcasts and syncs buff-enhancing talents (such as Improved Blessing of Wisdom and Restorative Totems) across party and raid members to ensure accurate stat calculations.
- **Raid & Party Ammo Checker:** Scans equipped arrows and bullets for all Hunters, Warriors, and Rogues in your group regardless of range, highlighting sub-level ammo on high-level characters with optional chat announcements.
- **Item Quality Borders:** Optional color-coded quality borders around your equipped gear slots on the character paperdoll.
- **Customizable Categories & Cross-Client Support:** Toggle individual stat categories on or off via the settings window, with full compatibility for both WoW 1.12.1 and Classic 1.14+ clients.
