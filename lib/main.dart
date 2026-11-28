import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

void main() => runApp(const VChatApp());

// ---------------------------------------------------------------- 数据模型

enum ChatMode { demo, server, client }

class ChatConfig {
  final ChatMode mode;
  final bool ipv6;
  final String host;
  final int port;
  final String name;

  const ChatConfig({
    required this.mode,
    required this.ipv6,
    required this.host,
    required this.port,
    required this.name,
  });
}

class Msg {
  final String text;
  final bool mine;
  final bool system;

  const Msg(this.text, {this.mine = false, this.system = false});
}

// ---------------------------------------------------------------- 应用入口

class VChatApp extends StatelessWidget {
  const VChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VChat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF5B8CFF),
        scaffoldBackgroundColor: const Color(0xFF0F1115),
      ),
      home: const HomePage(),
    );
  }
}

// ---------------------------------------------------------------- 首页

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  ChatMode _mode = ChatMode.demo;
  bool _ipv6 = false;
  final TextEditingController _host = TextEditingController(text: '127.0.0.1');
  final TextEditingController _port = TextEditingController(text: '8899');
  final TextEditingController _name = TextEditingController(text: '我');

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    _name.dispose();
    super.dispose();
  }

  void _start() {
    final port = int.tryParse(_port.text.trim()) ?? 8899;
    final config = ChatConfig(
      mode: _mode,
      ipv6: _ipv6,
      host: _host.text.trim(),
      port: port,
      name: _name.text.trim().isEmpty ? '我' : _name.text.trim(),
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatPage(config: config)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('VChat · 虚拟聊天')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _SectionLabel('运行模式'),
          _modeTile(ChatMode.demo, '虚拟演示', '不联网，本地模拟对方自动回复'),
          _modeTile(ChatMode.server, '服务端（等待连接）', '在本机开启 Socket 监听'),
          _modeTile(ChatMode.client, '客户端（连接对方）', '填写对端 IP 与端口'),
          const SizedBox(height: 24),
          const _SectionLabel('协议栈'),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('IPv4')),
              ButtonSegment(value: true, label: Text('IPv6')),
            ],
            selected: {_ipv6},
            onSelectionChanged: (s) {
              setState(() {
                _ipv6 = s.first;
                if (_mode == ChatMode.client) {
                  _host.text = _ipv6 ? '::1' : '127.0.0.1';
                }
              });
            },
          ),
          const SizedBox(height: 24),
          const _SectionLabel('参数'),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: '昵称'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _port,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: '端口'),
          ),
          if (_mode == ChatMode.client) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _host,
              decoration: InputDecoration(
                labelText: '对端地址',
                hintText: _ipv6
                    ? '如 fe80::1 或 ::1'
                    : '如 192.168.1.20 或 127.0.0.1',
              ),
            ),
          ],
          const SizedBox(height: 32),
          FilledButton(
            onPressed: _start,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: const Text('开始聊天'),
          ),
          const SizedBox(height: 16),
          Text(
            _mode == ChatMode.server
                ? '本机监听地址：${_ipv6 ? 'ip6-any (::)' : 'ip4-any (0.0.0.0)'} : ${_port.text}'
                : '提示：两台设备需在同一局域网，或直接用本机自环测试。',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _modeTile(ChatMode mode, String title, String desc) {
    final selected = _mode == mode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _mode = mode),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? const Color(0xFF1D2740) : const Color(0xFF171A21),
            border: Border.all(
              color: selected ? const Color(0xFF5B8CFF) : const Color(0xFF262B36),
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? const Color(0xFF5B8CFF) : Colors.white38,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(desc,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.white54)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
            fontSize: 12, letterSpacing: 2, color: Colors.white38),
      ),
    );
  }
}

// ---------------------------------------------------------------- 聊天页

class ChatPage extends StatefulWidget {
  final ChatConfig config;

  const ChatPage({super.key, required this.config});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final List<Msg> _msgs = [];
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  ServerSocket? _server;
  final List<Socket> _clients = [];
  Socket? _peer;
  String _status = '初始化中…';
  Timer? _demoTimer;

