import 'package:flutter/material.dart';

import '../plugins/plugin_configuration.dart';
import '../plugins/plugin_ui.dart';

/// Shared native form controls; each caller still owns its form and persistence.
class PluginSettingFields extends StatelessWidget {
  const PluginSettingFields({
    super.key, required this.fields, required this.values,
    this.busy = false, this.changed,
  });
  final List<PluginConfigField> fields;
  final Map<String, Object?> values;
  final bool busy;
  final VoidCallback? changed;

  Widget _field(PluginConfigField field) {
    final current = values[field.key];
    if (field.type == 'boolean') {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(field.label),
        value: current as bool,
        onChanged: busy ? null : (value) {
          values[field.key] = value;
          changed?.call();
        },
      );
    }
    if (field.type == 'select') {
      return DropdownButtonFormField<String>(
        initialValue: current as String,
        isExpanded: true,
        decoration: InputDecoration(labelText: field.label),
        items: [
          for (final entry in field.options.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: busy ? null : (value) {
          if (value != null) {
            values[field.key] = value;
            changed?.call();
          }
        },
      );
    }
    final integer = field.type == 'integer';
    return TextFormField(
      initialValue: current.toString(),
      enabled: !busy,
      decoration: InputDecoration(labelText: field.label, counterText: ''),
      maxLength: integer ? 11 : 2048,
      keyboardType: integer
          ? const TextInputType.numberWithOptions(signed: true)
          : TextInputType.text,
      validator: (value) => field.accepts(
          integer ? int.tryParse(value ?? '') : value) ? null : '无效值',
      onChanged: (_) => changed?.call(),
      onSaved: (value) => values[field.key] =
          integer ? int.tryParse(value ?? '') : value,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final field in fields)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: _field(field)),
    ],
  );
}

Color _toneColor(ColorScheme scheme, String tone) => switch (tone) {
  'success' => scheme.primary,
  'warning' => scheme.tertiary,
  'error' => scheme.error,
  _ => scheme.onSurfaceVariant,
};

IconData _toneIcon(String tone) => switch (tone) {
  'success' => Icons.check_circle_outline,
  'warning' => Icons.warning_amber_rounded,
  'error' => Icons.error_outline,
  _ => Icons.info_outline,
};

/// A common key/value row, also used for host-owned live route status.
class PluginStatusRow extends StatelessWidget {
  const PluginStatusRow({
    super.key, required this.label, required this.value,
    this.tone = 'neutral', this.showIcon = true,
  });
  final String label, value, tone;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final color = _toneColor(Theme.of(context).colorScheme, tone);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (showIcon) ...[
                Icon(_toneIcon(tone), color: color, size: 18),
                const SizedBox(width: 6),
              ],
              Flexible(child: Text(value, textAlign: TextAlign.end,
                  style: TextStyle(color: color))),
            ],
          ),
        ),
      ],
    );
  }
}

class PluginPresentationBlock extends StatelessWidget {
  const PluginPresentationBlock({super.key, required this.block});
  final PluginUiBlock block;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _toneColor(theme.colorScheme, block.tone);
    return switch (block.type) {
      'section' => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(block.label, style: theme.textTheme.titleMedium),
      ),
      'status' => PluginStatusRow(label: block.label, value: block.value, tone: block.tone),
      'keyValue' => PluginStatusRow(label: block.label, value: block.value, showIcon: false),
      'notice' => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_toneIcon(block.tone), color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(block.value)),
        ],
      ),
      'progress' => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PluginStatusRow(label: block.label,
              value: '${(block.progress! * 100).round()}%', showIcon: false),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: block.progress, semanticsLabel: block.label),
        ],
      ),
      'divider' => const Divider(),
      _ => const SizedBox.shrink(),
    };
  }
}
