import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

class NotificationApp extends StatefulWidget {
  const NotificationApp({super.key});

  @override
  State<NotificationApp> createState() => _NotificationAppState();
}

class _NotificationAppState extends State<NotificationApp> {
  final AudioPlayer _player = AudioPlayer();

  String? selectedCallTone;
  String? selectedMsgTone;

  final List<String> callTones = [
    'call1.mp3',
    'call2.mp3',
    'call3.mp3',
    'call4.mp3',
    'call5.mp3',
  ];

  final List<String> msgTones = [
    'msg1.mp3',
    'msg2.mp3',
    'msg3.mp3',
    'msg4.mp3',
    'msg5.mp3',
  ];

  Future<void> _playTone(String asset) async {
    try {
      await _player.play(AssetSource('audio/$asset'));
    } catch (e) {
      debugPrint('Error playing tone: $e');
    }
  }

  Widget _buildToneList(String title, List<String> tones, String? selectedTone, ValueChanged<String> onSelected) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        ...tones.map((tone) {
          return ListTile(
            title: Text(tone.replaceAll('.mp3', '')),
            trailing: selectedTone == tone ? const Icon(Icons.check, color: Colors.green) : null,
            onTap: () {
              onSelected(tone);
              _playTone(tone);
            },
          );
        }).toList(),
      ],
    );
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Notification Settings")),
      body: ListView(
        children: [
          _buildToneList("Call Ringtones", callTones, selectedCallTone, (tone) {
            setState(() {
              selectedCallTone = tone;
            });
          }),
          const Divider(),
          _buildToneList("Message Tones", msgTones, selectedMsgTone, (tone) {
            setState(() {
              selectedMsgTone = tone;
            });
          }),
        ],
      ),
    );
  }
}
