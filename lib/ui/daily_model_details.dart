import 'package:flutter/material.dart';

import '../core/daily_model_record.dart';
import '../core/recommendation_models.dart';
import 'llm_model_settings_ui.dart';

Future<void> showDailyModelDetails(BuildContext context, DailyMix mix) =>
    showLlmSettingsPanel<void>(
      context,
      title: '本次模型记录',
      content: DailyModelDetails(mix: mix),
    );

class DailyModelDetails extends StatelessWidget {
  const DailyModelDetails({super.key, required this.mix});
  final DailyMix mix;

  @override
  Widget build(BuildContext context) {
    final stages = mix.modelStages;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (stages == null)
          const Text('这批精选没有保存模型记录。换一批后，可以查看新一批的记录。')
        else if (stages.isEmpty)
          const Text('这批精选用本地结果选歌和写信。')
        else ...[
          Text(
            mix.llmSucceeded ? '这次来信由模型生成。' : '这次来信使用了本地文案。',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final stage in stages) _StageDetails(stage: stage),
        ],
      ],
    );
  }
}

class _StageDetails extends StatelessWidget {
  const _StageDetails({required this.stage});
  final DailyModelStage stage;

  @override
  Widget build(BuildContext context) {
    final headline = stage.writing ? '写信（重需求）' : '选歌（轻需求）';
    final result = stage.succeeded
        ? '完成'
        : stage.timedOut
        ? '超时'
        : stage.attempts.isEmpty
        ? '未发送请求'
        : stage.attempts.last.status == 200
        ? '未采用返回结果'
        : '未完成';
    final seconds = (stage.elapsedMs / 1000).toStringAsFixed(1);
    final usage = [
      if (stage.inputTokens != null) '输入 ${stage.inputTokens}',
      if (stage.outputTokens != null) '输出 ${stage.outputTokens}',
      if (stage.totalTokens != null) '合计 ${stage.totalTokens}',
    ];
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(headline, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('$result · $seconds 秒'),
            if (stage.reportedModel case final model?) ...[
              const SizedBox(height: 8),
              SelectableText('服务返回的模型：$model'),
            ],
            if (usage.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Token：${usage.join(' · ')}'),
            ],
            for (var index = 0; index < stage.attempts.length; index++) ...[
              const SizedBox(height: 10),
              _AttemptDetails(attempt: stage.attempts[index], index: index),
            ],
          ],
        ),
      ),
    );
  }
}

class _AttemptDetails extends StatelessWidget {
  const _AttemptDetails({required this.attempt, required this.index});
  final DailyModelAttempt attempt;
  final int index;

  @override
  Widget build(BuildContext context) {
    final type = attempt.backup ? '备用模型' : '主模型';
    final response = attempt.status == null
        ? '未收到响应'
        : 'HTTP ${attempt.status}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('第 ${index + 1} 次 · $type · $response'),
        SelectableText(attempt.model),
      ],
    );
  }
}
