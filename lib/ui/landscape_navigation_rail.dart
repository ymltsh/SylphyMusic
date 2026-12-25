import 'package:flutter/material.dart';

import 'design_system/iconography.dart';
import 'design_system/sync_progress_ring.dart';

/// Compact rail for Android landscape: main tabs scroll when height is short,
/// while global actions remain reachable at the bottom without an AppBar.
class LandscapeNavigationRail extends StatelessWidget {
  const LandscapeNavigationRail({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onSearch,
    required this.onSettings,
    this.backgroundColor,
    this.showSyncProgress = false,
  });

  final List<NavigationRailDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onSearch;
  final VoidCallback onSettings;
  final Color? backgroundColor;
  final bool showSyncProgress;

  @override
  Widget build(BuildContext context) {
    final color =
        backgroundColor ??
        NavigationRailTheme.of(context).backgroundColor ??
        Theme.of(context).colorScheme.surface;
    return ColoredBox(
      color: color,
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            Expanded(
              child: NavigationRail(
                minWidth: 72,
                backgroundColor: Colors.transparent,
                selectedIndex: selectedIndex,
                leading: showSyncProgress
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: SyncProgressRing(),
                      )
                    : null,
                onDestinationSelected: onDestinationSelected,
                destinations: destinations,
                // Side icons only: no page titles in landscape.
                labelType: NavigationRailLabelType.none,
                // Short car-head-unit screens must not overflow the rail.
                scrollable: true,
              ),
            ),
            const Divider(height: 1),
            SizedBox.square(
              dimension: 48,
              child: IconButton(
                key: const ValueKey('landscape-search'),
                tooltip: '搜索',
                onPressed: onSearch,
                icon: const SylphyIcon(Icons.search_rounded),
              ),
            ),
            SizedBox.square(
              dimension: 48,
              child: IconButton(
                key: const ValueKey('landscape-settings'),
                tooltip: '设置',
                onPressed: onSettings,
                icon: const SylphyIcon(Icons.settings_rounded),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}
