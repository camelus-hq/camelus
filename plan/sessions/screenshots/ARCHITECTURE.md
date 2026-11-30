# Camelus — architecture

Companion to `AGENTS.md` §Architecture and `docs/README.md` §4. Folder names below follow the
current tree (`domain_layer/`, `data_layer/`, `presentation_layer/`); items marked **target** are the
shape to converge on, not a claim about today's code. Nothing here is code yet.

## 1. Overview

```
                ┌──────────────────────────────────────────────┐
                │ lib/main.dart, lib/lifecycle/   boot + DI    │  L5
                │ ProviderContainer, GoRouter, AppInitShell    │
                └───────────────────┬──────────────────────────┘
                                    │ constructs / overrides providers
                ┌───────────────────▼──────────────────────────┐
                │ lib/presentation_layer/routes/ + components/ │  L4
                │ atoms/, layouts/ — widgets, no business logic│
                └───────────────────┬──────────────────────────┘
                ┌───────────────────▼──────────────────────────┐
                │ lib/presentation_layer/providers/            │  L3
                │ Riverpod providers/notifiers, route state    │
                └───────────────────┬──────────────────────────┘
                ┌───────────────────▼──────────────────────────┐
                │ lib/data_layer/                              │  L2
                │ repositories/, data_sources/, models/        │
                │ db/ (ObjectBox / Sembast / NDK cache)         │
                └───────────────────┬──────────────────────────┘
                ┌───────────────────▼──────────────────────────┐
                │ lib/domain_layer/                            │  L1
                │ entities/, repositories/ (ports), usecases/  │
                └───────────────────┬──────────────────────────┘
                ┌───────────────────▼──────────────────────────┐
                │ lib/config/, lib/helpers/, lib/theme.dart    │  L0
                │ constants, crypto/format utils, theme tokens │
                └──────────────────────────────────────────────┘
```

## 2. Directory layout (target)

```
lib/
  config/          # L0 — public constants: CamelusConfig, default_relays, feeds_config,
                   #      nostr_kinds, onboard_conf, app_update_config
  helpers/         # L0 — pure functions: bip340, nip19 helpers, bloom filter, TLV
  theme.dart       # L0 — theme variants/tokens (target: split into config/theme/)
  l10n/            # app_*.arb + generated AppLocalizations (used by L4/L5)
  domain_layer/
    entities/      #    NostrNote, UserMetadata, DirectMessage, DmConversation, Relay…
    repositories/  #    ports: NoteRepository, AppDb, SearchRepository, …
    usecases/      #    GetNotes, Search, Follow, Onboard, CheckAppUpdate…
  data_layer/
    models/        #    wire/DTO models + fromNDKEvent/toEntity mappers
    data_sources/  #    DartNdkSource, HttpRequestDataSource, Blossom / Serverpod /
                   #    notification data sources
    repositories/  #    *RepositoryImpl implementing the L1 ports
    db/            #    ObjectBox (io), Sembast (web), ndk_cache/, migrations/ (target)
  presentation_layer/
    providers/     # L3 — Riverpod providers/notifiers, one file per concern
    routes/        # L4 — screens by feature: nostr/, messages/, wallet/, search/, …
    components/    #    shared widgets (note_card/, dm/, wallet/, drawer/, …)
    atoms/         #    smallest reusable widgets
    layouts/       #    responsive shell layouts; physics/ for scroll behaviour
    routing/       # L5 — go_router table, redirects, RoutePaths
    init/          #    pre-frame feature init (moderation)
  lifecycle/       # L5 — app_init_shell, connectivity, deeplinks, notifications
  main.dart        # L5 — bootstrap, ProviderContainer, MaterialApp.router
test/
  unit_test/       # domain/data/helpers unit tests (+ goldens/ target)
integration_test/  # device flows: onboarding → feed
widget_integration_test/
```

A future `lib/core/` can host shared `Result`/error types and a single `lib/di.dart` can centralise
adapter construction. Keep the existing `*_layer` names; do not rename folders just to match a
textbook diagram.

## 3. The dependency rule (enforcement)

- Imports may only point **toward the core**:
  `presentation_layer/routes → presentation_layer/providers → data_layer → domain_layer → config/helpers/theme`.
  Widgets may use `config`/`helpers`/`theme` directly; providers may use `domain_layer`/L0 directly.
