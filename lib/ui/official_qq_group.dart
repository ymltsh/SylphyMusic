import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// One source of truth for About and plugin submissions.
class OfficialQqGroup {
  static const number = '1130281898';

  static final inviteUri = Uri.parse('https://qm.qq.com/q/htK0HF1wuQ?from=tim');

  static Future<void> copy(BuildContext context) async {
    try {
      await Clipboard.setData(const ClipboardData(text: number));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已复制群号，可在 QQ 中搜索加入')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('复制失败，请手动搜索群号 $number')),
        );
      }
    }
  }

  static Future<void> join(BuildContext context) async {
    try {
      if (await launchUrl(inviteUri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // Fall back to copying the group number.
    }
    if (context.mounted) await copy(context);
  }
}
