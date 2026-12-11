import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  runApp(MaterialApp(
    title: 'Mon Lecteur',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      colorSchemeSeed: const Color(0xFFFFB000),
    ),
    home: const PlayerPage(),
  ));
}

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  final player = Player();
  late final controller = VideoController(player);
  late final StreamSubscription<Duration> positionSub;
  late final StreamSubscription<bool> completedSub;

  String? title;
  int lastSaved = 0;

  @override
  void initState() {
    super.initState();
    // Enregistre la position toutes les 5 secondes environ.
    positionSub = player.stream.position.listen((position) async {
      final key = title;
      final seconds = position.inSeconds;
      if (key == null || seconds < 5 || (seconds - lastSaved).abs() < 5) return;
      lastSaved = seconds;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(key, seconds);
    });
    // Vidéo terminée : la prochaine lecture repart du début.
    completedSub = player.stream.completed.listen((done) async {
      final key = title;
      if (!done || key == null) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    });
  }

  Future<void> openVideo() async {
    final file = await openFile();
    if (file == null) return;

    final prefs = await SharedPreferences.getInstance();
    final start = prefs.getInt(file.name) ?? 0;

    title = null;
    await player.open(Media(file.path, start: Duration(seconds: start)));
    if (!mounted) return;
    setState(() {
      title = file.name;
      lastSaved = start;
    });
  }

  @override
  void dispose() {
    positionSub.cancel();
    completedSub.cancel();
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title ?? 'Mon Lecteur'),
        actions: [
          IconButton(
            tooltip: 'Ouvrir une vidéo',
            icon: const Icon(Icons.folder_open),
            onPressed: openVideo,
          ),
        ],
      ),
      body: title == null
          ? Center(
              child: FilledButton.icon(
                onPressed: openVideo,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Ouvrir une vidéo'),
              ),
            )
          : Video(controller: controller),
    );
  }
}
