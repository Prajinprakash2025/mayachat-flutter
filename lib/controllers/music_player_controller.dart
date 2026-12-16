import 'dart:convert';
import 'dart:math';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../config/supabase_config.dart';
import '../models/chat_models.dart';
import '../services/maya_audio_handler.dart';

class LyricLine {
  final double time;
  final String text;

  const LyricLine({required this.time, required this.text});
}

class MusicPlayerController extends ChangeNotifier {
  String _activeUserId = 'guest';

  String get _likedKey => 'mayachat_liked_tracks_$_activeUserId';
  String get _recentKey => 'mayachat_recent_tracks_$_activeUserId';
  String get _playlistsKey => 'mayachat_user_playlists_$_activeUserId';
  String get _dislikedIdsKey => 'mayachat_disliked_ids_$_activeUserId';
  String get _artistScoresKey => 'mayachat_artist_scores_$_activeUserId';
  String get _playCountsKey => 'mayachat_play_counts_$_activeUserId';

  MusicTrack? _currentTrack;
  List<MusicTrack> _playlist = [];
  List<MusicTrack> _queue = [];
  List<MusicTrack> _likedTracks = [];
  List<MusicTrack> _recentTracks = [];
  List<UserPlaylist> _playlists = [];
  Set<String> _dislikedIds = {};
  Map<String, int> _artistScores = {};
  Map<String, int> _playCounts = {};
  bool _recordedCompletionForCurrent = false;
  List<LyricLine> _lyricsLines = [];
  String? _plainLyrics;
  bool _isLyricsLoading = false;

  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _isShuffle = false;
  bool _isRepeat = false;
  double _position = 0;
  double _duration = 210;

  WebViewController? _webController;
  MayaAudioHandler? _audioHandler;
  bool _usingNativeAudio = false;
  bool _isLoadingTrack = false;
  int _playRequest = 0;
  bool _playerReady = false;
  String? _pendingVideoId;

  MusicTrack? get currentTrack => _currentTrack;
  List<MusicTrack> get playlist => _playlist;
  List<MusicTrack> get queue => _queue;
  List<MusicTrack> get likedTracks => _likedTracks;
  List<MusicTrack> get recentTracks => _recentTracks;
  List<UserPlaylist> get playlists => _playlists;
  List<LyricLine> get lyricsLines => _lyricsLines;
  String? get plainLyrics => _plainLyrics;
  bool get isLyricsLoading => _isLyricsLoading;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  bool get isShuffle => _isShuffle;
  bool get isRepeat => _isRepeat;
  double get position => _position;
  double get duration => _duration > 0 ? _duration : 1;
  WebViewController? get webController => _webController;

  bool isLiked(String id) => _likedTracks.any((t) => t.id == id);

  Future<void> init([String? userId]) async {
    _activeUserId = (userId != null && userId.isNotEmpty) ? userId : 'guest';
    await _loadSavedLists();
    if (!kIsWeb) {
      if (_webController == null) {
        _initWebViewPlayer();
      }
      _initAudioService();
    }
  }

