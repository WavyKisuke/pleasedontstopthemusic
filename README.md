# PleaseDontStopTheMusic

An iOS tweak that allows multiple audio sources to play simultaneously by preventing audio session interruptions.

## ❤️ Support the Project
If you find this project useful and would like to support development, donations are appreciated.

### Litecoin
**Network:** Litecoin (LTC)  
**Address:** `ltc1qaz2zqcc5usl4ueg7w5m8kqcmvrfqurpn6wqyfa`

Please double-check that you're sending on the **Litecoin** network.

---

## Overview

**PleaseDontStopTheMusic** hooks iOS's `AVAudioSession` so an app requesting audio can mix with music or other audio that is already playing, rather than interrupting it.

## How It Works

When another audio source is already playing (`isOtherAudioPlaying`), the tweak adds `AVAudioSessionCategoryOptionMixWithOthers` to the incoming app's audio session. It also re-checks immediately before session activation for apps that configure their audio category earlier.

The background music app is left untouched and remains the primary Now Playing source. The tweak applies the same behavior to every supported app; there is no TikTok-only path or special notification handoff.

`SoloAmbient` is changed to `Ambient` when necessary because `SoloAmbient` cannot mix with other audio.

### Hooked Methods

- `setCategory:error:`
- `setCategory:mode:options:error:`
- `setCategory:mode:routeSharingPolicy:options:error:`
- `setCategory:withOptions:error:`
- `setActive:error:`
- `setActive:withOptions:error:`

## Installation Guide

### Non-Jailbroken (Sideloading / LiveContainer)

Inject `PleaseDontStopTheMusic.dylib` into the IPA of each app whose audio should mix with your existing music. For example, to keep Spotify playing while a game makes sound, inject the dylib into that game—not into Spotify.

**Important:** On a non-jailbroken device, an injected dylib only runs inside the app into which it was injected. It cannot automatically modify every other installed app system-wide. To cover multiple apps, each target app needs its own injected build.

1. Obtain the jailed `.dylib` from the build artifact.
2. Inject it into the target app's IPA using your sideloading tool.
3. Sign and install the modified IPA.

### Jailbroken

Install the package using your preferred package manager and respring if required.

---

**Compatibility note:** iOS and individual apps can still impose audio-session policies that a third-party hook cannot override in every circumstance. This build restores the general AVAudioSession mixing path, but it needs real-device testing with the specific apps being used.
