import 'package:flutter/material.dart';
import 'data/auth_service.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key, required this.auth});
  final AuthService auth;
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final nickname = TextEditingController();
  final timezone = TextEditingController();
  String level = 'A2';
  UserProfile? profile;
  bool registering = false;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.auth.api.tokens.accessToken != null) {
      busy = true;
      _load();
    }
  }

  void install(UserProfile value) {
    profile = value;
    nickname.text = value.nickname;
    timezone.text = value.timezone;
    level = value.level;
  }

  Future<void> _load() async {
    try {
      final value = await widget.auth.profile();
      if (mounted) setState(() => install(value));
    } catch (_) {
      if (mounted) setState(() => error = '读取资料失败，请重试');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => error = '操作失败，请检查网络或账户信息');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    nickname.dispose();
    timezone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(child: ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('个人中心', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      if (widget.auth.api.tokens.accessToken == null) ...[
        TextField(controller: email, enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: '邮箱')),
        TextField(controller: password, enabled: !busy, obscureText: true,
            decoration: const InputDecoration(labelText: '密码')),
        if (registering) TextField(controller: nickname, enabled: !busy,
            decoration: const InputDecoration(labelText: '昵称')),
        FilledButton(onPressed: busy ? null : () => run(() async {
          if (registering) {
            await widget.auth.register(email.text.trim(), password.text, nickname.text.trim());
            if (mounted) setState(() => registering = false);
          } else {
            await widget.auth.login(email.text.trim(), password.text);
            final value = await widget.auth.profile();
            if (mounted) setState(() => install(value));
          }
          if (mounted) password.clear();
        }), child: Text(registering ? '注册' : '登录')),
        TextButton(onPressed: busy ? null : () => setState(() {
          registering = !registering;
          error = null;
        }), child: Text(registering ? '返回登录' : '创建账户')),
      ] else ...[
        if (profile != null) ...[
          Text(profile!.email),
          TextField(controller: nickname, enabled: !busy,
              decoration: const InputDecoration(labelText: '昵称')),
          DropdownButton<String>(value: ['A1','A2','B1','B2','C1','C2'].contains(level) ? level : null,
              items: ['A1','A2','B1','B2','C1','C2'].map((v) =>
                  DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: busy ? null : (v) { if (v != null) setState(() => level = v); }),
          TextField(controller: timezone, enabled: !busy,
              decoration: const InputDecoration(labelText: '时区')),
          FilledButton(onPressed: busy ? null : () => run(() async {
            final value = await widget.auth.updateProfile(nickname: nickname.text.trim(),
                level: level, timezone: timezone.text.trim());
            if (mounted) setState(() => install(value));
          }), child: const Text('保存资料')),
        ],
        TextButton(onPressed: busy ? null : () => run(() async {
          await widget.auth.refresh();
          final value = await widget.auth.profile();
          if (mounted) setState(() => install(value));
        }), child: const Text('刷新会话')),
        TextButton(onPressed: busy ? null : () => run(() async {
          try { await widget.auth.logout(); }
          finally { if (mounted) setState(() { profile = null; password.clear(); }); }
        }), child: const Text('退出登录')),
      ],
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      const Text('账户服务模式 · 学习内容仍在逐步对接'),
    ],
  ));
}
