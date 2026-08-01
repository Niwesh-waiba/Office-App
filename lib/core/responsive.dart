import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Layout breakpoints for the adaptive (mobile ↔ desktop web) UI.
///
/// The shell swaps the bottom nav bar for a side rail at [rail]; individual
/// screens switch to multi-column layouts at [twoColumn] of *content* width
/// (i.e. inside the rail), and all feeds are capped so cards never stretch
/// across a full desktop monitor.
abstract final class Breakpoints {
  /// At and above this window width the shell shows a side rail.
  static const double rail = 880;

  /// At and above this content width, screens may use two-column layouts.
  static const double twoColumn = 960;

  /// Max width for single-column feeds (dashboard column, plans list…).
  static const double feed = 720;

  /// Max width for wide two-column screens.
  static const double wide = 1200;

  static bool hasRail(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= rail;
}

/// Scroll-view padding that visually caps content at [maxWidth] + gutters.
///
/// Use this as the `padding:` of a full-width ListView instead of wrapping
/// the list in a ConstrainedBox: the scrollable then spans the whole pane, so
/// mouse-wheel input over the side gutters still scrolls and the web
/// scrollbar hugs the window edge instead of floating mid-screen.
EdgeInsets frameInsets(
  double paneWidth, {
  double maxWidth = Breakpoints.wide,
  double horizontal = 20,
  double top = 4,
  double bottom = 120,
}) {
  final h = math.max(horizontal, (paneWidth - maxWidth) / 2 + horizontal);
  return EdgeInsets.fromLTRB(h, top, h, bottom);
}

/// [FloatingActionButtonLocation.endFloat], shifted inward by the frame
/// gutter so the FAB hugs the width-capped content column instead of
/// drifting to the corner of an ultra-wide window.
class FrameFabLocation extends FloatingActionButtonLocation {
  const FrameFabLocation({this.maxWidth = Breakpoints.wide});

  final double maxWidth;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final base =
        FloatingActionButtonLocation.endFloat.getOffset(scaffoldGeometry);
    final gutter =
        math.max(0.0, (scaffoldGeometry.scaffoldSize.width - maxWidth) / 2);
    return Offset(base.dx - gutter, base.dy);
  }
}
