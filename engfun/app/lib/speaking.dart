import 'package:flutter/material.dart';

class SpeakingMessage {
  const SpeakingMessage({required this.text, required this.fromUser});
  final String text;
  final bool fromUser;
}

class SpeakingPage extends StatefulWidget {
  const SpeakingPage({super.key});
  @override
  State<SpeakingPage> createState() => _SpeakingPageState();
}

class _SpeakingPageState extends State<SpeakingPage> {
  final controller = TextEditingController();
  final messages = <SpeakingMessage>[
    const SpeakingMessage(text: 'Hello! I’m your English practice partner. What would you like to talk about today?', fromUser: false),
  ];
  static const prompts = ['Introduce yourself', 'Order a coffee', 'Talk about your weekend'];

  String replyFor(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('hello') || lower.contains('hi')) return 'Hi there! Could you tell me a little more about yourself?';
    if (lower.contains('coffee')) return 'Great! How would you like your coffee? You can say, “I’d like a latte, please.”';
    if (lower.contains('weekend')) return 'That sounds interesting! What did you enjoy most about your weekend?';
    return 'Thanks for sharing! Could you add one more detail? Try using a complete English sentence.';
  }

  void send([String? value]) {
    final text = (value ?? controller.text).trim();
    if (text.isEmpty) return;
    setState(() {
      messages.add(SpeakingMessage(text: text, fromUser: true));
      messages.add(SpeakingMessage(text: replyFor(text), fromUser: false));
      controller.clear();
    });
  }

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI口语练习'), actions: [IconButton(tooltip: '清空对话', onPressed: () => setState(() { messages..clear()..add(const SpeakingMessage(text: 'Hello! I’m your English practice partner. What would you like to talk about today?', fromUser: false)); }), icon: const Icon(Icons.refresh))]),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, children: prompts.map((p) => ActionChip(label: Text(p), onPressed: () => send(p))).toList())),
      Expanded(child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: messages.length, itemBuilder: (context, index) {
        final message = messages[index];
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
        IconButton.filled(onPressed: () => send(), icon: const Icon(Icons.send)),
      ]))),
      const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('演示对话 · AI服务及语音识别待接入', style: TextStyle(fontSize: 11))),
    ]),
  );
}
