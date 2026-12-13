import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'design_system/iconography.dart';
import 'package:share_plus/share_plus.dart';

import '../plugins/plugin_store.dart';

const pluginInstallWarning =
    '请安装信任的插件。也可以先分享或保存插件文件，交给 AI 助手分析。';

class PluginPackageExport {
  static String fileName(PluginPackage package) =>
      '${package.manifest.id}-${package.manifest.version}.sylphyplugin';

  static Future<void> save(BuildContext context, PluginPackage package) async {
    final saved = await FilePicker.saveFile(
      dialogTitle: '保存插件文件',
      fileName: fileName(package),
      bytes: package.exportBytes(),
      mimeType: 'application/json',
    );
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('插件文件已保存')),
      );
    }
  }

  static Future<void> share(BuildContext context, PluginPackage package) async {
    if (Platform.isLinux) {
      await save(context, package);
      return;
    }
    final render = context.findRenderObject();
    final origin = render is RenderBox && render.hasSize
        ? render.localToGlobal(Offset.zero) & render.size
        : null;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(package.exportBytes(), mimeType: 'application/json')],
        fileNameOverrides: [fileName(package)],
        title: package.manifest.name,
        sharePositionOrigin: origin,
      ),
    );
  }
}

/// Keeps the approval dialog open when sharing or saving the exact package.
class PluginPackageExportActions extends StatefulWidget {
  const PluginPackageExportActions({super.key, required this.package});
  final PluginPackage package;

  @override
  State<PluginPackageExportActions> createState() => _PluginPackageExportActionsState();
}

class _PluginPackageExportActionsState extends State<PluginPackageExportActions> {
  bool _busy = false;

  Future<void> _run(bool share) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (share) {
        await PluginPackageExport.share(context, widget.package);
      } else {
        await PluginPackageExport.save(context, widget.package);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('无法分享或保存插件文件')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      if (!Platform.isLinux)
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _run(true),
          icon: const SylphyIcon(Icons.share_outlined),
          label: const Text('分享插件'),
        ),
      OutlinedButton.icon(
        onPressed: _busy ? null : () => _run(false),
        icon: const SylphyIcon(Icons.save_alt),
        label: const Text('保存插件'),
      ),
    ],
  );
}
