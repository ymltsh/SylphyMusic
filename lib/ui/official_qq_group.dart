import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// One source of truth for About and plugin submissions.
class OfficialQqGroup {
  static const number = '1130281898';

  static Uri get cardUri => Uri(
    scheme: 'mqqapi',
    host: 'card',
    path: '/show_pslcard',
    queryParameters: const {
      'src_type': 'internal',
      'version': '1',
      'uin': number,
      'card_type': 'group',
      'source': 'qrcode',
    },
  );

  // QQ's HTTPS group-info share page is a fallback on desktop and when
  // the native scheme is unavailable. Opening a page is not joining a group.
  static Uri get webUri => Uri.https(
    'qun.qq.com',
    '/universal-share/share',
    {
      'ac': '1',
      'svctype': '5',
      'tempid': 'h5_group_info',
      'busi_data': base64Encode(utf8.encode(jsonEncode({'groupCode': number}))),
    },
  );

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
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        if (await launchUrl(cardUri, mode: LaunchMode.externalApplication)) return;
      } catch (_) {
        // No handler or the installed QQ version does not support this scheme.
      }
    }
    if (!context.mounted) return;
    try {
      if (await launchUrl(webUri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Keep the group number available even if neither link can be opened.
    }
    if (!context.mounted) return;
    await copy(context);
  }
}
