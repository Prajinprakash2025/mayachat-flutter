import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../config/supabase_config.dart';
import '../models/chat_models.dart';

class MusicScreen extends StatefulWidget {
  const MusicScreen({super.key});

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<MusicTrack> _tracks = [];
  MusicTrack? _nowPlaying;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchTracks('trending');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchTracks(String categoryOrQuery, {bool isSearch = false}) async {
    setState(() => _isLoading = true);
    try {
      final uri = isSearch
          ? Uri.parse('${SupabaseConfig.webApiBase}/api/music/search?q=${Uri.encodeComponent(categoryOrQuery)}')
          : Uri.parse('${SupabaseConfig.webApiBase}/api/music/search?category=${Uri.encodeComponent(categoryOrQuery)}&page=1');

      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final rawTracks = (json['tracks'] as List?) ?? [];
        if (!mounted) return;
        setState(() {
          _tracks = rawTracks.map((e) => MusicTrack.fromJson(e as Map<String, dynamic>)).toList();
          _nowPlaying ??= _tracks.isNotEmpty ? _tracks.first : null;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _playTrack(MusicTrack track) async {
    setState(() => _nowPlaying = track);
    final url = Uri.parse('https://www.youtube.com/watch?v=${track.id}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onSubmitted: (v) {
                    if (v.trim().isNotEmpty) _fetchTracks(v.trim(), isSearch: true);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search song, artist, album...',
                    prefixIcon: const Icon(Icons.search),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  final q = _searchController.text.trim();
                  if (q.isNotEmpty) _fetchTracks(q, isSearch: true);
                },
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                child: const Text('Search'),
              ),
            ],
          ),
        ),
        if (_nowPlaying != null)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
              color: const Color(0xFF10B981).withValues(alpha: 0.08),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(_nowPlaying!.thumbnail, width: 52, height: 52, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('NOW PLAYING', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF10B981))),
                      Text(_nowPlaying!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(_nowPlaying!.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                IconButton.filled(
                  onPressed: () => _playTrack(_nowPlaying!),
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                  icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: () => _fetchTracks('trending'),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _tracks.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final track = _tracks[index];
                      return ListTile(
                        onTap: () => _playTrack(track),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(track.thumbnail, width: 48, height: 48, fit: BoxFit.cover),
                        ),
                        title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                        trailing: Text(track.durationFormatted, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
