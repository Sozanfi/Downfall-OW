# Kingdom of Dawnfall — Complete 4X Edition (Milestone 2 · Stages 1–10)

Native **Godot 4.3** Android 3D strategy game with automated GitHub Actions `.apk` cloud compilation.

## Stages 6–10 Added in Milestone 2
- **Stage 6 — Tactical Movement & Land Sieges (`game_state.gd`, `world_3d.gd`, `living_world.gd`):**
  - March your 3D Field Army smoothly across the map to hold the **Eastern Chokepoint** or besiege **Ironvale**, **Frosthold**, and **Sunspire**.
  - **Siege Catapults** shred rival fortification defenses; battles spawn 3D fire/spark bursts, flip conquered citadel banners to Dawnfall crimson/gold, and display full Battle Reports.
- **Stage 7 — Naval Fleet & Island Invasions (`model_factory.gd`, `game_state.gd`):**
  - Build the **Coastal Harbor** and **Lake Shipyard**, train **War Galleys** & **Transport Ships**, and sail your 3D fleet across open sea to invade **Stormreach Isles** and **Coral Crown Republic** in 2-phase Naval + Beachhead combat.
- **Stage 8 — Active AI Rival Kingdoms (3 / 6 / 10 / 14 Map Tiers):**
  - AI kingdoms scale with Tutorial (3), Easy (6), Medium (10), and Hard (14) tiers, grow armies & fleets each turn, and launch raids if at war (defended by your Watchtowers, Curtain Walls & Garrison).
- **Stage 9 — Diplomacy, Victory Conditions & Multiplayer Sync (`hud.gd`, `multiplayer_sync.gd`):**
  - Full **DIPLO** panel: Trade Pacts, Royal Alliances, Demand Tribute, Declare War, and Peace Treaties.
  - 3 Victory paths: **Domination Victory**, **Grand Realm Victory**, and **Coalition Victory**.
  - Dual Multiplayer Sync (**Sync** button): **Mobile Data Turn-Code Clipboard Sync** (`DAWNFALL2:...` packets for WhatsApp/Chat) + **Live Wi-Fi/LAN Room (`ENetMultiplayerPeer`)** Host/Join.
- **Stage 10 — Procedural Medieval Audio & Polish (`audio_fx.gd`):**
  - Synthesizes 9 native 16-bit PCM medieval sound effects at runtime (war horn, build hammer, coins, sword clash, siege boom, ship splash, alert, click, victory fanfare) with a top-bar `SFX`/`Mute` toggle.