- **Forbidden:** `domain_layer` importing `package:flutter/*`, Riverpod, `ndk*` or `dart:io` network
  code. Target: remove the `rxdart` `ReplaySubject` from `NoteRepository` and move
  `domain_layer/usecases/app_auth.dart` (Flutter/secure storage/NDK imports) behind a signer port.
- **Forbidden:** widgets importing `data_layer` directly (e.g. `DartNdkSource`, `*RepositoryImpl`,
  `*Model`). They go through providers that expose domain entities only.
- **NDK isolation:** `ndk`, `ndk_flutter`, `ndk_core`, signers and `CacheManager` stay behind
  `lib/data_layer/`, plus the composition seam `ndkProvider` / `ndkFlutterProvider` and bootstrap in
  `main.dart`. Camera/cache/filter details never appear in L4 state or widgets.
- **Lifecycle** (`lib/lifecycle/`) may depend on providers and routing, never on `data_layer`.
- Enforcement: `analysis_options.yaml` (`flutter_lints` + `riverpod_lint`) and a review checklist
  item. The commented-out `#layerlens` dev dependency in `pubspec.yaml` is the intended layering
  linter — wire it into the quality gate when available.

## 4. Ports and adapters

| Port (domain) | Responsibility | Default adapter (data) | Swap candidate |
|---|---|---|---|
| `NoteRepository` | query/subscribe Nostr events, broadcast/delete | `NoteRepositoryImpl` over `DartNdkSource` (NDK) | in-memory fake, recorded relay fixtures |
| `SearchRepository` | profile + event search | `SearchRepositoryImpl` over NDK (+ HTTP suggestions via `HttpRequestDataSource`) | fakes |
| `MetadataRepository`, `FollowRepository`, `NostrListRepository` | kind 0/3/30000 social graph state | corresponding `*RepositoryImpl` over NDK | fakes |
| `DirectMessageRepository`, `InboxOutboxRepository` | NIP-17 gift wraps, relay hints | impl over NDK + `AppDb` | fake signer + in-memory db |
| `UploadFileRepository` | Blossom / NIP-96 media upload | `FileUploadRepositoryImpl` with `blossom_file_upload.dart` / `nostr_build_file_upload.dart` | local fake |
| `Signer` (local key / Amber / Bunker) | event signing | `AppAuth` + `signerProvider` | deterministic test signer |
| `AppUpdateRepository`, `NotificationsRepository` | version check, push delivery | `ServerpodDataSource` (`apipod`), Firebase/local notification data sources | fakes |
| `AppDb` | key/value + DM storage | ObjectBox (native) / Sembast (web) via `app_db_factory.dart` | in-memory `AppDb` |

**Swapping:** each port is exposed by a provider in `lib/presentation_layer/providers/`
(`ndkProvider`, `searchProvider`, `dbAppProvider`, `dmConversationsProvider`, …), constructed at the
composition root and overridden in tests with `ProviderScope(overrides: …)`. No widget or notifier
changes when a backend changes. **Target:** move all `*Impl` construction out of feature providers
into one `lib/di.dart`, leaving providers depending on ports only.

## 5. State management (Riverpod)

- Immutable state classes; `Notifier`/`AsyncNotifier` per concern (`ThemeNotifier`,
  `GenericFeedState`, `SearchStateNotifier`, `DmConversations…`, `ModerationState`…).
- Providers are composed, not nested-in-widgets: screens `ref.watch` a single streamable state.
  Side effects (network, persistence) happen in notifiers or use cases, never in `build()`.
  **Target:** replace loading inside `build()` (e.g. `ThemeNotifier._loadThemeSettings`) with an
  explicit `initialize()` invoked from `AppInitializationShell`.
- Providers never hold `BuildContext`; deep-link context handling stays in `lib/lifecycle/`.
- Async: `AsyncValue` surfaced to UI with explicit loading/error/data branches (§Never crash);
  **target:** replace ad-hoc `isLoading`/`error` fields in `SearchState` with `AsyncValue`.
- Global vs feature scope: cross-feature providers live in
  `lib/presentation_layer/providers/`; route-local ones stay next to their screens under
  `lib/presentation_layer/routes/<feature>/*state_provider.dart` (wallet, bookmarks, search).
  Ephemeral UI state uses `flutter_hooks`.

