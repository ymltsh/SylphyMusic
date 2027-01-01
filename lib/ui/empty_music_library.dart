import 'package:flutter/material.dart';

import 'design_system/iconography.dart';

/// Shared by the two root tabs before a music source has been configured.
class EmptyMusicLibrary extends StatelessWidget {
  const EmptyMusicLibrary({
    super.key,
    this.footer,
    required this.busy,
    required this.onConnect,
    required this.onFiles,
    required this.onFolder,
    required this.bottomInset,
  });

  final Widget? footer;
  final bool busy;
  final VoidCallback onConnect, onFiles, onFolder;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      bottom: bottomInset == 0,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: LayoutBuilder(
          builder: (context, bounds) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: bounds.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(
                          child: _AlbumMark(home: footer != null),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 52),
                            ),
                            onPressed: busy ? null : onConnect,
                            icon: const SylphyIcon(Icons.dns_outlined),
                            label: const Text('连接服务器'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          children: [
                            TextButton.icon(
                              onPressed: busy ? null : onFiles,
                              icon: const SylphyIcon(Icons.audio_file_outlined),
                              label: const Text('导入文件'),
                            ),
                            TextButton.icon(
                              onPressed: busy ? null : onFolder,
                              icon: const SylphyIcon(Icons.folder_open_rounded),
                              label: const Text('添加文件夹'),
                            ),
                          ],
                        ),
                        if (busy)
                          LinearProgressIndicator(color: colors.primary),
                        if (footer != null) footer!,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AlbumMark extends StatelessWidget {
  const _AlbumMark({required this.home});
  final bool home;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (!home) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: .12),
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: const EdgeInsets.all(23),
          child: SylphyIcon(
            Icons.library_music_rounded,
            size: 46,
            color: colors.primary,
          ),
        ),
      );
    }
    return SizedBox(
      width: 156,
      height: 112,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    colors.onSurface,
                    colors.outline,
                    colors.onSurface,
                    colors.outline,
                    colors.onSurface,
                  ],
                ),
              ),
              alignment: Alignment.center,
              child: CircleAvatar(
                radius: 19,
                backgroundColor: colors.primary,
                child: CircleAvatar(radius: 5, backgroundColor: colors.surface),
              ),
            ),
          ),
          Transform.rotate(
            angle: -.09,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [colors.primaryContainer, colors.primary],
                ),
              ),
              child: SylphyIcon(
                Icons.music_note_rounded,
                size: 58,
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
