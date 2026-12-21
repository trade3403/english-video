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
  final stt.SpeechToText speech = stt.SpeechToText();
  bool speechAvailable = false, listening = false;
  String speechStatus = '点击麦克风开始语音输入';
  late final SpeakingService service = widget.service ?? (const String.fromEnvironment('ENGFUN_AI_ENDPOINT').isNotEmpty ? HttpSpeakingService(Uri.parse(const String.fromEnvironment('ENGFUN_AI_ENDPOINT'))) : DemoSpeakingService());
  bool sending = false;
  String? serviceError;
  SpeakingAssessment? latestAssessment;
  final messages = <SpeakingMessage>[
    const SpeakingMessage(text: 'Hello! I’m your English practice partner. What would you like to talk about today?', fromUser: false),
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
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  void dispose() { speech.cancel(); controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI口语练习'), actions: [IconButton(tooltip: '清空对话', onPressed: sending ? null : () => setState(() { latestAssessment = null; serviceError = null; messages..clear()..add(const SpeakingMessage(text: 'Hello! I’m your English practice partner. What would you like to talk about today?', fromUser: false)); }), icon: const Icon(Icons.refresh))]),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, children: prompts.map((p) => ActionChip(label: Text(p), onPressed: () => send(p))).toList())),
      if (latestAssessment != null) Card(margin: const EdgeInsets.symmetric(horizontal: 16), child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Expanded(child: Text('口语表达反馈')), Text('${latestAssessment!.score}/100', style: Theme.of(context).textTheme.titleLarge)]),
        Text('词数：${latestAssessment!.wordCount} · 流畅度参考：${latestAssessment!.fluencyScore}/100'),
        for (final note in latestAssessment!.feedback) Text('• $note'),
        const Text('本地文本启发式评估，不代表真实发音准确率。', style: TextStyle(fontSize: 11)),
      ]))),
      if (serviceError != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(serviceError!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      Expanded(child: ListView.builder(reverse: true, padding: const EdgeInsets.all(16), itemCount: messages.length, itemBuilder: (context, index) {
        final message = messages[messages.length - 1 - index];
        return Align(alignment: message.fromUser ? Alignment.centerRight : Alignment.centerLeft, child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: message.fromUser ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)),
          child: Text(message.text),
        ));
      })),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(children: [
        Expanded(child: TextField(controller: controller, textCapitalization: TextCapitalization.sentences, onSubmitted: (_) => send(), decoration: const InputDecoration(hintText: '用英语输入...', border: OutlineInputBorder(), isDense: true))),
        const SizedBox(width: 8),
        IconButton(onPressed: toggleSpeech, tooltip: listening ? '停止语音输入' : '语音输入', icon: Icon(listening ? Icons.mic : Icons.mic_none)),
        IconButton.filled(onPressed: sending ? null : () => send(), icon: sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send)),
      ]))),
      Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('$speechStatus · AI服务状态', style: const TextStyle(fontSize: 11))),
    ]),
  );
}
