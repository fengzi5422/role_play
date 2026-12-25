import 'package:flutter/material.dart';

import '../services/session.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _pending = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_pending) return;
    if (_user.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = '请填写用户名和密码');
      return;
    }
    setState(() {
      _pending = true;
      _error = null;
    });
    try {
      final account = await Session.authenticate(
        _user.text,
        _password.text,
        register: _register,
      );
      if (mounted) Session.current = account;
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = '连接失败，请检查服务地址和网络');
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('夜话', style: theme.textTheme.headlineLarge),
                  const SizedBox(height: 8),
                  Text(_register ? '创建账号，开始你的第一段对话' : '登录后继续你的角色对话'),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _user,
                    enabled: !_pending,
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: '用户名'),
                  ),
                  TextField(
                    controller: _password,
                    enabled: !_pending,
                    obscureText: true,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: '密码',
                      helperText: _register
                          ? '用户名 2 至 32 个字符，密码 6 至 128 个字符'
                          : null,
                    ),
                  ),
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _pending ? null : _submit,
                    child: Text(
                      _pending ? '连接中…' : (_register ? '注册并进入' : '登录'),
                    ),
                  ),
                  TextButton(
                    onPressed: _pending
                        ? null
                        : () => setState(() {
                            _register = !_register;
                            _error = null;
                          }),
                    child: Text(_register ? '已有账号，去登录' : '创建账号'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