## 6. Navigation and screen flow

Shell = `AppInitializationShell` (locale, deep links, connectivity, lifecycle, update check) around
`ResponsiveLayout`: three-column on desktop, bottom navigation on mobile, with a nested
`WalletShellPage`. Screens are `GoRoute`s; the table lives in
`lib/presentation_layer/routing/routes.dart`, helpers in `route_paths.dart` and
`routes_redirects.dart`, deep links in `lib/lifecycle/deeplinks/deep_link_service.dart` and
`lib/presentation_layer/routes/deeplink_reciever_page.dart`.

Flow: `/onboarding` → `/home` (feed tabs) → `/profile/:identifier` | `/messages/:peerIdentifier` |
`/search/feed` | `/wallet/…` | `/settings/…`. The initial route is restored from the `AppDb` key
`initalRoute` (spelling kept for compatibility) via `domain_layer/usecases/initial_route.dart`.
The router owns app-level routing/deep links; feature flow is route + route-local notifier state,
and every action is also reachable through the command registry (§11) — nothing is gesture-only.

## 7. Data flow example (search-as-you-type)

1. Widget (`presentation_layer/routes/search/search_page.dart`, `components/search_bar.dart`)
   calls `ref.read(searchStateProvider.notifier).setSearchQuery(q)`.
2. The notifier (L3) debounces and calls the `Search` use case
   (`domain_layer/usecases/search.dart`) → `SearchRepository` port (L1).
3. `SearchRepositoryImpl` (L2) builds an NDK filter through `DartNdkSource` and maps the raw events
   with `NostrNoteModel.fromNDKEvent` / `UserMetadataModel` (lenient, hostile-safe).
4. The notifier emits an immutable `SearchState` (loading/results/error) → widget rebuilds; results
   render through `NoteCardContainer` / `PersonCard`.

**Target:** expose `AsyncValue<SearchResults>` and move the HTTP suggestion source behind its own
port instead of constructing `HttpRequestDataSource` inside the notifier.

## 8. Testing strategy

- **Domain:** pure unit tests for use cases with fake repositories.
- **Data:** DTO → domain tests against recorded **synthetic** Nostr events (hand-written, never
  captured user data); hostile/oversized/malformed event and relay payload suites.
- **State:** notifier tests with overridden providers (fake NDK, db, signer).
- **UI:** golden tests in `test/goldens/` per screen/atom at 1–2 reference device sizes; goldens are
  deterministic (faked providers, fixed locale/theme/size, no live NDK/network), regenerated with
  `flutter test --update-goldens` only intentionally and shipped in the same font/platform
  environment as CI. Component previews live in `.widget_preview/`; session screenshots under
  `plan/sessions/<session>/screenshots/` are evidence, not golden baselines.
- **End-to-end:** extend `integration_test/onboarding_test.dart` and
  `widget_integration_test/onboarding_test.dart` to the onboarding → feed → profile happy path.
  Keep the existing `test/unit_test/` feed-tree and helper tests, mirroring the layer layout at
  `test/unit_test/{domain_layer,data_layer,presentation_layer}/`.

## 9. Config & secrets

- `lib/config/` holds public constants: `CamelusConfig` (home relay, API endpoint, ids),
  `default_relays.dart`, `feeds_config.dart`, `nostr_kinds.dart`, `onboard_conf.dart`,
  `app_update_config.dart`; `lib/firebase_options.dart` is generated. Environment overrides are
  read once from `--dart-define` into config types.
- Secrets (private keys, Amber/Bunker session) never land in `lib/` defaults or the repo: `AppAuth`
  stores them in `flutter_secure_storage`, and `.keys/` stays untracked.
- Keyless developer experience: anonymous read-only pubkey (`CamelusConfig.defaultAnonReadPubkey`)
  plus public relays render a feed without login; signing features require a real signer. No fake
  API keys are needed to start the app.

## 10. Theming & assets

Themes and tokens live in `lib/theme.dart` (`getThemeVariants`, `camelusLightTheme`,
`nostrDarkTheme`, seed-based variants) driven by `ThemeState`/`ThemeNotifier` in
`presentation_layer/providers/theme_provider.dart` and persisted via `AppDb` keys `themeMode`,
`themeColor`, `themeType`. **Target:** extract pure tokens into `lib/config/theme/` so L0 stays
Flutter-free.

