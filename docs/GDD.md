# Sky Wars AR : Laser Tag — Game Design

Sky Wars AR : Laser Tag is an original on-device AR laser tag and drone shooter. The App Store and in-game title is Sky Wars AR : Laser Tag. The home-screen display name is Sky Wars AR. The live camera feed is the play space. Solo waves spawn procedural drones and named bosses in the player's room. Squad Tag is local multiplayer with no backend.

## Modes

**Solo Waves.** Campaign runs 50 waves. Endless continues past that. Every fifth wave is a boss: Core Guardian, Bastion, Twin Orbit, Eclipse, Apex, then the cycle repeats with scaled health. Drone archetypes are Scout, Shielder, Sniper, and Swarmer.

**Squad Tag.** Free-for-all supports 2–4 players. Teams supports up to 6 players (3v3). Host starts the match. Even Footing locks every operator to stock weapon stats. Match flow is Lobby, Countdown, Active, Sudden Death, Result.

## Combat

Six original blasters: Pulse Sidearm, Arc Carbine, Scatter Rig, Rail Lance, Nova Launcher, Ion SMG. Gunsmith tracks are Barrel (damage, range), Core (fire rate, magazine), and Optics (spread, crit).

Solo uses health plus a regenerating shield. Squad Tag uses 500 HP. Weak-point hits on bosses apply a crit multiplier. AIM settles the reticle and tightens spread. Empty magazines refill automatically after a short delay.

Squad hits require an on-device Vision person lock. The firing phone sends a damage packet over MultipeerConnectivity. Camera frames never leave the device.

## Meta

Credits come from play and buy upgrade tiers. Daily Supply Drops are earned only by playing that day. Odds are shown in the client: 70 / 22 / 7 / 1. Drops are cosmetic. The Store catalog is a StoreKit 2 placeholder for a Starter Pack, Season Pass, and slate finishes. No loot boxes. No pay-to-win. Purchases stay unwired until App Store products exist.

## Safety and privacy

Safety Settings cover reduced flashes, haptics, and an indoor play reminder. Person detection and camera use stay on device.
