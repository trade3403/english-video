# F10.3 physical Android device validation

Status: pending physical device. Cloud CI only validates script syntax and builds/caches the debug APK. It does not certify device execution.

Restore cache `engfun-device-apk-<commit SHA>` in an authorized GitHub Actions runner and verify SHA256SUMS before transferring the APK to the tester. No Actions artifacts are used.

On a trusted workstation with adb, connect an authorized physical Android device and run:

```bash
bash engfun/app/tools/device-smoke.sh /path/to/app-debug.apk DEVICE_SERIAL
```

This installs or updates the debug app, restarts it, records launch output, memory and frame diagnostics, and captures a screenshot locally. Do not publish screenshots or device diagnostics containing personal information.

Manual acceptance: five navigation tabs; reading translation; video playback/subtitles/repeat; vocabulary favorites/review; listening quiz; microphone permission and recognition; multi-turn speaking; grammar quiz and saved items; profile, theme and daily plan persistence after restart. Record device model, OS, commit, each result and reproducible defects. Sample media and demo AI are not production services. iOS and release signing are not covered. Do not mark F10.3 complete until actual device evidence is reviewed.
