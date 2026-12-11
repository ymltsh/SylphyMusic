import 'package:flutter/material.dart';

import '../plugins/plugin_configuration.dart';
import '../plugins/plugin_store.dart';
import 'plugin_ui_components.dart';

class PluginConfigurationDialog extends StatefulWidget {
  const PluginConfigurationDialog({super.key, required this.plugin});
  final InstalledPlugin plugin;

  @override
  State<PluginConfigurationDialog> createState() => _PluginConfigurationDialogState();
}

class _PluginConfigurationDialogState extends State<PluginConfigurationDialog> {
  final _form = GlobalKey<FormState>();
  late final _values = PluginConfigField.resolve(
    widget.plugin.manifest.configuration, widget.plugin.values,
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.plugin.manifest.name + ' · 配置'),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PluginSettingFields(
                fields: widget.plugin.manifest.configuration,
                values: _values,
                changed: () => setState(() {}),
              ),
              const Text('配置以普通文本保存在本机，请勿填写秘密凭据。'),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
      FilledButton(
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          _form.currentState!.save();
          Navigator.pop(context, Map<String, Object?>.of(_values));
        },
        child: const Text('保存'),
      ),
    ],
  );
}
