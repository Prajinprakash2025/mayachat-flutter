import 'dart:async';
import 'dart:convert';
import 'package:audio_service/audio_service.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import '../models/chat_models.dart';
import '../utils/saavn_des.dart';

class MayaAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer _player = AudioPlayer();

  void Function()? onSkipNext;
  void Function()? onSkipPrevious;
  void Function()? onCompleted;

  int _requestId = 0;
  bool _switching = false;
  bool _completionFired = false;
  final Map<String, String> _urlCache = {};
  void Function(Duration pos, Duration dur)? onProgress;
  void Function(bool playing, bool buffering)? onStateChanged;

  MayaAudioHandler() {
    _player.playbackEventStream.map(_transformEvent).pipe(playbackState);

    _player.positionStream.listen((pos) {
      final dur = _player.duration ?? Duration.zero;
      onProgress?.call(pos, dur);
    });

    _player.playerStateStream.listen((state) {
      final buffering = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      onStateChanged?.call(state.playing, buffering);
      // `completed` is re-emitted (e.g. on pause); advance only once per track.
      if (state.processingState == ProcessingState.completed) {
        if (!_completionFired && !_switching && state.playing) {
          _completionFired = true;
          onCompleted?.call();
        }
      } else {
        _completionFired = false;
      }
    });
  }

  /// Invalidates any in-flight load and silences the old track.
  /// Returns the id to pass to [playYouTubeTrack].
  int beginSwitch() {
    _switching = true;
    unawaited(_player.pause());
    return ++_requestId;
  }

  String _matchText(String raw) => raw
      .toLowerCase()
      .replaceAll(RegExp(r'&[a-z0-9#]+;'), ' ')
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), ' ')
      .trim();

  /// A search hit is accepted only if every word of its title appears in the
  /// requested track's title or artist.
  bool _isMatch(MusicTrack track, Map<String, dynamic> result) {
    final name = (result['song'] ?? result['title'] ?? '').toString();
    final words = _matchText(name.replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), ' '))
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return false;
    final wanted = ' ${_matchText('${track.title} ${track.artist}')} ';
    return words.every((w) => wanted.contains(' $w '));
  }

  String _cleanSearchTitle(String raw) {
    var s = raw
        .replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), ' ')
        .replaceAll(RegExp(r'\b(official|video|song|lyrical|lyric|full|hd|4k|audio|promo|teaser|ft\.?|feat\.?)\b', caseSensitive: false), ' ');
    if (s.contains('|')) {
      s = s.split('|').first;
    }
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  Future<String?> _resolveDirectAudioUrl(MusicTrack track) async {
    final cleanTitle = _cleanSearchTitle(track.title);
    final primaryArtist = track.artist.split(RegExp(r'[,&|•]')).first.trim();
    final queries = <String>[
      if (cleanTitle.isNotEmpty && primaryArtist.isNotEmpty) '$cleanTitle $primaryArtist',
      if (cleanTitle.isNotEmpty) cleanTitle,
      track.title,
    ];

    for (final q in queries) {
      try {
        final searchUri = Uri.parse(
          'https://www.jiosaavn.com/api.php?__call=search.getResults&_format=json&_marker=0&cc=in&includeMetaTags=1&q=${Uri.encodeComponent(q)}',
        );
        final searchRes = await http.get(searchUri).timeout(const Duration(seconds: 5));
        if (searchRes.statusCode != 200) continue;

        final searchJson = jsonDecode(searchRes.body) as Map<String, dynamic>;
        final results = (searchJson['results'] as List?) ?? [];
        final matches = results
            .whereType<Map<String, dynamic>>()
            .where((r) => _isMatch(track, r));
        if (matches.isEmpty) continue;

        final songId = (matches.first['id'] ?? '').toString();
        if (songId.isEmpty) continue;

        final detailUri = Uri.parse(
          'https://www.jiosaavn.com/api.php?__call=song.getDetails&pids=${Uri.encodeComponent(songId)}&_format=json',
        );
        final detailRes = await http.get(detailUri).timeout(const Duration(seconds: 5));
        if (detailRes.statusCode != 200) continue;

        final detailJson = jsonDecode(detailRes.body) as Map<String, dynamic>;
        final songObj = detailJson[songId] as Map<String, dynamic>?;
        final encUrl = (songObj?['encrypted_media_url'] ?? '').toString();
        if (encUrl.isEmpty) continue;

        final directUrl = decryptSaavnMediaUrl(encUrl);
        if (directUrl.startsWith('http')) {
          return directUrl;
        }
      } catch (_) {}
    }
    return null;
  }

  /// Returns true once the track is loaded. Returns false if it could not be
  /// loaded or a newer request replaced this one.
  Future<bool> playYouTubeTrack(
    MusicTrack track, {
    required int requestId,
    required bool Function() shouldPlay,
  }) async {
    try {
      final streamUrl = _urlCache[track.id] ??
          await _resolveDirectAudioUrl(track).timeout(const Duration(seconds: 8));
      if (requestId != _requestId) return false;
      if (streamUrl == null) {
        await _abandon(requestId);
        return false;
      }

      final item = MediaItem(
        id: track.id,
        album: 'Spotify',
        title: track.title,
        artist: track.artist,
        artUri: Uri.tryParse(track.thumbnail),
      );
      mediaItem.add(item);

      final duration = await _player
          .setAudioSource(
            AudioSource.uri(Uri.parse(streamUrl), tag: item),
          )
          .timeout(const Duration(seconds: 8));
      if (requestId != _requestId) return false;
      // The notification and lock screen only show a seek bar with a duration.
      if (duration != null) mediaItem.add(item.copyWith(duration: duration));

      _urlCache[track.id] = streamUrl;
      _switching = false;
      // play() completes only when playback pauses or ends, so don't await it.
      if (shouldPlay()) unawaited(_player.play().catchError((_) {}));
      return true;
    } catch (_) {
      _urlCache.remove(track.id);
      await _abandon(requestId);
      return false;
    }
  }

  Future<void> _abandon(int requestId) async {
    if (requestId != _requestId) return;
    try {
      await _player.stop();
    } catch (_) {}
    if (requestId == _requestId) _switching = false;
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    onSkipNext?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    onSkipPrevious?.call();
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: event.currentIndex,
    );
  }
}