  Future<void> _initAudioService() async {
    if (_audioHandler != null) return;
    try {
      final handler = await AudioService.init(
        builder: () => MayaAudioHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.mayachat.app.music.channel',
          androidNotificationChannelName: 'Spotify Music Playback',
          androidNotificationIcon: 'drawable/ic_stat_spotify',
          // Stay in the foreground while paused (and between tracks), otherwise
          // Android can drop the lock screen controls or block the next track.
          androidNotificationOngoing: false,
          androidStopForegroundOnPause: false,
        ),
      );
      handler.onSkipNext = () => playNext();
      handler.onSkipPrevious = () => playPrevious();
      handler.onCompleted = () {
        if (!_usingNativeAudio || _isLoadingTrack) return;
        if (_isRepeat) {
          seekTo(0);
          _audioHandler?.play();
        } else {
          playNext();
        }
      };
      handler.onStateChanged = (playing, buffering) {
        if (!_usingNativeAudio || _isLoadingTrack) return;
        _isPlaying = playing;
        _isBuffering = buffering;
        notifyListeners();
      };
      handler.onProgress = (pos, dur) {
        if (!_usingNativeAudio || _isLoadingTrack) return;
        _position = pos.inMilliseconds / 1000.0;
        if (dur.inSeconds > 0) {
          _duration = dur.inMilliseconds / 1000.0;
        }
        if (!_recordedCompletionForCurrent &&
            _currentTrack != null &&
            _duration > 20 &&
            (_position >= _duration * 0.65 || _position >= 60)) {
          _recordedCompletionForCurrent = true;
          _recordCompletedListen(_currentTrack!);
        }
        notifyListeners();
      };
      _audioHandler = handler;
    } catch (_) {}
  }

  Future<void> setActiveUser(String? userId) async {
    final nextId = (userId != null && userId.isNotEmpty) ? userId : 'guest';
    if (_activeUserId == nextId && _likedTracks.isNotEmpty) return;
    _activeUserId = nextId;
    _playRequest++;
    _isLoadingTrack = false;
    _isBuffering = false;
    _audioHandler?.beginSwitch();
    _currentTrack = null;
    _isPlaying = false;
    _position = 0;
    _queue = [];
    _likedTracks = [];
    _recentTracks = [];
    _playlists = [];
    _dislikedIds = {};
    _artistScores = {};
    _playCounts = {};
    _recordedCompletionForCurrent = false;
    _webController?.runJavaScript('if(window.player) player.pauseVideo();');
    await _loadSavedLists();
    notifyListeners();
  }

  Future<void> _loadSavedLists() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final likedRaw = prefs.getString(_likedKey);
      if (likedRaw != null) {
        final list = jsonDecode(likedRaw) as List;
        _likedTracks = list.map((e) => MusicTrack.fromJson(e as Map<String, dynamic>)).toList();
      }
      final recentRaw = prefs.getString(_recentKey);
      if (recentRaw != null) {
        final list = jsonDecode(recentRaw) as List;
        _recentTracks = list.map((e) => MusicTrack.fromJson(e as Map<String, dynamic>)).toList();
      }
      final playlistsRaw = prefs.getString(_playlistsKey);
      if (playlistsRaw != null) {
        final list = jsonDecode(playlistsRaw) as List;
        _playlists = list.map((e) => UserPlaylist.fromJson(e as Map<String, dynamic>)).toList();
      }
      final dislikedRaw = prefs.getStringList(_dislikedIdsKey);
      if (dislikedRaw != null) {
        _dislikedIds = dislikedRaw.toSet();
      }
      final scoresRaw = prefs.getString(_artistScoresKey);
      if (scoresRaw != null) {
        final map = jsonDecode(scoresRaw) as Map<String, dynamic>;
        _artistScores = map.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
      final countsRaw = prefs.getString(_playCountsKey);
      if (countsRaw != null) {
        final map = jsonDecode(countsRaw) as Map<String, dynamic>;
        _playCounts = map.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
    } catch (_) {}

    // Merge with cloud Supabase user_music_library so Web & Phone share playlists/likes
    if (_activeUserId != 'guest') {
      await _pullFromSupabase();
    }
    notifyListeners();
  }

  Future<void> _pullFromSupabase() async {
    try {
      final data = await Supabase.instance.client
          .from('user_music_library')
          .select()
          .eq('user_id', _activeUserId)
          .maybeSingle();

      if (data == null) {
        // Upload any existing local items if cloud row doesn't exist yet
        if (_playlists.isNotEmpty || _likedTracks.isNotEmpty || _recentTracks.isNotEmpty) {
          await _pushToSupabase();
        }
        return;
      }

      final remotePlaylistsRaw = (data['playlists'] as List?) ?? [];
      final remoteMap = (data['playlist_tracks_map'] as Map?)?.cast<String, dynamic>() ?? {};
      final remoteLikesRaw = (data['liked_tracks'] as List?) ?? [];
      final remoteRecentRaw = (data['recent_tracks'] as List?) ?? [];
      final remoteDislikedRaw = (data['disliked_ids'] as List?) ?? [];
      final remoteScoresRaw = (data['artist_scores'] as Map?)?.cast<String, dynamic>() ?? {};

      // Merge playlists from cloud (supports both web format and mobile format)
      final mergedPlaylists = <UserPlaylist>[..._playlists];
      final seenPlIds = mergedPlaylists.map((p) => p.id).toSet();

      for (final rawPl in remotePlaylistsRaw) {
        if (rawPl is! Map<String, dynamic>) continue;
        final id = (rawPl['id'] ?? '').toString();
        if (id.isEmpty || id == 'liked') continue;
        final mapTracksRaw = (remoteMap[id] as List?) ?? (rawPl['tracks'] as List?) ?? [];
        final tracks = mapTracksRaw
            .whereType<Map<String, dynamic>>()
            .map(MusicTrack.fromJson)
            .toList();

        if (!seenPlIds.contains(id)) {
          seenPlIds.add(id);
          mergedPlaylists.add(UserPlaylist(
            id: id,
            name: (rawPl['name'] ?? 'Playlist').toString(),
            coverUrl: (rawPl['coverUrl'] ?? (tracks.isNotEmpty ? tracks.first.thumbnail : null))?.toString(),
            tracks: tracks,
          ));
        } else if (tracks.isNotEmpty) {
          final idx = mergedPlaylists.indexWhere((p) => p.id == id);
          if (idx != -1) {
            final existing = mergedPlaylists[idx];
            final seenTrackIds = existing.tracks.map((t) => t.id).toSet();
            final combinedTracks = [
              ...existing.tracks,
              ...tracks.where((t) => !seenTrackIds.contains(t.id)),
            ];
            mergedPlaylists[idx] = UserPlaylist(
              id: existing.id,
              name: existing.name,
              coverUrl: existing.coverUrl ?? (combinedTracks.isNotEmpty ? combinedTracks.first.thumbnail : null),
              tracks: combinedTracks,
            );
          }
        }
      }
      _playlists = mergedPlaylists;

      // Merge liked tracks
      final seenLikedIds = _likedTracks.map((t) => t.id).toSet();
      for (final item in remoteLikesRaw) {
        if (item is Map<String, dynamic>) {
          final track = MusicTrack.fromJson(item);
          if (track.id.isNotEmpty && !seenLikedIds.contains(track.id)) {
            seenLikedIds.add(track.id);
            _likedTracks.add(track);
          }
        }
      }

      // Merge recent tracks
      final seenRecentIds = _recentTracks.map((t) => t.id).toSet();
      for (final item in remoteRecentRaw) {
        if (item is Map<String, dynamic>) {
          final track = MusicTrack.fromJson(item);
          if (track.id.isNotEmpty && !seenRecentIds.contains(track.id)) {
            seenRecentIds.add(track.id);
            _recentTracks.add(track);
          }
        }
      }

      for (final d in remoteDislikedRaw) {
        _dislikedIds.add(d.toString());
      }
      for (final entry in remoteScoresRaw.entries) {
        final v = (entry.value as num?)?.toInt() ?? 0;
        if (!_artistScores.containsKey(entry.key)) {
          _artistScores[entry.key] = v;
        }
      }
    } catch (_) {}
  }

  Future<void> _pushToSupabase() async {
    if (_activeUserId == 'guest') return;
    try {
      final playlistsPayload = _playlists
          .map((p) => {
                'id': p.id,
                'name': p.name,
                'coverUrl': p.coverUrl ?? (p.tracks.isNotEmpty ? p.tracks.first.thumbnail : null),
                'songCount': p.tracks.length,
                'isCustom': true,
              })
          .toList();

      final tracksMapPayload = <String, dynamic>{};
      for (final p in _playlists) {
        tracksMapPayload[p.id] = p.tracks.map((t) => t.toJson()).toList();
      }

      await Supabase.instance.client.from('user_music_library').upsert({
        'user_id': _activeUserId,
        'playlists': playlistsPayload,
        'playlist_tracks_map': tracksMapPayload,
        'liked_tracks': _likedTracks.map((t) => t.toJson()).toList(),
        'recent_tracks': _recentTracks.take(25).map((t) => t.toJson()).toList(),
        'disliked_ids': _dislikedIds.toList(),
        'artist_scores': _artistScores,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  void _initWebViewPlayer() {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'MayaPlayer',
        onMessageReceived: (JavaScriptMessage msg) {
          _handlePlayerEvent(msg.message);
        },
      )
      ..loadHtmlString(_playerHtml(), baseUrl: SupabaseConfig.webApiBase);

    if (controller.platform is AndroidWebViewController) {
      (controller.platform as AndroidWebViewController)
          .setMediaPlaybackRequiresUserGesture(false);
    }

    _webController = controller;
  }

  void _handlePlayerEvent(String raw) {
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final type = data['type'];
      if (type == 'ready') {
        _playerReady = true;
        if (_pendingVideoId != null) {
          _loadVideoInWebView(_pendingVideoId!);
          _pendingVideoId = null;
        }
      } else if (type == 'time') {
        if (_usingNativeAudio || _isLoadingTrack) return;
        final pos = (data['currentTime'] as num?)?.toDouble() ?? 0;
        final dur = (data['duration'] as num?)?.toDouble() ?? 0;
        _position = pos;
        if (dur > 0) _duration = dur;
        if (pos > 0.2 && _isBuffering) {
          _isBuffering = false;
        }
        // Count as a completed/engaged listen once user listens past 65% (or 60s)
        if (!_recordedCompletionForCurrent &&
            _currentTrack != null &&
            dur > 20 &&
            (pos >= dur * 0.65 || pos >= 60)) {
          _recordedCompletionForCurrent = true;
          _recordCompletedListen(_currentTrack!);
        }
        notifyListeners();
      } else if (type == 'state') {
        if (_usingNativeAudio || _isLoadingTrack) return;
        final state = data['state'] as int?;
        if (state == 1) {
          _isPlaying = true;
          _isBuffering = false;
          notifyListeners();
        } else if (state == 3) {
          _isBuffering = true;
          notifyListeners();
        } else if (state == 2) {
          _isPlaying = false;
          _isBuffering = false;
          notifyListeners();
        } else if (state == 0) {
          _isBuffering = false;
          if (_isRepeat) {
            seekTo(0);
            _webController?.runJavaScript('if(window.player) player.playVideo();');
          } else {
            playNext();
          }
        }
      } else if (type == 'error') {
        if (_usingNativeAudio || _isLoadingTrack) return;
        _isBuffering = false;
        playNext();
      }
    } catch (_) {}
  }

  Future<void> playTrack(MusicTrack track, {List<MusicTrack>? contextList}) async {
    if (_currentTrack?.id == track.id) {
      togglePlay();
      return;
    }

    // If user manually switches away within first 25s, penalize skipped track's artist
    if (_currentTrack != null && !_recordedCompletionForCurrent && _position > 1 && _position < 25) {
      _recordQuickSkip(_currentTrack!);
    }

    final request = ++_playRequest;
    _isLoadingTrack = true;
    _pendingVideoId = null;
    _currentTrack = track;
    _recordedCompletionForCurrent = false;
    _position = 0;
    _duration = 210;
    _isPlaying = true;
    _isBuffering = true;
    if (contextList != null && contextList.isNotEmpty) {
      _playlist = contextList;
    }

    _recentTracks = [
      track,
      ..._recentTracks.where((t) => t.id != track.id),
    ].take(25).toList();
    _saveRecent();

    notifyListeners();
    _loadLyrics(track);

    // Pause any previous playback first
    _usingNativeAudio = false;
    _audioHandler?.beginSwitch();
    _webController?.runJavaScript('if(window.player) player.pauseVideo();');

    // Ensure AudioService is initialized before trying native playback
    if (!kIsWeb && _audioHandler == null) {
      await _initAudioService();
    }
    if (request != _playRequest) return;

    // Try native background audio (works with screen locked + notification bar controls)
    if (_audioHandler != null) {
      final handler = _audioHandler!;
      final ok = await handler.playYouTubeTrack(
        track,
        requestId: handler.beginSwitch(),
        shouldPlay: () => _isPlaying,
      );
      if (request != _playRequest) return;
      if (ok) {
        _usingNativeAudio = true;
        _isLoadingTrack = false;
        _isBuffering = false;
        notifyListeners();
        return;
      }
    }

    // Fallback to WebView player if native stream extraction failed
    if (request != _playRequest) return;
    _usingNativeAudio = false;
    _isLoadingTrack = false;
    if (!_isPlaying) {
      // Paused while loading: cue the track without starting it.
      _isBuffering = false;
      notifyListeners();
      final safeId = track.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
      _webController?.runJavaScript('if(window.player) player.cueVideoById("$safeId");');
      return;
    }
    if (_playerReady && _webController != null) {
      _loadVideoInWebView(track.id);
    } else {
      _pendingVideoId = track.id;
    }
  }

  void _loadVideoInWebView(String videoId) {
    final safeId = videoId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    _webController?.runJavaScript('window.playMayaTrack("$safeId");');
  }

  void togglePlay() {
    if (_currentTrack == null) return;
    _isPlaying = !_isPlaying;
    notifyListeners();
    // While loading, the choice is applied once the track is ready.
    if (_isLoadingTrack) return;
    if (_usingNativeAudio && _audioHandler != null) {
      if (_isPlaying) {
        _audioHandler!.play();
      } else {
        _audioHandler!.pause();
      }
      return;
    }
    if (_isPlaying) {
      _webController?.runJavaScript('if(window.player) { player.unMute(); player.playVideo(); }');
    } else {
      _webController?.runJavaScript('if(window.player) player.pauseVideo();');
    }
  }

  void seekTo(double seconds) {
    if (_isLoadingTrack) return;
    _position = seconds.clamp(0, duration);
    notifyListeners();
    if (_usingNativeAudio && _audioHandler != null) {
      _audioHandler!.seek(Duration(milliseconds: (_position * 1000).round()));
      return;
    }
    _webController?.runJavaScript('if(window.player) player.seekTo($seconds, true);');
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    notifyListeners();
  }

  void toggleRepeat() {
    _isRepeat = !_isRepeat;
    notifyListeners();
  }

  void addToQueue(MusicTrack track) {
    if (_queue.any((t) => t.id == track.id)) return;
    _queue = [..._queue, track];
    notifyListeners();
  }

  Future<void> toggleLike(MusicTrack track) async {
    final wasLiked = isLiked(track.id);
    if (wasLiked) {
      _likedTracks = _likedTracks.where((t) => t.id != track.id).toList();
    } else {
      _likedTracks = [track, ..._likedTracks];
      _dislikedIds.remove(track.id);
      _boostArtist(track.artist, 5);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _likedKey,
      jsonEncode(_likedTracks.map((t) => t.toJson()).toList()),
    );
    await prefs.setStringList(_dislikedIdsKey, _dislikedIds.toList());
    _pushToSupabase();
  }

  String _primaryArtistKey(String artist) {
    return artist
        .toLowerCase()
        .split(RegExp(r'[,&|•]|feat\.?|ft\.?'))
        .first
        .trim();
  }

  Future<void> _saveTasteData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_dislikedIdsKey, _dislikedIds.toList());
    await prefs.setString(_artistScoresKey, jsonEncode(_artistScores));
    await prefs.setString(_playCountsKey, jsonEncode(_playCounts));
    _pushToSupabase();
  }

  void _boostArtist(String artist, int delta) {
    final key = _primaryArtistKey(artist);
    if (key.isEmpty) return;
    _artistScores[key] = ((_artistScores[key] ?? 0) + delta).clamp(-20, 100);
    _saveTasteData();
  }

  void _recordCompletedListen(MusicTrack track) {
    _playCounts[track.id] = (_playCounts[track.id] ?? 0) + 1;
    _boostArtist(track.artist, 3);
  }

  void _recordQuickSkip(MusicTrack track) {
    _boostArtist(track.artist, -3);
  }

  Future<void> dislikeTrack(MusicTrack track) async {
    _dislikedIds.add(track.id);
    _likedTracks = _likedTracks.where((t) => t.id != track.id).toList();
    _boostArtist(track.artist, -8);
    if (_currentTrack?.id == track.id) {
      await playNext();
    } else {
      notifyListeners();
    }
    await _saveTasteData();
  }

  bool isDisliked(String id) => _dislikedIds.contains(id);

  /// Top artists the user actually enjoys based on liked songs & completed listens
  List<String> get topPreferredArtists {
    final scores = Map<String, int>.from(_artistScores);
    for (final t in _likedTracks) {
      final k = _primaryArtistKey(t.artist);
      if (k.isNotEmpty) scores[k] = (scores[k] ?? 0) + 5;
    }
    final sorted = scores.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(3).map((e) => e.key).toList();
  }

  /// Filters out disliked tracks, deduplicates titles, caps per-artist spam,
  /// and deprioritizes recently completed songs so fresh matching songs appear first.
  List<MusicTrack> personalizeFeed(List<MusicTrack> rawTracks) {
    final seenTitles = <String>{};
    final artistCounts = <String, int>{};
    final recentIds = _recentTracks.take(8).map((t) => t.id).toSet();

    final scored = <({MusicTrack track, int score})>[];
    for (final t in rawTracks) {
      if (_dislikedIds.contains(t.id)) continue;

      final artistKey = _primaryArtistKey(t.artist);
      final artistScore = _artistScores[artistKey] ?? 0;
      // Hide tracks from artists the user repeatedly dislikes/skips
      if (artistScore <= -8) continue;

      final norm = _normTitle(t.title);
      if (norm.isNotEmpty && seenTitles.contains(norm)) continue;

      // Cap max 2 tracks from same artist so one movie/album never dominates
      final countForArtist = artistCounts[artistKey] ?? 0;
      if (artistKey.isNotEmpty && countForArtist >= 2) continue;

      seenTitles.add(norm);
      artistCounts[artistKey] = countForArtist + 1;

      int score = artistScore * 3;
      if (isLiked(t.id)) score += 6;
      // Cooldown penalty for songs already heard recently or played many times
      final plays = _playCounts[t.id] ?? 0;
      score -= plays * 4;
      if (recentIds.contains(t.id)) score -= 8;

      scored.add((track: t, score: score));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((e) => e.track).toList();
  }

  Future<void> _saveRecent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _recentKey,
      jsonEncode(_recentTracks.map((t) => t.toJson()).toList()),
    );
    _pushToSupabase();
  }

  Future<void> _savePlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _playlistsKey,
      jsonEncode(_playlists.map((p) => p.toJson()).toList()),
    );
    _pushToSupabase();
  }

  Future<UserPlaylist> createPlaylist(String name, {MusicTrack? initialTrack}) async {
    final cleanName = name.trim().isEmpty ? 'My Playlist' : name.trim();
    final created = UserPlaylist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: cleanName,
      coverUrl: initialTrack?.thumbnail,
      tracks: initialTrack != null ? [initialTrack] : [],
    );
    _playlists = [created, ..._playlists];
    notifyListeners();
    await _savePlaylists();
    return created;
  }

  Future<bool> addTrackToPlaylist(String playlistId, MusicTrack track) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return false;
    final pl = _playlists[idx];
    if (pl.tracks.any((t) => t.id == track.id)) return false;

    final updated = UserPlaylist(
      id: pl.id,
      name: pl.name,
      coverUrl: pl.coverUrl ?? track.thumbnail,
      tracks: [...pl.tracks, track],
    );
    _playlists = [
      ..._playlists.sublist(0, idx),
      updated,
      ..._playlists.sublist(idx + 1),
    ];
    notifyListeners();
    await _savePlaylists();
    return true;
  }

  Future<void> removeTrackFromPlaylist(String playlistId, String trackId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final pl = _playlists[idx];
    final updatedTracks = pl.tracks.where((t) => t.id != trackId).toList();
    final updated = UserPlaylist(
      id: pl.id,
      name: pl.name,
      coverUrl: updatedTracks.isNotEmpty ? updatedTracks.first.thumbnail : pl.coverUrl,
      tracks: updatedTracks,
    );
    _playlists = [
      ..._playlists.sublist(0, idx),
      updated,
      ..._playlists.sublist(idx + 1),
    ];
    notifyListeners();
    await _savePlaylists();
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists = _playlists.where((p) => p.id != playlistId).toList();
    notifyListeners();
    await _savePlaylists();
  }

  Future<UserPlaylist> importPlaylistFromUrl(String rawUrl) async {
    final url = rawUrl.trim();
    if (url.isEmpty) {
      throw Exception('Please paste a Spotify or YouTube link.');
    }

    final isSpotify = url.toLowerCase().contains('spotify.com');
    final isYouTube = url.toLowerCase().contains('youtube.com') || url.toLowerCase().contains('youtu.be');
    if (!isSpotify && !isYouTube) {
      throw Exception('Paste a valid Spotify or YouTube playlist link.');
    }

    final endpoint = isSpotify
        ? '${SupabaseConfig.webApiBase}/api/music/spotify-import'
        : '${SupabaseConfig.webApiBase}/api/music/youtube-playlist';

    final res = await http.post(
      Uri.parse(endpoint),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'url': url}),
    );

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200 || data['success'] != true) {
      throw Exception(data['error']?.toString() ?? 'Failed to import playlist.');
    }

    final rawTracks = (data['tracks'] as List?) ?? [];
    final tracks = rawTracks.map((e) => MusicTrack.fromJson(e as Map<String, dynamic>)).toList();
    if (tracks.isEmpty) {
      throw Exception('No playable tracks found in this link.');
    }

    final imported = UserPlaylist(
      id: 'imp_${DateTime.now().millisecondsSinceEpoch}',
      name: (data['playlistName'] ?? 'Imported Playlist').toString(),
      coverUrl: (data['coverUrl'] ?? tracks.first.thumbnail).toString(),
      tracks: tracks,
    );

    _playlists = [imported, ..._playlists];
    notifyListeners();
    await _savePlaylists();
    await playTrack(tracks.first, contextList: tracks);
    return imported;
  }

  String _normTitle(String title) {
    return title
        .toLowerCase()
        .replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), '')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .trim();
  }

  Future<void> playNext() async {
    if (_queue.isNotEmpty) {
      final next = _queue.first;
      _queue = _queue.sublist(1);
      await playTrack(next);
      return;
    }

    if (_playlist.isEmpty) return;
    final activeId = _currentTrack?.id;
    final activeTitle = _currentTrack != null ? _normTitle(_currentTrack!.title) : '';

    final candidates = _playlist.where((t) {
      if (t.id == activeId) return false;
      if (activeTitle.isNotEmpty && _normTitle(t.title) == activeTitle) return false;
      return true;
    }).toList();

    if (candidates.isEmpty) return;

    if (_isShuffle) {
      final next = candidates[Random().nextInt(candidates.length)];
      await playTrack(next);
      return;
    }

    final idx = _playlist.indexWhere((t) => t.id == activeId);
    if (idx != -1) {
      for (int i = idx + 1; i < _playlist.length; i++) {
        final t = _playlist[i];
        if (t.id != activeId && (activeTitle.isEmpty || _normTitle(t.title) != activeTitle)) {
          await playTrack(t);
          return;
        }
      }
    }
    await playTrack(candidates.first);
  }

  Future<void> playPrevious() async {
    if (_position > 3) {
      seekTo(0);
      return;
    }
    if (_playlist.isEmpty || _currentTrack == null) return;
    final idx = _playlist.indexWhere((t) => t.id == _currentTrack!.id);
    if (idx > 0) {
      await playTrack(_playlist[idx - 1]);
    } else {
      seekTo(0);
    }
  }

  Future<void> _loadLyrics(MusicTrack track) async {
    _lyricsLines = [];
    _plainLyrics = null;
    _isLyricsLoading = true;
    notifyListeners();

    try {
      final uri = Uri.parse(
        '${SupabaseConfig.webApiBase}/api/music/lyrics?title=${Uri.encodeComponent(track.title)}&artist=${Uri.encodeComponent(track.artist)}',
      );
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final synced = data['syncedLyrics']?.toString();
        final plain = data['plainLyrics']?.toString();
        if (synced != null && synced.isNotEmpty) {
          _lyricsLines = _parseLrc(synced);
        }
        _plainLyrics = plain;
      }
    } catch (_) {
    } finally {
      _isLyricsLoading = false;
      notifyListeners();
    }
  }

  List<LyricLine> _parseLrc(String lrc) {
    final regex = RegExp(r'\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)');
    final lines = <LyricLine>[];
    for (final raw in lrc.split('\n')) {
      final match = regex.firstMatch(raw.trim());
      if (match != null) {
        final min = int.tryParse(match.group(1) ?? '0') ?? 0;
        final sec = double.tryParse(match.group(2) ?? '0') ?? 0;
        final text = (match.group(3) ?? '').trim();
        if (text.isNotEmpty) {
          lines.add(LyricLine(time: min * 60 + sec, text: text));
        }
      }
    }
    return lines;
  }

  String _playerHtml() => '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <style>body,html{margin:0;padding:0;background:#000;overflow:hidden;}</style>
