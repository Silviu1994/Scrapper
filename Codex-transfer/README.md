# Scrap Town PC transfer

The game and accepted changes are on master at 912414c. This backup branch adds the six-thread Codex setting in .codex/config.toml and the materials below. To use the setting on another branch, copy that file or its agents section.

Open [the in-game review gallery](gallery/index.html) locally. The [concepts](concepts/) folder contains the refrigerator, industrial machines, pickup and SUV studies.

## Recover a work in progress

The pickup and electric car are paused prototypes. The refrigerator previews and earlier development versions are archived for reference. Each patch is independent. Use its listed base in a new worktree. For example, from a checkout of this backup branch, run the following to open the pickup separately.

```powershell
$patch = (Resolve-Path 'Codex-transfer/patches/Pickup-Sandbox.patch').Path
git worktree add -b resume/pickup ../ScrapTown-Pickup e980b62
git -C ../ScrapTown-Pickup apply --index $patch
```

| Snapshot | Base commit | Files |
|---|---|---:|
| [ElectricCar-Sandbox](patches/ElectricCar-Sandbox.patch) | ac6ccf6005 | 26 |
| [Pickup-Sandbox](patches/Pickup-Sandbox.patch) | e980b62d21 | 34 |
| [Fridge-Preview](patches/Fridge-Preview.patch) | 6dd6428b9b | 4 |
| [Fridge-Interior](patches/Fridge-Interior.patch) | 6dd6428b9b | 4 |
| [air-compressor](patches/air-compressor.patch) | eb32b7ce0a | 18 |
| [distribution-cabinet](patches/distribution-cabinet.patch) | eb32b7ce0a | 16 |
| [water-pump](patches/water-pump.patch) | eb32b7ce0a | 14 |
| [Appliance-Polish](patches/Appliance-Polish.patch) | eb32b7ce0a | 4 |
| [Furniture-Construction](patches/Furniture-Construction.patch) | eb32b7ce0a | 5 |
| [House-Doors](patches/House-Doors.patch) | eb32b7ce0a | 16 |
| [Component-Overlap](patches/Component-Overlap.patch) | e980b62d21 | 3 |
| [Oven-Underside](patches/Oven-Underside.patch) | e980b62d21 | 18 |
| [Recycle-Shell](patches/Recycle-Shell.patch) | e980b62d21 | 18 |
| [Salvage-Accept](patches/Salvage-Accept.patch) | 7a7821bd9e | 45 |
| [Workshop-Clean](patches/Workshop-Clean.patch) | e980b62d21 | 5 |
| [Yard-House](patches/Yard-House.patch) | e980b62d21 | 3 |

The [extra Recycler contract check](patches/local-job-recycler-check.patch) only applies to the separate job-minimum version of tests/contract.gd with original blob cd28c96. It needs git apply --unidiff-zero. That unpublished version is outside this backup.

Player saves, generated imports, video frames and other development sessions are excluded.