  ChatConfig get cfg => widget.config;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    switch (cfg.mode) {
      case ChatMode.demo:
        _status = '虚拟演示';
        _add(const Msg('已进入虚拟演示模式，这里不需要任何网络。', system: true));
        _add(const Msg('你好，我是模拟的对方，随便聊聊吧 👋'));
        break;
      case ChatMode.server:
        await _startServer();
        break;
      case ChatMode.client:
        await _connect();
        break;
    }
    if (mounted) setState(() {});
  }

  Future<void> _startServer() async {
    try {
      final bind = cfg.ipv6 ? InternetAddress.anyIPv6 : InternetAddress.anyIPv4;
      _server = await ServerSocket.bind(bind, cfg.port, v6Only: false);
      _status = '监听中：${cfg.ipv6 ? '::' : '0.0.0.0'}:${cfg.port}';
      _add(const Msg('服务端已启动，等待对方连接…', system: true));

      _server!.listen((socket) {
        _clients.add(socket);
        _add(Msg(
          '对方已连接：${socket.remoteAddress.address}:${socket.remotePort}',
          system: true,
        ));
        socket.listen(
          (data) {
            final text = String.fromCharCodes(data).trim();
            if (text.isNotEmpty) _add(Msg(text));
          },
          onDone: () {
            _clients.remove(socket);
            _add(const Msg('对方已断开', system: true));
          },
          onError: (Object e) {
            _add(Msg('连接异常：$e', system: true));
          },
        );
      });
    } catch (e) {
      _status = '启动失败';
      _add(Msg('端口监听失败：$e', system: true));
    }
  }

  Future<void> _connect() async {
    try {
      _peer = await Socket.connect(
        cfg.host,
        cfg.port,
        timeout: const Duration(seconds: 6),
      );
      _status = '已连接 ${cfg.host}:${cfg.port}';
      _add(Msg('已连接到 ${cfg.host}:${cfg.port}', system: true));
      _peer!.listen(
        (data) {
          final text = String.fromCharCodes(data).trim();
          if (text.isNotEmpty) _add(Msg(text));
        },
        onDone: () => _add(const Msg('对方已断开', system: true)),
        onError: (Object e) => _add(Msg('连接异常：$e', system: true)),
      );
    } catch (e) {
      _status = '连接失败';
      _add(Msg('连接失败：$e', system: true));
    }
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();

    switch (cfg.mode) {
      case ChatMode.demo:
        _add(Msg(text, mine: true));
        _demoReply(text);
        break;
      case ChatMode.server:
        _add(Msg(text, mine: true));
        for (final c in _clients) {
          try {
            c.write(text);
          } catch (_) {}
        }
        if (_clients.isEmpty) {
          _add(const Msg('当前没有客户端连接，消息未送达', system: true));
        }
        break;
      case ChatMode.client:
        _add(Msg(text, mine: true));
        try {
          _peer?.write(text);
        } catch (e) {
          _add(Msg('发送失败：$e', system: true));
        }
        break;
    }
  }

  void _demoReply(String text) {
    _demoTimer?.cancel();
    _demoTimer = Timer(const Duration(milliseconds: 900), () {
      const replies = [
        '这句我记下了 ✍️',
        '嗯嗯，继续讲。',
        '好的，那我们接着说。',
        '收到，有道理。',
      ];
      final pick = replies[text.length % replies.length];
      if (mounted) _add(Msg(pick));
    });
  }

  void _add(Msg m) {
    if (!mounted) {
      _msgs.add(m);
      return;
    }
    setState(() => _msgs.add(m));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _demoTimer?.cancel();
    _server?.close();
    for (final c in _clients) {
      c.destroy();
    }
    _peer?.destroy();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${cfg.name} · ${cfg.mode == ChatMode.demo ? '演示' : (cfg.ipv6 ? 'IPv6' : 'IPv4')}',
              style: const TextStyle(fontSize: 16),
            ),
            Text(_status,
                style: const TextStyle(fontSize: 11, color: Colors.white54)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              itemCount: _msgs.length,
              itemBuilder: (_, i) => _bubble(_msgs[i]),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: Color(0xFF14171E),
                border: Border(top: BorderSide(color: Color(0xFF232833))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: '输入消息…',
                        filled: true,
                        fillColor: const Color(0xFF1B2029),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(Msg m) {
    if (m.system) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Text(
            m.text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: Colors.white38),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment:
            m.mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!m.mine)
            const CircleAvatar(
              radius: 15,
              backgroundColor: Color(0xFF2A3140),
              child: Icon(Icons.person, size: 17, color: Colors.white54),
            ),
          if (!m.mine) const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: const BoxConstraints(maxWidth: 280),
              decoration: BoxDecoration(
                color: m.mine ? const Color(0xFF2C6BED) : const Color(0xFF1E2330),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(m.mine ? 16 : 4),
                  bottomRight: Radius.circular(m.mine ? 4 : 16),
                ),
              ),
              child: Text(
                m.text,
                style: const TextStyle(fontSize: 14.5, height: 1.35),
              ),
            ),
          ),
          if (m.mine) const SizedBox(width: 8),
          if (m.mine)
            const CircleAvatar(
              radius: 15,
              backgroundColor: Color(0xFF3A4C78),
              child: Icon(Icons.person, size: 17),
            ),
        ],
      ),
    );
  }
}
