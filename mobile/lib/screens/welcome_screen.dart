import 'package:flutter/material.dart';

import '../services/auth_api.dart';
import '../widgets/app_logo.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.auth,
    required this.onRegister,
    required this.onLogin,
  });

  final AuthApi auth;
  final VoidCallback onRegister;
  final VoidCallback onLogin;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  String? _serverStatus;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkServer();
  }

  Future<void> _checkServer() async {
    setState(() {
      _checking = true;
      _serverStatus = null;
    });
    final url = await widget.auth.baseUrl;
    final err = await widget.auth.testConnection();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _serverStatus = err == null ? '服务器连接正常' : err;
    });
    if (err != null && mounted) {
      _serverStatus = '$err\n当前地址：$url';
    }
  }

  Future<void> _editServer() async {
    final url = await widget.auth.baseUrl;
    final controller = TextEditingController(text: url);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('账号服务器'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'http://192.168.1.23:5984',
            border: OutlineInputBorder(),
            helperText: '手机与电脑同一 WiFi；电脑需运行 backend\\run.bat',
          ),
          keyboardType: TextInputType.url,
          autocorrect: false,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
        ],
      ),
    );
    final nextUrl = controller.text.trim();
    controller.dispose();
    if (saved == true && mounted) {
      await widget.auth.setBaseUrl(nextUrl);
      await _checkServer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ok = _serverStatus == '服务器连接正常';
    final statusColor = ok
        ? Colors.green.shade700
        : Theme.of(context).colorScheme.error;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              const AppLogo(size: 96),
              const SizedBox(height: 28),
              Text(
                '航空气象查询',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                '注册后即可查询全球机场 METAR / TAF，'
                '管理关注列表并接收重要天气通知。',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (_checking)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else if (_serverStatus != null)
                Text(
                  _serverStatus!,
                  style: TextStyle(color: statusColor, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              const Spacer(flex: 3),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _checking ? null : widget.onRegister,
                  icon: const Icon(Icons.person_add_outlined),
                  label: const Text('注册进入'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _checking ? null : widget.onLogin,
                  child: const Text('已有账号，登录'),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: _editServer, child: const Text('服务器设置')),
              if (!_checking && !ok)
                TextButton(onPressed: _checkServer, child: const Text('重新检测连接')),
              const SizedBox(height: 8),
              Text(
                '数据来自 AviationWeather.gov，需联网。',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
