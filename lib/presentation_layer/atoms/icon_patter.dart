import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

class IconPattern extends StatelessWidget {
  final BorderRadiusGeometry? borderRadius;
  const IconPattern({super.key, this.borderRadius});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.surface,
            Theme.of(context).colorScheme.surface,
            Theme.of(context).colorScheme.surface,
          ],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth.isFinite
              ? (constraints.maxWidth / 100).ceil()
              : 5;

          return Stack(
            children: [
              // pattern of icons, a 5-column tile repeated across the width
              for (var row = 0; row < 4; row++)
                for (var col = 0; col < columns; col++)
                  _patternIcon(context, row, col),
            ],
          );
        },
      ),
    );
  }

  Widget _patternIcon(BuildContext context, int row, int col) {
    final index = row * 5 + col % 5;

    final icons = [
      PhosphorIcons.house,
      PhosphorIcons.users,
      PhosphorIcons.personSimpleTaiChi,
      PhosphorIcons.personSimple,
    ];

    return Positioned(
      left: col * 100 + (row.isEven ? 0 : 30),
      top: row * 30.0 - 10,
      child: Icon(
        icons[index % icons.length],
        color: Theme.of(context).colorScheme.onSurface
            .withValues(alpha: 0.09 + (index % 3) * 0.02), // varying opacity
        size: 20 + (index % 3) * 4, // varying sizes
      ),
    );
  }
}
