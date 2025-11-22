# RealState

This repository contains a Django backend and a Flutter mobile client for managing and browsing real estate listings.

## Development snapshot: v1.0.0-dev

This repository includes an initial developer snapshot (v1.0.0-dev). See `RELEASE_NOTES/v1.0.0-dev.md` for a brief of included features and recommended next steps (tests, CI, UX improvements).

To run the mobile app against a local dev server (Android emulator example):

```powershell
flutter run --dart-define=API_BASE=http://10.0.2.2:8000/api/
```

To push this snapshot to GitHub, commit and push the tag as described in the repository; example git commands are below and will push the created local tag `v1.0.0-dev` to the `origin` remote:

```powershell
git push origin main --tags
```

See `RELEASE_NOTES/v1.0.0-dev.md` for details.
