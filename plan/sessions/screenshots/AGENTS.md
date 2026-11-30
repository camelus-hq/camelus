# Camelus — agent guide

instructions for AI agents working in this repository. `ARCHITECTURE.md` beside this file
describes the target architecture; this file is the working contract. Use this file for process and
`ARCHITECTURE.md` for layer shape, and update both in the same commit if either changes.

## 1. Scope

- Repository: `camelus`, a Flutter Nostr client targeting Android, iOS, Web, Windows, macOS and Linux.
- Application code lives under `lib/`; session notes and artifacts live under
  `plan/sessions/<session>/`. This folder (`plan/sessions/screenshots/`) is the current session and
  holds `ARCHITECTURE.md`, this guide, `STATUS.md` and captured screenshots — keep session artifacts
  here rather than scattering them through `docs/`.
- Treat unfamiliar files and in-progress changes as the user's work: investigate before deleting or
  overwriting them.

## 2. Architecture (summary)

- Layers: `lib/main.dart` + `lib/lifecycle/` (boot, DI, router) → `lib/presentation_layer/routes/` +
  `components/` + `atoms/` + `layouts/` (widgets) → `lib/presentation_layer/providers/` (Riverpod
  state) → `lib/data_layer/` (repositories, data sources, models, db) → `lib/domain_layer/`
  (entities, port interfaces, use cases) → `lib/config/` + `lib/helpers/` + `lib/theme.dart` (L0).
- Imports point **toward the core** only. Widgets never import `data_layer/`; providers expose domain
  entities. `domain_layer/` stays free of Flutter, Riverpod and NDK imports — today
  `NoteRepository`'s `ReplaySubject` and `usecases/app_auth.dart` are known violations to migrate
  out, not patterns to copy.
- Ports are the abstract classes in `lib/domain_layer/repositories/` (`NoteRepository`, `AppDb`,
  `SearchRepository`, …). Implementations live in `lib/data_layer/repositories/` and are injected
  from `lib/presentation_layer/providers/`; tests override those providers.
- NDK types (`Ndk`, `Filter`, `Nip01Event`, `CacheManager`, signers) stay behind `lib/data_layer/`
  plus the composition seam `ndkProvider` / `ndkFlutterProvider` and bootstrap in `main.dart`.
- Keep the existing `*_layer` folder names. There is no layering linter enabled yet
  (`#layerlens` is commented out in `pubspec.yaml`), so review imports manually. Full detail and
  items marked **target** are in [ARCHITECTURE.md](./ARCHITECTURE.md).

## 3. Before you change code

- Read the neighbouring files first and follow their naming, formatting and error handling.
- Make the smallest coherent change; do not rename folders or rewrite unrelated code to match a
  textbook diagram.
- Never hand-edit generated output: `lib/objectbox.g.dart`, `lib/objectbox-model.json` (change the
  model/schema and regenerate), `lib/l10n/app_localizations*.dart`, `lib/firebase_options.dart`,
  `build/`, `.dart_tool/`.
- Keep public configuration in `lib/config/` (`CamelusConfig`, `default_relays.dart`, …). Do not
  hardcode relay or API URLs inside widgets.
- Never commit private keys, session tokens or `.keys/`; signer material belongs in
  `flutter_secure_storage` via `AppAuth`, environment overrides come from `--dart-define`.
- Never put captured user data (DMs, pubkeys, NIP-05 identities) in tests, fixtures, logs or
  screenshots. Use synthetic Nostr events and seeded test accounts.
- Run `dart format` on the files you touch.

## 4. Verification (run before you finish)

```bash
flutter pub get
dart format lib/path/to/changed_file.dart
flutter analyze
flutter test -j 1
```

Faster loop while iterating: `flutter test test/unit_test/<area>` or
`flutter test widget_integration_test/<test>.dart`. CI (`.github/workflows/tests.yml`) runs
`flutter test -j 1`. After changing ObjectBox entities run
`dart run build_runner build --delete-conflicting-outputs`; after editing `lib/l10n/app_*.arb` run
`flutter gen-l10n`.

**Golden tests** are the executable UI contract: put them in `test/goldens/` (one file per screen or
significant component, using `matchesGoldenFile`) and cover 1–2 reference device sizes. Keep them
deterministic — pump with overridden providers/fakes, fixed locale, theme and surface size, and no
live NDK, network, clock or animation. Run `flutter test test/goldens/...`; regenerate deliberately
with `flutter test --update-goldens test/goldens/...` and review the image diff before committing.


## 5. Driving the app

- Normal path: `flutter run -d <device>`, or `flutter run -d chrome` for the web build. Debug builds
  only; do not add control surfaces to release builds.
- The JSON control channel and MCP tooling in `ARCHITECTURE.md` §11 are a **target**, not present
  yet. Until they land:
  - do not add gesture-only behaviour that cannot also be reached from a notifier/use case;
  - when implementing it, put the registry in `lib/control/commands/`, keep the JSON-lines TCP
    server debug/profile-only, and route every command through the same path the UI uses;
  - `tool/camelus_cli` (target) is the stdio MCP + bridge client; 
- Deep links are handled by `lib/lifecycle/deeplinks/deep_link_service.dart` and
  `lib/presentation_layer/routes/deeplink_reciever_page.dart`; route definitions and redirects live
  in `lib/presentation_layer/routing/`.

## 6. Screenshots & session artifacts

- Save captures under `plan/sessions/<session>/screenshots/` with descriptive names such as
  `wallet-receive-desktop.png`; record the device/platform and app state in `STATUS.md`.
- Redact pubkeys, NIP-05 addresses, DM content and keys before committing an image. Prefer a seeded
  test account on a local/emulator build.
- Session screenshots are evidence, not test fixtures. The executable UI contract is the golden
  test in `test/goldens/`; keep captured screenshots out of the golden baseline.
- Keep `STATUS.md` current: what was attempted, what worked, what remains. Keep this guide and
  `ARCHITECTURE.md` aligned with any structural change.

## 7. Assets

- `assets/{icons,images,lottie,app_icons,animations}` and `fonts/Poppins` are declared in
  `pubspec.yaml`; add new asset paths there.
- Use original or permissively licensed assets only and record source/licence in `docs/` (or
  `ATTRIBUTION.md` if adopted). Do not copy another app's visual design; Camelus themes live in
  `lib/theme.dart`.

## 8. Definition of done

- `flutter analyze` is clean and the relevant tests pass (`flutter test -j 1` for the full suite).
- New or changed widgets/screens have golden coverage at 1–2 reference sizes; any golden update was
  regenerated intentionally and the diff was reviewed.
- No generated file was hand-edited; no new layer violation, secret or user data was introduced.
- New ports have a provider seam and can be swapped in tests.
- Documentation updated where structure changed: this file, `ARCHITECTURE.md`, `STATUS.md`.
