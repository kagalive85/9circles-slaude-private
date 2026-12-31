# SCRUPLE: The Ninth Ward — design and production plan

> **scruple** *(n.)* 1. An apothecary's weight: twenty grains. 2. A pang of conscience.

First-person horror rogue-lite, Windows 11, single player, mouse and keyboard.
Target: RTX 3060 Ti, 30–45 fps on the *High* preset.

## 1. Decisions taken with the player

| Topic | Decision |
|---|---|
| Premise | Alpine sanatorium, 1926, that treats guilt as an infectious disease |
| Look | Grim photoreal: scanned materials, wet stone, volumetric fog, grain, hard lamp light |
| Combat | *Hunter's duel*: dashes and heavy period guns against packs, then breakable-part beast hunts |
| Terror | The game lies to you; body horror and rare, well-timed shocks. No unkillable stalker |
| Structure | Descent with anchors: a beaten circle unlocks a permanent lift stop |
| Lead | Ottoline Varga-Reisz, who forged a report in 1917, and lies to the player about it |
| Companions | One beast at your side, one rescued soul in your lamp |
| Delivery | Playable stages. **Stage 1 = tutorial, HQ, full combat loop, Circle I** |
| Voices | Offline neural TTS with period and demonic processing |
| Content limits | None set. Options still include toggles for flashing, shake and distortion |
| Difficulty | Three levels, plus stacking Penances |

## 2. World

**Sanatorium Hohenleid**, canton Graubünden, 2,140 m. Its director, **Dr. Aurelius Quenstedt**,
published in 1921 that guilt is not a feeling but an organism. He isolated it, cultured it, and
began cutting it out of people. What he cut had to be put somewhere. He dug.

The building has nine wards *below* the ground floor. Nobody poured their foundations.

**Ottoline Varga-Reisz**, 38, enquiry agent, ex-Evidenzbureau. In October 1917 she filed
**Report 9-Kestrel**: *the Sella Pass is unoccupied.* It was forged. The 611 men of the Ninth
Carinthian Rifles walked up it. She tells the player she is looking for eleven missing patients.
She does not mention that all eleven are survivors of the Sella, or that nobody hired her.

**The turn (Circle V):** her admission papers. **The turn (Circle VIII):** the forger's desk, and
the player forges the report by hand. **The turn (Circle IX):** Satan is not the warden.
He is **Patient One**, the first creature ever told that it was to blame, and Hohenleid has been
pouring everyone's guilt into him ever since. He wants to be discharged. Someone must take the bed.

**Endings:** *Discharge* (free him), *Admission* (take the bed), *Confession* (only if every lie in
the journal has been corrected).

### Cast
- **Ottoline Varga-Reisz**: narrator, unreliable.
- **Dr. Aurelius Quenstedt**: heard on wax cylinders and the ward tannoy. Courteous. Never raises his voice.
- **Sister Perpetua Oyelaran**: last nurse on duty, runs the Dispensary. Has not slept since 1922.
- **Bartholomäus Knell**: armourer, one-handed, regimental gunsmith of the Ninth. Knows who she is.
- **Wilhelmina "Mina" Aschenbrand**: records clerk; keeps a file on people not yet born.
- **Souls (lamp):** *Corporal Emmerich Tau*, *Leocadia Finch-Moravec* (more per circle).
- **Beasts (heel):** *Pfennig*, a skinless avalanche dog; one more per circle.
- **Patient One.**

## 3. The nine wards

