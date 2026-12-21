import 'package:camelus/helpers/nip19.dart';
import 'package:test/test.dart';

void main() {
  group('Nip19', () {
    const pubkey =
        'abcdef0123456789abcdef0123456789'
        'abcdef0123456789abcdef0123456789';

    test('npub round-trips through bech32', () {
      final npub = Nip19.encodePubKey(pubkey);

      expect(npub.startsWith('npub1'), isTrue);
      expect(Nip19.decode(npub), pubkey);
    });

    test('nprofile round-trips pubkey and relays', () {
      final encoded = Nip19.encodeNprofile(
        pubkey: pubkey,
        relays: const ['wss://relay.example'],
      );

      final profile = Nip19.decodeNprofile(encoded);

      expect(profile.pubkey, pubkey);
      expect(profile.relays, ['wss://relay.example']);
      expect(Nip19.decode(encoded), pubkey);
    });

    test('invalid values decode to empty string', () {
      expect(Nip19.decode('not-a-nip19-value'), '');
    });
  });
}
