import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'chunker.dart';

final _plugin = FlutterLocalNotificationsPlugin();
final _nav = GlobalKey<NavigatorState>();
const _iosLimit = 64; // iOS max. függő lokális értesítés

void _showFull(String? text) {
  final ctx = _nav.currentContext;
  if (text == null || ctx == null) return;
  showDialog(
    context: ctx,
    builder: (_) => AlertDialog(
      icon: const Icon(Icons.mail_outline),
      content: SingleChildScrollView(child: Text(text)),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Bezár'))],
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones(); // tz.local marad UTC; abszolút időpontokat ütemezünk
  await _plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('ic_mail'),
      iOS: DarwinInitializationSettings(),
    ),
    onDidReceiveNotificationResponse: (r) => _showFull(r.payload),
  );
  final launch = await _plugin.getNotificationAppLaunchDetails();
  runApp(MaterialApp(
    navigatorKey: _nav,
    theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
    home: Home(launchPayload: launch?.didNotificationLaunchApp == true ? launch!.notificationResponse?.payload : null),
  ));
}

class Home extends StatefulWidget {
  const Home({super.key, this.launchPayload});
  final String? launchPayload;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final _text = TextEditingController();
  final _sender = TextEditingController(text: 'Claude');
  double _minutes = 1;
  double _max = 200;
  String _status = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showFull(widget.launchPayload));
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData('text/plain');
    if (d?.text != null) setState(() => _text.text = d!.text!);
  }

  Future<void> _start() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    final ok = await android?.requestNotificationsPermission() ??
        await ios?.requestPermissions(alert: true, sound: true, badge: true) ??
        false;
    if (!ok) return setState(() => _status = 'Az értesítési engedély kell.');
    await android?.requestExactAlarmsPermission();

    var chunks = chunkText(_text.text, max: _max.round());
    if (chunks.isEmpty) return setState(() => _status = 'Nincs szöveg.');
    final total = chunks.length;
    var note = '';
    if (Platform.isIOS && total > _iosLimit) {
      chunks = chunks.sublist(0, _iosLimit);
      note = ' (iOS: csak az első $_iosLimit megy, a többit külön kell)';
    }

    await _plugin.cancelAll();
    final now = tz.TZDateTime.now(tz.UTC);
    for (var i = 0; i < chunks.length; i++) {
      final first = chunks[i].trimLeft().split('\n').first;
      final title = '✉ ${i + 1}/$total · ${first.length > 40 ? first.substring(0, 40) : first}';
      await _plugin.zonedSchedule(
        i,
        title,
        chunks[i],
        now.add(Duration(seconds: (_minutes * 60).round() * i + 2)),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'mail', 'Email-szerű üzenetek',
            importance: Importance.high,
            priority: Priority.high,
            icon: 'ic_mail',
            subText: _sender.text,
            styleInformation: BigTextStyleInformation(chunks[i], contentTitle: title),
          ),
          iOS: DarwinNotificationDetails(subtitle: _sender.text),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: chunks[i], // koppintásra ebből jelenik meg a teljes szöveg
      );
    }
    setState(() => _status = '${chunks.length} értesítés beütemezve, az utolsó '
        '${((chunks.length - 1) * _minutes).toStringAsFixed(0)} perc múlva.$note');
  }

  Future<void> _stop() async {
    await _plugin.cancelAll();
    setState(() => _status = 'Leállítva.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Üzenetek értesítésben')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: _text, minLines: 6, maxLines: 12, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Illeszd be a szöveget')),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: _paste, icon: const Icon(Icons.content_paste), label: const Text('Vágólapról'))),
        TextField(controller: _sender, decoration: const InputDecoration(labelText: 'Feladó')),
        Text('Percenként: ${_minutes.toStringAsFixed(1)}'),
        Slider(value: _minutes, min: 0.5, max: 10, divisions: 19, onChanged: (v) => setState(() => _minutes = v)),
        Text('Max. karakter/értesítés: ${_max.round()}'),
        Slider(value: _max, min: 100, max: 600, divisions: 10, onChanged: (v) => setState(() => _max = v)),
        Row(children: [
          Expanded(child: FilledButton.icon(onPressed: _start, icon: const Icon(Icons.play_arrow), label: const Text('Indítás'))),
          const SizedBox(width: 12),
          OutlinedButton.icon(onPressed: _stop, icon: const Icon(Icons.stop), label: const Text('Leállítás')),
        ]),
        const SizedBox(height: 12),
        Text(_status),
      ]),
    );
  }
}
