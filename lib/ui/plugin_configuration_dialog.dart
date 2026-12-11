import 'package:flutter/material.dart';

import '../plugins/plugin_configuration.dart';
import '../plugins/plugin_store.dart';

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

  Widget _field(PluginConfigField field) {
    final current = _values[field.key];
    switch (field.type) {
      case 'boolean':
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(field.label),
          value: current as bool,
          onChanged: (value) => setState(() => _values[field.key] = value),
        );
      case 'select':
        return DropdownButtonFormField<String>(
          initialValue: current as String,
          decoration: InputDecoration(labelText: field.label),
          items: [
            for (final entry in field.options.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          isExpanded: true,
          onChanged: (value) {
            if (value != null) _values[field.key] = value;
          },
        );
      default:
        final integer = field.type == 'integer';
        return TextFormField(
          initialValue: current.toString(),
          decoration: InputDecoration(labelText: field.label),
          maxLength: integer ? 11 : 2048,
          keyboardType: integer
              ? const TextInputType.numberWithOptions(signed: true)
              : TextInputType.text,
          validator: (value) => field.accepts(
            integer ? int.tryParse(value ?? '') : value,
          ) ? null : '无效值',
          onSaved: (value) => _values[field.key] =
              integer ? int.tryParse(value ?? '') : value,
        );
    }
  }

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
              for (final field in widget.plugin.manifest.configuration)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _field(field),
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
