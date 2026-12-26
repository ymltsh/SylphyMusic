import 'package:flutter/material.dart';

/// A popup is not an opaque page: the route below it remains painted and its
/// overlay entries keep their tickers enabled. Don't use isCurrent alone for
/// bitmap leases, visual clocks or read-only UI models. Actual actions must
/// still verify the current route and their existing session/permission gates.
///
/// A current route may intentionally mute tickers (e.g. a static preview);
/// this doesn't make its image resources invisible.
bool pluginSurfaceVisible(BuildContext context) {
  final tickersEnabled = TickerMode.of(context);
  final current = ModalRoute.isCurrentOf(context);
  return tickersEnabled || current == true;
}