</head>
<body>
  <div id="player"></div>
  <script src="https://www.youtube.com/iframe_api"></script>
  <script>
    var player = null;
    var timer = null;
    function send(obj) {
      if (window.MayaPlayer) { MayaPlayer.postMessage(JSON.stringify(obj)); }
    }
    function onYouTubeIframeAPIReady() {
      player = new YT.Player('player', {
        height: '100%',
        width: '100%',
        playerVars: {
          autoplay: 1,
          controls: 0,
          playsinline: 1,
          rel: 0,
          origin: '${SupabaseConfig.webApiBase}'
        },
        events: {
          onReady: function() {
            send({ type: 'ready' });
            if (timer) clearInterval(timer);
            timer = setInterval(function() {
              if (player && typeof player.getCurrentTime === 'function') {
                send({
                  type: 'time',
                  currentTime: player.getCurrentTime() || 0,
                  duration: player.getDuration() || 0
                });
              }
            }, 500);
          },
          onStateChange: function(e) {
            send({ type: 'state', state: e.data });
          },
          onError: function(e) {
            send({ type: 'error', code: e.data });
          }
        }
      });
    }
    window.playMayaTrack = function(id) {
      if (player && typeof player.loadVideoById === 'function') {
        player.loadVideoById(id);
        player.unMute();
        player.setVolume(100);
        player.playVideo();
        setTimeout(function() {
          if (player && typeof player.getPlayerState === 'function') {
            var st = player.getPlayerState();
            if (st !== 1) {
              player.unMute();
              player.setVolume(100);
              player.playVideo();
            }
          }
        }, 500);
      }
    };
  </script>
</body>
</html>
''';
}
