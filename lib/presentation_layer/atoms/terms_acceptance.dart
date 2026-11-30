import 'package:camelus/l10n/app_localizations.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class TermsAcceptance extends StatefulWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const TermsAcceptance({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  State<TermsAcceptance> createState() => _TermsAcceptanceState();
}

class _TermsAcceptanceState extends State<TermsAcceptance> {
  static const _termsMarker = '\u0001';
  static const _privacyMarker = '\u0002';

  late final TapGestureRecognizer _termsRecognizer = TapGestureRecognizer()
    ..onTap = () => _open('https://camelus.app/terms/');
  late final TapGestureRecognizer _privacyRecognizer = TapGestureRecognizer()
    ..onTap = () => _open('https://camelus.app/privacy/');

  void _open(String url) {
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const linkStyle = TextStyle(
      fontWeight: FontWeight.bold,
      decoration: TextDecoration.underline,
    );
    final links = {
      _termsMarker: TextSpan(
        text: l10n.termsAndConditions,
        style: linkStyle,
        recognizer: _termsRecognizer,
      ),
      _privacyMarker: TextSpan(
        text: l10n.privacyPolicy,
        style: linkStyle,
        recognizer: _privacyRecognizer,
      ),
    };

    // Translations place the links anywhere, so fill them with markers first.
    final sentence = l10n.acceptTermsAndPrivacy(_termsMarker, _privacyMarker);
    final spans = <InlineSpan>[];
    var start = 0;
    for (final match in RegExp(
      '[$_termsMarker$_privacyMarker]',
    ).allMatches(sentence)) {
      spans.add(TextSpan(text: sentence.substring(start, match.start)));
      spans.add(links[match[0]]!);
      start = match.end;
    }
    spans.add(TextSpan(text: sentence.substring(start)));

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Checkbox(
          value: widget.value,
          onChanged: (value) => widget.onChanged(value ?? false),
        ),
        Flexible(
          child: Text.rich(
            TextSpan(children: spans),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