| # | Circle | Ward | Place | Pigment | Boss |
|---|---|---|---|---|---|
| I | Limbo | The Waiting Room | Endless admissions halls; a snowbound courtyard with seven walls | Bone, cold tungsten | **The Registrar** |
| II | Lust | Hydrotherapy | Bathhouses in a permanent gale | Wet rose, verdigris | **Francesca-and-Paolo**, one body |
| III | Gluttony | The Refectory | Kitchens, black rain, something under the tables | Tallow, bile | **The Matron of Plenty** |
| IV | Greed | The Endowment | Vaults and counting rooms, rolling weights | Tarnished gold | **The Two Trustees** |
| V | Wrath | The Marsh Wing | A flooded wing; the sullen beneath the water | Peat, arterial red | **Herr Phlegyas**, ferryman |
| VI | Heresy | The Crematorium | Burning filing tombs | Ember, soot | **The Prior Who Was Right** |
| VII | Violence | The Sella | The 1917 battlefield, sand, a wood of men | Iron, blood | **The Ninth Carinthian** |
| VIII | Fraud | The Archive | Ten rings of rooms that are not what they are | Ink, sickly green | **Ottoline** |
| IX | Treachery | Cocytus | The ice under everything | Blue-black, white | **Patient One** |

## 4. Loop

1. **Hohenleid (HQ).** Upgrade buildings, craft, read, talk, choose loadout, beast and soul.
2. **Descent.** Chosen lift stop, then roughly eight chambers. After each, two or three doors, each showing its reward.
3. **Hunt.** Mid-circle beast with severable parts; parts drop named materials.
4. **Boss.** Unlocks the next lift stop.
5. **Death.** Wake in Bed 9 with part of the haul.

**Currencies:** *Grains* (in-run, spent at the Dispensary hatch), *Scruples* (permanent, buildings),
*Materials* (crafting), *Testimony* (lore and journal corrections).

**Buildings (3 tiers each):** Armoury, Dispensary, Kennel, Records, Chapel of Ease, Boiler House.

## 5. Combat

Ground speed 6 m/s, two-charge dash with brief invulnerability, slide, jump. Every enemy has a
readable tell. Damage is per body region; regions can be destroyed and stay destroyed.
**Last Rites:** a staggered enemy can be finished up close for health and ammunition.

Damage types: **Lead**, **Salt** (stagger), **Phosphorus** (burn), **Galvanic** (chain),
**Chrism** (extra against unmarked/spectral). Two together react.

### Delirium: the lying system
Delirium rises with injury, darkness and certain enemies. It is a *mechanic with rules*, so the
player can learn to doubt correctly:

| Level | The game may lie about |
|---|---|
| 1 | Sounds: footsteps, reloads, your name |
| 2 | Things at the edge of sight; props that turned to face you |
| 3 | The HUD: ammunition, health, compass, subtitles |
| 4 | Enemies that are not there; doors that are not where they were; a false death |

Rule that never breaks: **the lamp does not lie.** False things throw no shadow in lamplight.

## 6. Technology

- **Godot 4.7.2**, Forward+ (Vulkan). SDFGI, SSAO, SSIL, SSR, volumetric fog, glow, FSR 2.
- **Custom shaders:** world-space grime/wetness/blood surface; flesh with per-hit wound carving and
  inner gore; mist; dissolve; frost; screen stack (grain, halation, fringe, fever warp).
- **Blender (scripted):** architecture kit, weapons, hands, creatures. Fully reproducible from `tools/`.
- **Voices:** Kokoro-82M, processed with SoX/numpy chains. **Audio:** synthesis plus CC0/PD recordings.
- **Rust** only if profiling shows a script hot path. Not used by default.

### Performance budget (High, 1440p output)
Render scale 0.67 with FSR 2 · at most 2 chambers live · at most 6 shadowed local lights ·
at most 14 active enemies · 1K–2K textures · VRAM under 6 GB.

The build machine has no GPU, so frame rate **must be confirmed on the target PC**. The game has
four presets, a frame-time overlay (F3), and automatic first-run detection is deliberately avoided.

## 7. Stages

- **Stage 1 (this one):** prologue, tutorial, HQ with six buildings, all core systems, Circle I with
  hunt and boss, Pfennig and two souls.
- **Stage 2:** Circles II–IV. **Stage 3:** V–VII. **Stage 4:** VIII–IX, endings, Penances, polish.

Each stage ends with a Windows zip, and feedback from the target PC steers the next one.
