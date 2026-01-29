import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sms_advanced/sms_advanced.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Auto SMS Cleaner',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _outputController = TextEditingController();
  late SmsReceiver receiver;

  // 🔴 PUT YOUR OWN TELEGRAM BOT DETAILS
  static const String botToken = 'PUT_YOUR_BOT_TOKEN_HERE';
  static const String chatId = 'PUT_YOUR_CHAT_ID_HERE';

  @override
  void initState() {
    super.initState();
    receiver = SmsReceiver();
    initSmsListener();
  }

  void initSmsListener() {
    receiver.onSmsReceived!.listen((SmsMessage msg) {
      final sender = msg.address ?? '';

      if (sender != 'KaPartner') return;

      final body = msg.body ?? '';
      final cleaned = rewriteMessage(body);

      _outputController.text = cleaned;

      Clipboard.setData(ClipboardData(text: cleaned));
      sendToTelegram(cleaned);
      showFloating(cleaned);
    });
  }

  String rewriteMessage(String text) {
    text = text.replaceAll(
        'If you did not perform this, please call *333.', '');
    text = text.replaceAll(RegExp(r'ONLY P50 \\([0-9.]+\\)'), '');
    text = text.replaceAll(RegExp(r'P50 \\([0-9.]+\\)'), '');

    final regex = RegExp(
      r'(\\d{2}/\\d{2})\\s+(\\d{2}:\\d{2})\\s+:\\s+(\\d+) has loaded (.*?) to (\\d+).*?Ref: (\\w+)',
      caseSensitive: false,
    );

    final match = regex.firstMatch(text);

    if (match == null) return 'Invalid SMS format';

    return '${match.group(1)} ${match.group(2)} : ${match.group(3)} has loaded ${match.group(4)} to ${match.group(5)}. Ref: ${match.group(6)}';
  }

  Future<void> sendToTelegram(String msg) async {
    final url = 'https://api.telegram.org/bot$botToken/sendMessage';

    await http.post(Uri.parse(url), body: {
      'chat_id': chatId,
      'text': msg,
    });
  }

  Future<void> showFloating(String text) async {
    if (!await FlutterOverlayWindow.isPermissionGranted()) {
      await FlutterOverlayWindow.requestPermission();
    }

    await FlutterOverlayWindow.showOverlay(
      enableDrag: true,
      height: 130,
      width: WindowSize.matchParent,
      alignment: OverlayAlignment.topCenter,
      overlayTitle: 'Cleaned SMS',
      overlayContent: text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Auto SMS Cleaner')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('Last Cleaned Message:'),
            const SizedBox(height: 8),
            TextField(
              controller: _outputController,
              maxLines: 4,
              readOnly: true,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            const Text('Waiting for SMS from KaPartner...'),
          ],
        ),
      ),
    );
  }
}