Assets: `assets/{icons,images,lottie,app_icons,animations}` and `fonts/Poppins`, declared in
`pubspec.yaml`. Localisation sources are `lib/l10n/app_*.arb` with generated `AppLocalizations`;
delegates are wired in `main.dart`'s `MaterialApp.router`. Use original or permissively licensed
assets only, and record provenance in `docs/` (or `ATTRIBUTION.md` if adopted).

## 11. Agent control surfaces (JSON control channel + MCP)

Spec summary — the normative working rules live in `AGENTS.md` §"Driving the app"; the generated
protocol reference will be `docs/control-protocol.md`.

**Command registry (the spine):** one registry (`lib/control/commands/`, **target**) maps command
ids → handlers that run the *same* path the UI uses (Riverpod notifier / use case). UI widgets
dispatch commands; the control channel dispatches commands; tests dispatch commands. Nothing is
gesture-only.

```
agent ──stdio MCP──> tool/camelus_cli ──(headless: fakes + read-only relay)──┐
       └──────────────(bridge)──> TCP 127.0.0.1:7981 ──adb forward──> lib/control/ (debug) ──> command registry ──> app
```

- **`lib/control/` (L-ctl):** JSON-lines TCP server, started only by `--control <port>` in
  debug/profile builds; request/response with `id`/`method`/`params` → `result`/`error`. Depends on
  `presentation_layer/providers` only; never ships in release (`assert`-guarded / tree-shaken).
- **`tool/camelus_cli`:** Dart package outside `lib/`; `mcp` subcommand = stdio MCP server
  (`camelus_list_commands`, `camelus_execute`, `camelus_state`, `camelus_screenshot`),
  `--connect` bridges to a live app, no flag = headless on fakes.
- **Docs generation:** `docs/control-protocol.md` is generated from the registry (one task, same
  commit as registry changes); `docs/mcp.md` documents tool signatures.
- **Testing:** protocol tests assert every registry entry round-trips (valid + hostile params), and
  an MCP acceptance test drives one full flow (search → profile) end-to-end.

## 12. Local app database (the `AppDb` port)

It is **local only** and sits behind the `AppDb` port (L1), so no caller knows which backend is
under it:

| Platform | Backend | Why |
|---|---|---|
| Native (Android/iOS/desktop) | ObjectBox (`objectbox`, `objectbox_flutter_libs`, generated `lib/objectbox.g.dart`) | fast embedded object store; auto-migrating model |
| Web | Sembast (`sembast`, `sembast_web`, `lib/data_layer/db/sembast_camelus/`) | browser-local store without native libraries |

- **Selection is a conditional import** (`lib/data_layer/db/app_db_factory.dart`,
  `if (dart.library.io)` / `if (dart.library.js_interop)`), consumed by `dbAppProvider`. The NDK
  event cache has a parallel factory (`lib/data_layer/db/ndk_cache/ndk_cache_factory.dart`) feeding
  `dbNdkProvider` / `ndkProvider`. Each build compiles exactly one backend and its dependencies;
  verify the web bundle contains **zero** ObjectBox references.
- **Shape:** a key/value store (`app_kv`) plus DM message/conversation stores (`dm_messages`,
  `dm_conversations`) that keep gift-wrap JSON for resend after restart. Settings such as
  `initalRoute`, `themeMode`, `themeColor`, `themeType` live in the KV store; anything needed before
  the database is up stays in `shared_preferences`, composed by a repository that copies legacy
  values into the database once (**target**).
- **Migrations:** a single `kAppDatabaseSchemaVersion` in `lib/data_layer/db/migrations/` plus one
  ordered `appDatabaseDataMigrations` list that runs through the port (backend independent).
  ObjectBox handles structural changes via UIDs in `lib/objectbox-model.json`; Sembast handles them
  in its `onUpgrade`. The runner is hostile-safe (negative version → 0, store ahead of the build
  left untouched). See `docs/database.md` when added.
- **Never crash:** `createAppDb()` opens before the first frame (`main.dart` reads `dbAppProvider`
  during bootstrap) and **target:** falls back to an in-memory store (logged) if the platform store
  cannot be opened.
- **Drivable:** `app.db` reports backend, schema version, opened state, setting keys and DM counts,
  and can write a setting or clear the KV store.
