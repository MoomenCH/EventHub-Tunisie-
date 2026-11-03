import 'package:flutter/material.dart';

/// Layout breakpoints for the responsive behaviour required by the brief:
/// the feed becomes a grid on a tablet and the shell swaps its bottom bar for
/// a navigation rail on a desktop window.
const double kTabletBreakpoint = 700;
const double kDesktopBreakpoint = 1024;

/// Fixed cell height of the feed grid: the card is made of a 138 px artwork
/// plus two meta rows, so it never clips inside a cell.
const double kFeedCellExtent = 322;

class Breakpoints {
  const Breakpoints._();

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static bool isTablet(BuildContext context) =>
      width(context) >= kTabletBreakpoint;

  static bool isDesktop(BuildContext context) =>
      width(context) >= kDesktopBreakpoint;

  /// Columns of the event feed for a given available width.
  static int columnsFor(double width) {
    if (width >= 1500) return 4;
    if (width >= kDesktopBreakpoint) return 3;
    if (width >= kTabletBreakpoint) return 2;
    return 1;
  }

  static int feedColumns(BuildContext context) => columnsFor(width(context));
}

/// Keeps a single-column page readable on a wide window instead of stretching
/// every card to the full screen width.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, this.maxWidth = 760, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Grid delegate for the feed: [columns] comes from
/// [Breakpoints.columnsFor] of the width the list actually has.
SliverGridDelegate feedGridDelegate(int columns) {
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
    mainAxisExtent: kFeedCellExtent,
  );
}
