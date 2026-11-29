# 016: Rendered frame-time stress test

- **Date:** 2026-11-29
- **Status:** approved (2026-11-29)
- **Asked by the user:** Check whether the game consistently sustains at least 60 FPS on this device.

## Decisions

Used the project's 1280 × 720 viewport and OpenGL Compatibility renderer on the NVIDIA GeForce RTX 4050 Laptop GPU. Ran an instrumented copy of the visual playtest with disposable user data. Measured wall-clock intervals between Godot process frames. Disabled screenshot readback during sampling.

## Changes

Three launches exercised the hub, menus, ten-pull summon, populated roster, index tabs and battle playback at 1× and 3×. Across 17,337 measured intervals (123.2 seconds), average throughput was 140.7 FPS, p99 was 7.63 ms, and 43 frames exceeded the 16.67 ms budget. The first troops-screen frame took 353, 231 and 244 ms across the three runs. The first frame of stages, index and summon also exceeded 100 ms every time.

A separate spread-account replay (seed 0) exercised all three chapter bosses at 3� after entry. Across 17,948 frames in 125.6 seconds, nine exceeded budget. Mean throughput was 142.9 FPS, p99 was 12.56 ms and the longest frame was 58.90 ms. These measurements cover engine frame pacing on this device at the project resolution.
