import 'package:material_ui/material_ui.dart';

/// Creates a custom long button widget.
///
/// This button is highly configurable with options for text,
///  loading state and disabled state.
Widget longButton({
  required String name,
  required Function() onPressed, // Callback function for button press.
  bool inverted = false, // If true, swaps the color scheme for the button.
  bool disabled = false, // If true, disables the button.
  bool loading =
      false, // If true, displays a loading indicator instead of text.
}) {
  return Builder(
    builder: (context) {
      return ElevatedButton(
        // Disable the button if `disabled` is true and not in a loading state.
        onPressed: disabled && !loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          disabledBackgroundColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
          foregroundColor: inverted
              ? Theme.of(context).colorScheme.surface
              : Theme.of(context).colorScheme.inverseSurface,
          backgroundColor: inverted
              ? Theme.of(context).colorScheme.onSurface
              : Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: Theme.of(context).colorScheme.onSurface,
              width: 1,
            ),
          ),
        ),
        // Show a loading indicator if `loading` is true; otherwise, display text.
        child: loading
            ? _progress() // Widget to show a progress indicator.
            : Text(
                name, // Button text.
                style: TextStyle(
                  color: disabled
                      // Material's disabled content opacity.
                      ? Theme.of(context).colorScheme.onSurface
                            .withValues(alpha: 0.38)
                      : inverted
                      ? Theme.of(context).colorScheme.surface
                      : Theme.of(context).colorScheme.onSurface, // Text color.
                  fontSize: 18, // Font size for the text.
                ),
              ),
      );
    },
  );
}

/// Creates a loading indicator widget for the button.
///
/// This is a linear progress bar styled with colors defined in the `Palette`.
Widget _progress() {
  return Padding(
    padding: EdgeInsets.only(left: 10, right: 10),
    child: Builder(
      builder: (context) {
        return LinearProgressIndicator(
          backgroundColor: Theme.of(context).colorScheme.inverseSurface,
          color: Theme.of(context).colorScheme.surface,
        );
      },
    ),
  );
}
