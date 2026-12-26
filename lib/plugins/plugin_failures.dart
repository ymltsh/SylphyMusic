import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'plugin_host.dart';

/// Attach only host-defined paths and messages; never include source text,
/// downloaded URLs, filesystem paths, credentials or guest stack traces.
T pluginFormatAt<T>(String field, T Function() parse) {
  try {
    return parse();
  } on FormatException catch (error) {
    throw FormatException('$field：${pluginFormatReason(error)}');
  }
}

String pluginFormatReason(FormatException error) {
  final text = error.message;
  if (text.length <= 512 &&
      RegExp(r'[\u4e00-\u9fff]').hasMatch(text) &&
      !RegExp(r'[\x00-\x1f\x7f]').hasMatch(text) &&
      !text.contains('://')) {
    return text;
  }
  return error.offset == null
      ? '格式或编码无效'
      : '格式或编码无效（位置 ${error.offset}）';
}

Object? decodePluginJson(List<int> bytes, String field) =>
    pluginFormatAt(field, () => jsonDecode(utf8.decode(bytes)));

String pluginFailureMessage(Object error) {
  if (error is FormatException) return pluginFormatReason(error);
  if (error is TimeoutException) return '操作超时，请检查连接后重试。';
  if (error is HandshakeException) return 'HTTPS 安全连接失败。';
  if (error is SocketException || error is HttpException) return '网络连接失败。';
  if (error is FileSystemException) return '插件文件读取或保存失败，请检查文件和可用存储空间。';
  if (error is StateError) {
    final message = error.message;
    if (message == 'manifest_command_missing') return '脚本未注册清单声明的命令。';
    if (message.length <= 160 && RegExp(r'[\u4e00-\u9fff]').hasMatch(message) &&
        !message.contains('://') && !RegExp(r'[\x00-\x1f\x7f]').hasMatch(message)) {
      return message;
    }
  }
  if (error is PluginException) {
    final code = error.code;
    if (RegExp(r'^http_[0-9]{3}$').hasMatch(code)) {
      return '服务器返回 HTTP ${code.substring(5)}。';
    }
    return switch (code) {
      'catalog_key_invalid' => '仓库签名公钥无效。',
      'catalog_signature_invalid' => '仓库签名验证失败。',
      'download_too_large' => '下载文件超过大小限制。',
      'package_digest_mismatch' => '安装包 SHA-256 与仓库记录不一致。',
      'release_manifest_mismatch' => '安装包身份、名称或版本与仓库记录不一致。',
      'incompatible_release' => '插件 API 版本不兼容或下载地址与仓库记录不一致。',
      'permission_denied' => '插件未获得所需权限。',
      'manifest_service_missing' => '脚本未注册清单声明的服务。',
      'manifest_page_missing' => '脚本未注册清单声明的页面。',
      'manifest_component_missing' => '脚本未注册清单声明的组件。',
      'manifest_source_provider_missing' => '脚本未注册清单声明的音源。',
      'manifest_source_action_missing' => '脚本未注册清单声明的音源操作。',
      'cancelled' => '操作已取消。',
      'timeout' => '插件执行超时。',
      'target_unavailable' => '播放目标不可用。',
      _ => '插件操作失败（${RegExp(r'^[a-z0-9_]{1,64}$').hasMatch(code) ? code : 'runtime_error'}）。',
    };
  }
  return '操作失败（${error.runtimeType}），请检查诊断信息。';
}
