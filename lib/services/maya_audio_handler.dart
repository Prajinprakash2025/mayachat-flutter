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
  void Function(Duration pos, Duration dur)? onProgress;
  void Function(bool playing, bool buffering)? onStateChanged;

  int _switchId = 0;
  bool _completedDispatched = false;

  MayaAudioHandler() {
    _player.playbackEventStream.listen((_) => _broadcastState());

    _player.durationStream.listen((dur) {
      final current = mediaItem.value;
      if (current != null && dur != null && dur.inSeconds > 0 && current.duration != dur) {
        mediaItem.add(current.copyWith(duration: dur));
      }
    });

    _player.positionStream.listen((pos) {
      final dur = _player.duration ?? Duration.zero;
      onProgress?.call(pos, dur);
    });

    _player.playerStateStream.listen((state) {
      _broadcastState();
      final buffering = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      onStateChanged?.call(state.playing, buffering);
      if (state.processingState == ProcessingState.completed) {
        if (!_completedDispatched) {
          _completedDispatched = true;
          onCompleted?.call();
        }
      } else {
        _completedDispatched = false;
      }
    });
  }

  int beginSwitch() {
    _switchId++;
    _completedDispatched = false;
    try {
      _player.stop();
    } catch (_) {}
    return _switchId;
  }

  void _broadcastState() {
    final playing = _player.playing;
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.play,
          MediaAction.pause,
          MediaAction.playPause,
          MediaAction.skipToPrevious,
          MediaAction.skipToNext,
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.stop,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[_player.processingState]!,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: 0,
      ),
    );
  }

  String _cleanSearchTitle(String raw) {
    var s = raw
        .replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), ' ')
        .replaceAll(
            RegExp(r'\b(official|video|song|lyrical|lyric|full|hd|4k|audio|promo|teaser|ft\.?|feat\.?)\b',
                caseSensitive: false),
            ' ');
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
        if (results.isEmpty) continue;

        final songId = (results.first['id'] ?? '').toString();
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

  Future<bool> playYouTubeTrack(
    MusicTrack track, {
    int? requestId,
    bool Function()? shouldPlay,
  }) async {
    final req = requestId ?? _switchId;
    try {
      final streamUrl = await _resolveDirectAudioUrl(track).timeout(const Duration(seconds: 8));
      if (streamUrl == null || req != _switchId) return false;

      final item = MediaItem(
        id: track.id,
        album: 'Playing Now',
        title: track.title,
        artist: track.artist,
        duration: _parseDuration(track.durationFormatted),
        artUri: Uri.tryParse(track.thumbnail),
      );
      queue.add([item]);
      mediaItem.add(item);
      _completedDispatched = false;

      await _player
          .setAudioSource(
            AudioSource.uri(Uri.parse(streamUrl), tag: item),
          )
          .timeout(const Duration(seconds: 8));
      if (req != _switchId) return false;

      if (shouldPlay == null || shouldPlay()) {
        await _player.play();
      }
      _broadcastState();
      return true;
    } catch (_) {
      try {
        await _player.stop();
      } catch (_) {}
      return false;
    }
  }

  Duration _parseDuration(String formatted) {
    final parts = formatted.split(':').map(int.tryParse).toList();
    if (parts.length == 2 && parts[0] != null && parts[1] != null) {
      return Duration(minutes: parts[0]!, seconds: parts[1]!);
    }
    if (parts.length == 3 && parts[0] != null && parts[1] != null && parts[2] != null) {
      return Duration(hours: parts[0]!, minutes: parts[1]!, seconds: parts[2]!);
    }
    return const Duration(minutes: 3, seconds: 30);
  }

  @override
  Future<void> play() async {
    await _player.play();
    _broadcastState();
  }

  @override
  Future<void> pause() async {
    await _player.pause();
    _broadcastState();
  }

  @override
  Future<void> seek(Duration position) async {
    await _player.seek(position);
    _broadcastState();
  }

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
}
