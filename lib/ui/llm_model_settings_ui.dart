import 'package:flutter/material.dart';

import '../services/api_settings.dart' show ApiSettings, SavedLlmModel;
import 'design_system/adaptive_collapsing_chrome.dart';
import 'settings_controls.dart';

/// Use the phone's full width; keep a bounded surface on larger windows.
Future<T?> showLlmSettingsPanel<T>(
  BuildContext context, {
  required String title,
  required Widget content,
}) {
  if (MediaQuery.sizeOf(context).width < 600) {
    return Navigator.of(context).push<T>(
      MaterialPageRoute<T>(
        fullscreenDialog: true,
        builder: (context) => Scaffold(
          appBar: sylphyGradientAppBar(
            title: Text(title),
            leading: settingsBackButton(context),
          ),
          body: SafeArea(top: false, child: content),
        ),
      ),
    );
  }
  return showDialog<T>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 576,
        height: 600,
        child: Column(
          children: [
            ListTile(
              title: Text(title, style: Theme.of(context).textTheme.titleLarge),
              trailing: IconButton(
                tooltip: '关闭',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ),
            const Divider(height: 1),
            Expanded(child: content),
          ],
        ),
      ),
    ),
  );
}

String llmModelDescription(SavedLlmModel item) {
  final url = Uri.parse(item.endpoint.url);
  final host = url.hasPort ? '${url.host}:${url.port}' : url.host;
  return item.name.isEmpty ? host : '${item.endpoint.model} · $host';
}

Future<String?> showLlmModelPicker(
  BuildContext context, {
  required String title,
  required List<SavedLlmModel> models,
  required String? selectedId,
  required String? disabledId,
  required bool backup,
  String? resetLabel,
  String? helperText,
}) => showLlmSettingsPanel<String>(
  context,
  title: title,
  content: Builder(
    builder: (context) => ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      itemCount: models.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          if (!backup && models.isNotEmpty && helperText == null) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(
              models.isEmpty
                  ? '请先在「模型管理」添加模型。'
                  : (helperText ?? '切换备用时，请求会发给所选模型的服务。'),
            ),
          );
        }
        if (index == 1) {
          return ListTile(
            title: Text(resetLabel ?? (backup ? '不使用备用模型' : '不选择主模型')),
            selected: selectedId == null,
            trailing: selectedId == null ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(context, ''),
          );
        }
        final item = models[index - 2];
        final selected = item.id == selectedId;
        final enabled = item.id != disabledId;
        return ListTile(
          key: ValueKey('llm-model-option-${item.id}'),
          title: Text(item.label),
          subtitle: Text(llmModelDescription(item)),
          enabled: enabled,
          selected: selected,
          trailing: selected ? const Icon(Icons.check) : null,
          onTap: enabled ? () => Navigator.pop(context, item.id) : null,
        );
      },
    ),
  ),
);

class LlmModelEdit {
  const LlmModelEdit({
    required this.name,
    required this.url,
    required this.model,
    required this.token,
    required this.clearToken,
  });
  final String name, url, model, token;
  final bool clearToken;
}

Future<LlmModelEdit?> showLlmModelEditor(
  BuildContext context, {
  SavedLlmModel? initial,
}) => showLlmSettingsPanel<LlmModelEdit>(
  context,
  title: initial == null ? '添加模型' : '编辑模型',
  content: _LlmModelEditor(initial: initial),
);

class _LlmModelEditor extends StatefulWidget {
  const _LlmModelEditor({required this.initial});
  final SavedLlmModel? initial;

  @override
  State<_LlmModelEditor> createState() => _LlmModelEditorState();
}

class _LlmModelEditorState extends State<_LlmModelEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _url = TextEditingController(text: widget.initial?.endpoint.url);
  late final _model = TextEditingController(
    text: widget.initial?.endpoint.model,
  );
  final _token = TextEditingController();
  bool _clearToken = false;

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _model.dispose();
    _token.dispose();
    super.dispose();
  }

  String? _validate(String? value, String Function(String) validate) {
    try {
      validate(value ?? '');
      return null;
    } on FormatException catch (error) {
      return '${error.message}';
    }
  }

  void _submit() {
    if (_form.currentState?.validate() != true) return;
    Navigator.pop(
      context,
      LlmModelEdit(
        name: _name.text,
        url: _url.text,
        model: _model.text,
        token: _token.text,
        clearToken: _clearToken,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: '显示名称（可选）'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: '接口地址',
                    helperText: '填完整的 Chat Completions 地址',
                    helperMaxLines: 3,
                    errorMaxLines: 3,
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? '请输入接口地址'
                      : _validate(value, ApiSettings.validateLlmUrl),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _model,
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: '模型 ID',
                    errorMaxLines: 3,
                  ),
                  validator: (value) =>
                      _validate(value, ApiSettings.validateLlmModel),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _token,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  enabled: !_clearToken,
                  decoration: InputDecoration(
                    labelText: 'API Key（可选）',
                    helperText: widget.initial?.endpoint.keyId != null
                        ? '地址不变时留空保留密钥'
                        : '本地模型可能不需要密钥',
                    helperMaxLines: 3,
                  ),
                ),
                if (widget.initial?.endpoint.keyId != null)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('清除现有密钥'),
                    value: _clearToken,
                    onChanged: (value) =>
                        setState(() => _clearToken = value ?? false),
                  ),
              ],
            ),
          ),
        ),
      ),
      const Divider(height: 1),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: FilledButton(onPressed: _submit, child: const Text('保存')),
      ),
    ],
  );
}
