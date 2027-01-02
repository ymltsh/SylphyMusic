import 'package:flutter/material.dart';

import 'design_system/iconography.dart';
import 'recommendation_delivery.dart';

/// Home actions when there are no songs available.
class EmptyMusicLibrary extends StatelessWidget {
  const EmptyMusicLibrary({
    super.key,
    required this.footer,
    required this.busy,
    required this.onConnect,
    required this.onFiles,
    required this.onFolder,
    required this.bottomInset,
  });

  final Widget footer;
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
                        const ExcludeSemantics(child: emptyLibraryArtwork),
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
                        footer,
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
