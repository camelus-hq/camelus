# STATUS — live cursor

## Goal

Read `ARCHITECTURE.md` and refactor code that violates the current dependency rules.

## Done

- **Domain purity**
  - Removed Flutter, Riverpod, NDK, `data_layer` and `dart:io` usage from
    `lib/domain_layer/`.
  - `FeedFilter` / `TreeNode` no longer import Flutter helpers; `NoteRepository`
    returns `Stream` instead of `rxdart`'s `ReplaySubject`.
  - Moved `app_auth.dart` out of the domain layer: storage + NDK signer creation
    now lives in `lib/data_layer/data_sources/app_auth_data_source.dart`, exposed
    to widgets/lifecycle through `appAuthProvider`.
  - Added pure domain/adapter types: `BunkerConnection`, `ReadWriteMarker`
    (now in `lib/config/`), `BlobUploadResult`, `RelayBroadcastResponse`,
    `NotificationTypeLocal`, `RelayConnectivityInfo`/`RelayMetadata`,
    `PostContext`.
  - `Moderation`, `Notifications`, `FileUpload` and `UserReposts` now depend on
    domain ports/entities only; NDK signing, uploads and file reads happen in the
    data layer.
- **Presentation / lifecycle**
  - Widgets no longer import `data_layer/`; the remaining adapters were reached
    through providers (`appAuthProvider`, `imageFileProvider`,
    `httpRequestProvider`, `noteCacheProvider`, `relayStatusProvider`).
  - Removed the `ndk_core` NIP-19 import from upper layers by adding a pure
    `lib/helpers/nip19.dart`.
  - Removed direct NDK imports from non-wallet widgets/providers
    (`note_card`, `profile_page_2`, `relays_page`, `nostr_side_menu`,
    `video_player_state_provider`, `event_feed_provider`) and from routing.
  - Replaced NDK's `QrCodeView` with a local `lib/presentation_layer/atoms/qr_code_view.dart`.
  - `lib/config/app_trusted_assertions.dart` no longer imports NDK; the provider
    maps its pure config to NDK.
  - Fixed reverse dependency: `presentation_layer/providers/app_lifecycle_provider.dart`
    no longer imports `lifecycle/`.

## Verification

- `flutter analyze`: no errors. Pre-existing infos/warnings remain (wallet
  experimental API warnings, unused wallet locals, etc.).
- `flutter test -j 1`: all 32 tests pass, including new
  `test/unit_test/helpers/nip19_test.dart` and
  `test/unit_test/domain_layer/nostr_note_json_test.dart`.

## Remaining / not done

- **Wallet NDK isolation**: the wallet feature still imports `package:ndk` in
  ~40 widgets/route-local providers (`lib/presentation_layer/routes/wallet/**`
  and `lib/presentation_layer/{atoms,components}/wallet/**`). These use Cashu /
  wallet entities directly. Moving them behind ports/domain entities is a
  separate, larger refactor.
- **Lifecycle notification/boot paths** still import NDK directly
  (`app_init_shell.dart` for the `ndkFlutterProvider` seam / `NPendingRequests`,
  `background_notifications_thread.dart`, `process_fcm_msg.dart`). These are
  background-isolate/bootstrap paths and need dedicated ports before they can be
  cleaned up.
