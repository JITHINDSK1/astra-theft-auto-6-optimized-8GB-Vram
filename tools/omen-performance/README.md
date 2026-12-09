# RTX 5050 performance build

Start `Play-Performance.cmd` in the LARP installation. This variant starts a separate `Performance/bin/larp.exe` with its own `data`, `cache` and logs. Its initial saves and cache are snapshots taken after the game exits. Subsequent progress belongs to the variant in which you play. Both builds read the same external game directory.

## Why this differs from the Quality build

On the OMEN, a three-second read-only sample of the playing process found 68 threads bound to mask 0x3333 consuming 6.77 logical CPUs and 73 threads on mask 0xffff consuming 0.52. Mask 0x3333 covers eight of the sixteen logical processors. Recent five-second log intervals had 8,800–10,539 draws per frame, 11.1–17.7 ms of CPU submission preparation and varying GPU occupancy. These are process-level and frame-level observations; they do not attribute CPU samples to functions.

The launcher uses LARP's free placement mode so Windows can spread parallel rendering and title work more broadly. The executable is compiled for Zen 5. The added recording workers use a small thread-local address cache for the title's texture-state cells. Entries reference permanent shared atomic cells. Record resets, barriers and draw ordering retain their original semantics. The cache can miss when records collide. The branch includes a test for collision and cross-thread reset behavior and an optional synthetic lookup benchmark.

The profile uses 1920×1080 output, DLSS Quality, full texture detail, windowed presentation, no motion blur and no frame generation. It keeps the 3,000 MiB streaming budget. Volumetrics are set to medium and ray-traced moving shadows are requested off. Inspect fog, moving vehicles and pedestrian shadows for the visual cost. These settings are marked untested by the upstream title-setting table. The runtime logs the requested settings and the launcher checks the DLSS feature dimensions after each session.

## Build and installation

Build release `larp` using the repository's pinned MSVC Rust toolchain with `-C target-cpu=znver5`. The laptop build uses two Cargo jobs, two release codegen units, `/CGTHREADS:2` and one shader compiler worker. From this directory run `stage.ps1 -InstallRoot <Larp-folder>` after closing the game. Staging copies compatible warmed caches, shader replacements, and runtime dependencies. It does not change the quality build's executable, launcher, settings, saves or caches.

## Gameplay validation

The acceptance threshold is 33.33 ms per genuine frame. Use the Ocean View Hotel save, same vehicle, weather and camera route. Note the start and end of a standing street view, a walk through traffic, and a high-speed city drive. Compare the logs, p99/p99.9, worst spikes and any intervals below 30 FPS. Per-window FPS can hide short drops. Record per-frame telemetry for sustained-floor qualification. Review distant signs, texture residency, ghosting and missing shadow detail under motion. Roll back by launching the existing Quality build.
