import 'package:material_ui/material_ui.dart';

class ThreeColumnLayout extends StatelessWidget {
  final Widget leftSidebar;
  final Widget mainContent;
  final Widget rightSidebar;
  final double minMainContentWidth;
  final double maxMainContentWidth;
  final double leftSidebarWidth;
  final double rightSidebarWidth;

  const ThreeColumnLayout({
    super.key,
    required this.leftSidebar,
    required this.mainContent,
    required this.rightSidebar,
    this.minMainContentWidth = 600,
    this.maxMainContentWidth = 850,
    this.leftSidebarWidth = 280,
    this.rightSidebarWidth = 320,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final minWidthForRightSidebar =
              leftSidebarWidth + minMainContentWidth + rightSidebarWidth;
          final showRightSidebar =
              constraints.maxWidth >= minWidthForRightSidebar;

          final availableWidth =
              constraints.maxWidth -
              leftSidebarWidth -
              (showRightSidebar ? rightSidebarWidth : 0);
          // Desktop layout starts before leftSidebar + minMainContent fits.
          final mainContentWidth = availableWidth.clamp(
            0.0,
            maxMainContentWidth,
          );

          final totalWidth =
              leftSidebarWidth +
              mainContentWidth +
              (showRightSidebar ? rightSidebarWidth : 0);

          return Center(
            child: SizedBox(
              width: totalWidth,
              child: Row(
                children: [
                  SizedBox(width: leftSidebarWidth, child: leftSidebar),
                  SizedBox(width: mainContentWidth, child: mainContent),
                  if (showRightSidebar)
                    SizedBox(width: rightSidebarWidth, child: rightSidebar),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
