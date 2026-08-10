## Learned User Preferences

- Prefer draft pull requests when opening PRs from agent workflows.
- Create feature branches with the `cursor/` prefix; do not commit or push directly to `main`.
- When committing, exclude unrelated untracked paths such as `.cursor/` and `PlaneID.xcodeproj/project.xcworkspace/`.

## Learned Workspace Facts

- PlaneID is a native iOS SwiftUI + ARKit app (Xcode project `PlaneID.xcodeproj`, bundle ID `app.planeid.PlaneID`).
- Regenerate `PlaneID.xcodeproj/project.pbxproj` with `make generate` (runs `python3 generate_pbxproj.py`).
- `generate_pbxproj.py` must resolve the repo root from its own path; a hardcoded `/agent` root breaks local generation.
- Asset catalog lives at `PlaneID/Assets.xcassets` and must be a direct child of the PlaneID pbxproj group—nesting another `Assets.xcassets` group makes Xcode look for `PlaneID/Assets.xcassets/Assets.xcassets` and fails AppIcon/AccentColor.
