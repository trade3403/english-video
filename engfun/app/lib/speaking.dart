import 'package:flutter/material.dart';
import 'speaking_assessment.dart';
import 'speaking_service.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeakingMessage {
  const SpeakingMessage({required this.text, required this.fromUser});
  final String text;
  final bool fromUser;
}

class SpeakingPage extends StatefulWidget {
  const SpeakingPage({super.key, this.service});
  final SpeakingService? service;
  @override
  State<SpeakingPage> createState() => _SpeakingPageState();
}

class _SpeakingPageState extends State<SpeakingPage> {
  final controller = TextEditingController();
  final conversationScroll = ScrollController();
  final stt.SpeechToText speech = stt.SpeechToText();
  bool speechAvailable = false, listening = false;
  String speechStatus = '点击麦克风开始语音输入';
  late final SpeakingService service = widget.service ?? (const String.fromEnvironment('ENGFUN_AI_ENDPOINT').isNotEmpty ? HttpSpeakingService(Uri.parse(const String.fromEnvironment('ENGFUN_AI_ENDPOINT'))) : DemoSpeakingService());
  bool sending = false;
  String? serviceError;
  SpeakingAssessment? latestAssessment;
  final messages = <SpeakingMessage>[
    const SpeakingMessage(text: "Hello! I'm your English practice partner. What would you like to talk about today?", fromUser: false),
  ];
  static const prompts = ['Introduce yourself', 'Order a coffee', 'Talk about your weekend'];


  Future<void> toggleSpeech() async {
    if (listening) { await speech.stop(); if (mounted) setState(() { listening = false; speechStatus = '语音输入已停止'; }); return; }
    setState(() => speechStatus = '正在请求麦克风权限…');
    try {
      speechAvailable = await speech.initialize(
        onStatus: (status) { if (mounted) setState(() { listening = status == 'listening'; speechStatus = listening ? '正在聆听…' : '语音状态：$status'; }); },
        onError: (error) { if (mounted) setState(() { listening = false; speechStatus = '语音识别不可用：${error.errorMsg}'; }); },
      );
      if (!mounted) return;
      if (!speechAvailable) { setState(() => speechStatus = '设备不支持语音识别或未授予麦克风权限'); return; }
      await speech.listen(onResult: (result) { if (mounted) setState(() { controller.text = result.recognizedWords; controller.selection = TextSelection.collapsed(offset: controller.text.length); }); }, listenOptions: stt.SpeechListenOptions(partialResults: true, cancelOnError: true, listenMode: stt.ListenMode.dictation));
    } catch (_) { if (mounted) setState(() { listening = false; speechStatus = '无法启动语音识别，请检查麦克风权限'; }); }
  }

  void scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && conversationScroll.hasClients) {
        conversationScroll.jumpTo(conversationScroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> send([String? value]) async {
    final text = (value ?? controller.text).trim();
    if (text.isEmpty || sending) return;
    setState(() {
      messages.add(SpeakingMessage(text: text, fromUser: true));
      latestAssessment = assessSpeaking(text);
      controller.clear();
      sending = true;
      serviceError = null;
    });
    scrollToLatest();
    try {
      final history = messages.map((message) => <String, String>{
        'role': message.fromUser ? 'user' : 'assistant',
        'content': message.text,
      }).toList();
      final reply = await service.reply(history, text);
      if (mounted) setState(() => messages.add(SpeakingMessage(text: reply, fromUser: false)));
    } catch (_) {
      if (mounted) setState(() => serviceError = 'AI 服务暂时不可用，请检查服务地址和网络。');
    } finally {
      if (mounted) { setState(() => sending = false); scrollToLatest(); }
    }
  }

  @override
  void dispose() { speech.cancel(); controller.dispose(); conversationScroll.dispose(); super.dispose(); }

  Widget buildTopics(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('开口练英语', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: colors.onPrimaryContainer, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(service is DemoSpeakingService ? '本地示例对话 · 无需联网' : '外部对话服务 · 连接状态以实际回复为准', style: TextStyle(color: colors.onPrimaryContainer)),
        const SizedBox(height: 8),
        Text('选择练习场景', style: TextStyle(color: colors.onPrimaryContainer, fontWeight: FontWeight.w600)),
        Wrap(spacing: 8, runSpacing: 4, children: prompts.map((p) => ActionChip(label: Text(p), onPressed: sending ? null : () => send(p))).toList()),
      ]),
    );
  }

  Widget buildFeedback(BuildContext context) {
    final assessment = latestAssessment!;
    final colors = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: colors.surfaceContainerLow,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ExpansionTile(
        key: const PageStorageKey('speaking-feedback'),
        leading: Icon(Icons.insights, color: colors.primary),
        title: const Text('口语表达反馈'),
        subtitle: Text('文本参考评分 ${assessment.score}/100'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('词数：${assessment.wordCount} · 流畅度参考：${assessment.fluencyScore}/100'),
          const SizedBox(height: 8),
          for (final note in assessment.feedback) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $note')),
          const Text('本地文本启发式评估，不代表真实发音准确率。', style: TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget buildMessage(BuildContext context, SpeakingMessage message) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: message.fromUser ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(message.fromUser ? Icons.person_outline : Icons.chat_bubble_outline, size: 16, color: colors.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(message.fromUser ? '你' : '英语练习伙伴', style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant)),
        ]),
        const SizedBox(height: 6),
        Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .82),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: message.fromUser ? colors.primaryContainer : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(message.text, style: TextStyle(color: message.fromUser ? colors.onPrimaryContainer : colors.onSurfaceVariant, height: 1.5)),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI口语练习'), actions: [IconButton(tooltip: '清空对话', onPressed: sending ? null : () => setState(() { latestAssessment = null; serviceError = null; messages..clear()..add(const SpeakingMessage(text: "Hello! I'm your English practice partner. What would you like to talk about today?", fromUser: false)); }), icon: const Icon(Icons.refresh))]),
    body: LayoutBuilder(builder: (context, constraints) => Column(children: [
      ConstrainedBox(
        constraints: BoxConstraints(maxHeight: constraints.maxHeight * .36),
        child: SingleChildScrollView(child: buildTopics(context)),
      ),
      Expanded(child: ListView(
        controller: conversationScroll,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        children: [
          for (final message in messages) buildMessage(context, message),
          if (sending) const Padding(padding: EdgeInsets.all(8), child: Text('正在等待回复…')),
          if (latestAssessment != null) buildFeedback(context),
          if (serviceError != null) Padding(padding: const EdgeInsets.all(8), child: Text(serviceError!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ],
      )),
      SafeArea(top: false, child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 8), child: Column(children: [
          Row(children: [
            Expanded(child: TextField(controller: controller, textCapitalization: TextCapitalization.sentences, onSubmitted: (_) => send(), decoration: InputDecoration(hintText: '用英语输入...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)), isDense: true))),
            const SizedBox(width: 4),
            IconButton(onPressed: toggleSpeech, tooltip: listening ? '停止语音输入' : '语音输入', icon: Icon(listening ? Icons.mic : Icons.mic_none)),
            IconButton.filled(tooltip: '发送消息', onPressed: sending ? null : () => send(), icon: sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send)),
          ]),
          const SizedBox(height: 4),
          Text(speechStatus, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        ])),
      )),
    ])),
  );
}
