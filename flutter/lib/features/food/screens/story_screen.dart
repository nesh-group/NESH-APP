import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<List> _cache = Future.value([]);
DateTime _at = DateTime(0);
Future<List<Map>> loadStories(String shopId) async {
  if (DateTime.now().difference(_at).inSeconds > 60) { _at = DateTime.now(); _cache = _fetch(); }
  final now = DateTime.now().millisecondsSinceEpoch;
  return (await _cache).whereType<Map>().where((x) => '${x['shopId']}' == shopId && (x['exp'] as num? ?? 0) > now).toList();
}
Future<List> _fetch() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final res = await (await client.getUrl(Uri.parse('https://api.neshapp.in/stories'))).close();
    if (res.statusCode != 200) return [];
    final list = jsonDecode(await res.transform(utf8.decoder).join())['list'] as List? ?? [];
    return list;
  } catch (_) {
    return [];
  } finally {
    client.close();
  }
}

class StoryScreen extends StatefulWidget {
  final List<Map> list;
  final String title;
  final void Function(String itemId) onItem;
  const StoryScreen({super.key, required this.list, required this.title, required this.onItem});
  @override
  State<StoryScreen> createState() => _StoryState();
}

class _StoryState extends State<StoryScreen> with SingleTickerProviderStateMixin {
  late final bar = AnimationController(vsync: this)
    ..addStatusListener((s) { if (s == AnimationStatus.completed) step(1); });
  VideoPlayerController? video;
  int i = 0;
  bool sound = false;
  Map get story => widget.list[i];

  @override
  void initState() { super.initState(); show(); }
  Future<void> show() async {
    final old = video;
    video = null;
    old?.dispose();
    bar.stop();
    bar.value = 0;
    markSeen('${story['id']}');
    var length = const Duration(seconds: 5);
    if (story['type'] == 'video' && '${story['video'] ?? ''}'.startsWith('http')) {
      final v = VideoPlayerController.networkUrl(Uri.parse('${story['video']}'));
      video = v;
      try {
        await v.initialize();
        if (!mounted || video != v) return;
        length = v.value.duration;
        await v.setVolume(sound ? 1 : 0);
        v.play();
      } catch (_) {
        if (!mounted || video != v) return;
        video = null;
        v.dispose();
      }
    }
    setState(() {});
    bar.duration = length > Duration.zero ? length : const Duration(seconds: 5);
    bar.forward(from: 0);
  }
  void step(int d) {
    final n = i + d;
    if (n >= widget.list.length) { Navigator.pop(context); return; }
    setState(() => i = n < 0 ? 0 : n);
    show();
  }
  @override
  void dispose() { bar.dispose(); video?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(child: Stack(children: [
      Positioned.fill(child: GestureDetector(
        onTapUp: (d) => step(d.localPosition.dx < MediaQuery.of(context).size.width / 3 ? -1 : 1),
        child: Center(child: video?.value.isInitialized == true
            ? AspectRatio(aspectRatio: video!.value.aspectRatio, child: VideoPlayer(video!))
            : Image.network('${story['img']}', errorBuilder: (_, __, ___) => const SizedBox.shrink())))),
      Positioned(top: 8, left: 10, right: 10, child: Column(children: [
        Row(children: [
          for (var n = 0; n < widget.list.length; n++)
            Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2),
              child: AnimatedBuilder(animation: bar, builder: (_, __) => LinearProgressIndicator(
                value: n < i ? 1 : n > i ? 0 : bar.value, color: Colors.white, backgroundColor: Colors.white30)))),
        ]),
        Row(children: [
          Expanded(child: Text(widget.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
          if (video != null) IconButton(
            icon: Icon(sound ? Icons.volume_up : Icons.volume_off, color: Colors.white),
            onPressed: () { setState(() => sound = !sound); video?.setVolume(sound ? 1 : 0); }),
          IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(context)),
        ]),
      ])),
      if (story['item'] != null) Positioned(bottom: 16, left: 24, right: 24, child: FilledButton(
        onPressed: () { final id = '${story['item']}'; Navigator.pop(context); widget.onItem(id); },
        child: const Text('View item'))),
    ])),
  );
}

// .st-ring: gradient while unseen, white once seen
class StoryRing extends StatefulWidget {
  final String shopId, title;
  final void Function(String itemId) onItem;
  const StoryRing({super.key, required this.shopId, required this.title, required this.onItem});
  @override
  State<StoryRing> createState() => _RingState();
}

class _RingState extends State<StoryRing> {
  List<Map> list = [];
  Set<String> seen = {};
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    final l = await loadStories(widget.shopId);
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() { list = l; seen = (p.getStringList('nesh_st_seen') ?? []).toSet(); });
  }
  Future<void> open() async {
    await Navigator.push(context, MaterialPageRoute(
        builder: (_) => StoryScreen(list: list, title: widget.title, onItem: widget.onItem)));
    await load();
  }
  @override
  Widget build(BuildContext context) {
    if (list.isEmpty) return const SizedBox.shrink();
    final unseen = list.any((s) => !seen.contains('${s['id']}'));
    return GestureDetector(onTap: open, child: Container(
      width: 58, height: 58, padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(shape: BoxShape.circle, color: unseen ? null : Colors.white,
        gradient: unseen ? const LinearGradient(colors: [Color(0xFFF2B705), Color(0xFFDC2626)]) : null),
      child: CircleAvatar(backgroundColor: Colors.white, child: CircleAvatar(radius: 23,
          backgroundImage: NetworkImage('${list.last['thumb'] ?? list.last['img']}')))));
  }
}

Future<void> markSeen(String id) async {
  final p = await SharedPreferences.getInstance();
  final all = (p.getStringList('nesh_st_seen') ?? []).toSet()..add(id);
  await p.setStringList('nesh_st_seen', all.toList());
}
