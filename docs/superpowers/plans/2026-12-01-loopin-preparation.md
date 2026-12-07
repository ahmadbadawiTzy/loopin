# Loopin Preparation Release Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans and test-driven development.

**Goal:** Record visits for the staged rollout and optimize thumbnail decoding and Wishlist subscriptions.
**Architecture:** Use the existing preferences plugin, Flutter image cache, and Riverpod selectors. Preserve startup and navigation.
**Tech Stack:** Flutter, Riverpod, SharedPreferences.
**Spec:** docs/superpowers/specs/2026-12-01-loopin-onboarding-performance.md

- [ ] Test visit persistence and preservation of existing preferences. Record the marker after the app starts.
- [ ] Decode catalog thumbnails at the physical display width and retain image cache and fallback behavior.
- [ ] Subscribe each Wishlist control to the relevant item state and the badge to the count.
- [ ] Verify the candidate dependency removal with the full suite and matching release APK build. Compare bytes with the baseline.
- [ ] Seek approval of the carousel and navigation design before implementing them.
