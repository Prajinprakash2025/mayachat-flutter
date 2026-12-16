import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';

class NowPlayingSheet extends StatelessWidget {
  final MusicPlayerController player;

  const NowPlayingSheet({super.key, required this.player});

  String _fmt(double sec) {
    final s = sec.isNaN || sec < 0 ? 0 : sec.floor();
    final m = s ~/ 60;
    final r = s % 60;
    return '$m:${r.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF121212);

    return AnimatedBuilder(
      animation: player,
      builder: (context, _) {
        final track = player.currentTrack;
        if (track == null) return const SizedBox.shrink();

        final liked = player.isLiked(track.id);
        final activeLyricIdx = player.lyricsLines.lastIndexWhere((l) => l.time <= player.position);

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [const Color(0xFF1B4332), const Color(0xFF121212)]
                  : [const Color(0xFFD9F3E4), const Color(0xFFFFFFFF)],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(Icons.keyboard_arrow_down_rounded, size: 30, color: textColor),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Text(
                        'PLAYING FROM SPOTIFY',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: textColor.withValues(alpha: 0.75),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: liked ? const Color(0xFF1ED760) : textColor,
                        ),
                        onPressed: () => player.toggleLike(track),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        track.thumbnail,
                        width: 296,
                        height: 296,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 296,
                          height: 296,
                          color: const Color(0xFF282828),
                          child: const Icon(Icons.music_note_rounded, size: 64, color: Color(0xFF1ED760)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textColor),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, color: textColor.withValues(alpha: 0.68)),
                  ),
                  const SizedBox(height: 14),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3.5,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                    ),
                    child: Slider(
                      value: player.position.clamp(0, player.duration),
                      min: 0,
                      max: player.duration,
                      activeColor: isDark ? Colors.white : const Color(0xFF1ED760),
                      inactiveColor: textColor.withValues(alpha: 0.2),
                      onChanged: (v) => player.seekTo(v),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_fmt(player.position), style: TextStyle(fontSize: 11, color: textColor.withValues(alpha: 0.7))),
                        Text(_fmt(player.duration), style: TextStyle(fontSize: 11, color: textColor.withValues(alpha: 0.7))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.shuffle_rounded,
                          color: player.isShuffle ? const Color(0xFF1ED760) : textColor.withValues(alpha: 0.75),
                        ),
                        onPressed: player.toggleShuffle,
                      ),
                      IconButton(
                        iconSize: 38,
                        color: textColor,
                        icon: const Icon(Icons.skip_previous_rounded),
                        onPressed: player.playPrevious,
                      ),
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark ? Colors.white : const Color(0xFF121212),
                        ),
                        child: player.isBuffering
                            ? Center(
                                child: SizedBox(
                                  width: 26,
                                  height: 26,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: isDark ? Colors.black : Colors.white,
                                  ),
                                ),
                              )
                            : IconButton(
                                iconSize: 36,
                                color: isDark ? Colors.black : Colors.white,
                                icon: Icon(player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                                onPressed: player.togglePlay,
                              ),
                      ),
                      IconButton(
                        iconSize: 38,
                        color: textColor,
                        icon: const Icon(Icons.skip_next_rounded),
                        onPressed: player.playNext,
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.repeat_rounded,
                          color: player.isRepeat ? const Color(0xFF1ED760) : textColor.withValues(alpha: 0.75),
                        ),
                        onPressed: player.toggleRepeat,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF14532D).withValues(alpha: isDark ? 0.55 : 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.lyrics_rounded, size: 16, color: Color(0xFF1ED760)),
                            const SizedBox(width: 6),
                            Text(
                              'Lyrics',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textColor),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (player.isLyricsLoading)
                          Text('Loading lyrics...', style: TextStyle(fontSize: 13, color: textColor.withValues(alpha: 0.7)))
                        else if (player.lyricsLines.isNotEmpty)
                          ...List.generate(player.lyricsLines.length, (i) {
                            final active = i == activeLyricIdx;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                player.lyricsLines[i].text,
                                style: TextStyle(
                                  fontSize: active ? 18 : 15,
                                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                                  color: active ? Colors.white : textColor.withValues(alpha: 0.52),
                                ),
                              ),
                            );
                          })
                        else if (player.plainLyrics != null && player.plainLyrics!.isNotEmpty)
                          Text(player.plainLyrics!, style: TextStyle(fontSize: 14, height: 1.5, color: textColor))
                        else
                          Text(
                            'No synced lyrics available for this track.',
                            style: TextStyle(fontSize: 13, color: textColor.withValues(alpha: 0.6)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
