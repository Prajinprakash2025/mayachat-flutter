import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:webview_flutter/webview_flutter.dart';
import '../config/supabase_config.dart';
import '../controllers/music_player_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/chat_models.dart';
import '../widgets/spotify_logo.dart';
import 'now_playing_sheet.dart';

class SpotifyHomeScreen extends StatefulWidget {
  final ThemeController themeController;
  final MusicPlayerController player;
  final StaffUser? currentUser;
  final VoidCallback? onLogout;

  const SpotifyHomeScreen({
    super.key,
    required this.themeController,
    required this.player,
    this.currentUser,
    this.onLogout,
  });

  @override
  State<SpotifyHomeScreen> createState() => _SpotifyHomeScreenState();
}

class _SpotifyHomeScreenState extends State<SpotifyHomeScreen> {
  static const _spotifyGreen = Color(0xFF1ED760);

  int _tabIndex = 0;
  String _selectedPill = 'all';
  late List<MusicTrack> _feedTracks = List<MusicTrack>.from(_seedByCategory['trending']!);
  final Map<String, List<MusicTrack>> _categoryCache = {
    for (final e in _seedByCategory.entries) e.key: List<MusicTrack>.from(e.value),
  };
  List<MusicTrack> _searchTracks = [];
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  static const Map<String, List<MusicTrack>> _seedByCategory = {
    'trending': [
      MusicTrack(id: 'P-jKtzUuVcM', title: 'Pavizha Mazha', artist: 'K.S. Harisankar', thumbnail: 'https://i.ytimg.com/vi/P-jKtzUuVcM/mqdefault.jpg', durationFormatted: '3:19'),
      MusicTrack(id: 'BddP6PYo2gs', title: 'Kesariya', artist: 'Arijit Singh, Pritam', thumbnail: 'https://i.ytimg.com/vi/BddP6PYo2gs/mqdefault.jpg', durationFormatted: '4:28'),
      MusicTrack(id: 'IqwIOlhfCak', title: 'Badass - Leo', artist: 'Anirudh Ravichander', thumbnail: 'https://i.ytimg.com/vi/IqwIOlhfCak/mqdefault.jpg', durationFormatted: '3:56'),
      MusicTrack(id: 'HLSYAscUXnQ', title: 'Puthiyoru Pathayil', artist: 'Varathan', thumbnail: 'https://i.ytimg.com/vi/HLSYAscUXnQ/mqdefault.jpg', durationFormatted: '3:04'),
      MusicTrack(id: '5Eqb_-j3FDA', title: 'Pasoori', artist: 'Ali Sethi, Shae Gill', thumbnail: 'https://i.ytimg.com/vi/5Eqb_-j3FDA/mqdefault.jpg', durationFormatted: '3:44'),
      MusicTrack(id: 'VAdGW7QDJiU', title: 'Chaleya', artist: 'Arijit Singh, Shilpa Rao', thumbnail: 'https://i.ytimg.com/vi/VAdGW7QDJiU/mqdefault.jpg', durationFormatted: '3:08'),
      MusicTrack(id: 'oZptUgr5kgE', title: 'Nin Koode Njan Illayo', artist: 'Justin Prabhakaran', thumbnail: 'https://i.ytimg.com/vi/oZptUgr5kgE/mqdefault.jpg', durationFormatted: '3:56'),
      MusicTrack(id: 'ElZfdU54Cp8', title: 'Apna Bana Le', artist: 'Arijit Singh, Sachin-Jigar', thumbnail: 'https://i.ytimg.com/vi/ElZfdU54Cp8/mqdefault.jpg', durationFormatted: '4:21'),
      MusicTrack(id: '6BbMethJZKo', title: 'Mayile - Moonwalk', artist: 'A.R. Rahman', thumbnail: 'https://i.ytimg.com/vi/6BbMethJZKo/mqdefault.jpg', durationFormatted: '4:33'),
    ],
    'malayalam': [
      MusicTrack(id: 'P-jKtzUuVcM', title: 'Pavizha Mazha', artist: 'K.S. Harisankar', thumbnail: 'https://i.ytimg.com/vi/P-jKtzUuVcM/mqdefault.jpg', durationFormatted: '3:19'),
      MusicTrack(id: 'HLSYAscUXnQ', title: 'Puthiyoru Pathayil', artist: 'Varathan', thumbnail: 'https://i.ytimg.com/vi/HLSYAscUXnQ/mqdefault.jpg', durationFormatted: '3:04'),
      MusicTrack(id: 'oZptUgr5kgE', title: 'Nin Koode Njan Illayo', artist: 'Justin Prabhakaran', thumbnail: 'https://i.ytimg.com/vi/oZptUgr5kgE/mqdefault.jpg', durationFormatted: '3:56'),
      MusicTrack(id: '7C6V0Eo6DrY', title: 'Unakke Nizhalaanen', artist: 'Sushin Shyam', thumbnail: 'https://i.ytimg.com/vi/7C6V0Eo6DrY/mqdefault.jpg', durationFormatted: '2:16'),
      MusicTrack(id: '5f1wS0e4G5w', title: 'Malayali Manka', artist: 'Saina Music Indie', thumbnail: 'https://i.ytimg.com/vi/5f1wS0e4G5w/mqdefault.jpg', durationFormatted: '4:04'),
    ],
    'tamil': [
      MusicTrack(id: 'IqwIOlhfCak', title: 'Badass - Leo', artist: 'Anirudh Ravichander', thumbnail: 'https://i.ytimg.com/vi/IqwIOlhfCak/mqdefault.jpg', durationFormatted: '3:56'),
      MusicTrack(id: '6BbMethJZKo', title: 'Mayile - Moonwalk', artist: 'A.R. Rahman', thumbnail: 'https://i.ytimg.com/vi/6BbMethJZKo/mqdefault.jpg', durationFormatted: '4:33'),
      MusicTrack(id: 'jZEA2mMwL1k', title: 'Mutta Kalakki', artist: 'G.V. Prakash Kumar', thumbnail: 'https://i.ytimg.com/vi/jZEA2mMwL1k/mqdefault.jpg', durationFormatted: '2:50'),
      MusicTrack(id: '-ZnYdmreOrk', title: 'Veezha Veera', artist: 'Sai Abhyankkar', thumbnail: 'https://i.ytimg.com/vi/-ZnYdmreOrk/mqdefault.jpg', durationFormatted: '3:59'),
      MusicTrack(id: '32si5cfrCNc', title: 'Why This Kolaveri Di', artist: 'Anirudh Ravichander', thumbnail: 'https://i.ytimg.com/vi/32si5cfrCNc/mqdefault.jpg', durationFormatted: '4:08'),
    ],
    'hindi': [
      MusicTrack(id: 'BddP6PYo2gs', title: 'Kesariya', artist: 'Arijit Singh, Pritam', thumbnail: 'https://i.ytimg.com/vi/BddP6PYo2gs/mqdefault.jpg', durationFormatted: '4:28'),
      MusicTrack(id: 'Umqb9KENgmk', title: 'Tum Hi Ho', artist: 'Arijit Singh, Mithoon', thumbnail: 'https://i.ytimg.com/vi/Umqb9KENgmk/mqdefault.jpg', durationFormatted: '4:22'),
      MusicTrack(id: 'ElZfdU54Cp8', title: 'Apna Bana Le', artist: 'Arijit Singh, Sachin-Jigar', thumbnail: 'https://i.ytimg.com/vi/ElZfdU54Cp8/mqdefault.jpg', durationFormatted: '4:21'),
      MusicTrack(id: 'VAdGW7QDJiU', title: 'Chaleya', artist: 'Arijit Singh, Shilpa Rao', thumbnail: 'https://i.ytimg.com/vi/VAdGW7QDJiU/mqdefault.jpg', durationFormatted: '3:08'),
      MusicTrack(id: 'hoNb6HuNmU0', title: 'Khairiyat', artist: 'Arijit Singh', thumbnail: 'https://i.ytimg.com/vi/hoNb6HuNmU0/mqdefault.jpg', durationFormatted: '4:40'),
    ],
    'lofi': [
      MusicTrack(id: '4xDzrJKXOOY', title: 'Synthwave Chill Radio', artist: 'Lofi Girl', thumbnail: 'https://i.ytimg.com/vi/4xDzrJKXOOY/mqdefault.jpg', durationFormatted: 'LIVE'),
      MusicTrack(id: 'wAPCSnAhhC8', title: 'Night Drive Synthwave', artist: 'Synthwave Beats', thumbnail: 'https://i.ytimg.com/vi/wAPCSnAhhC8/mqdefault.jpg', durationFormatted: 'LIVE'),
      MusicTrack(id: '5qap5aO4i9A', title: 'Lofi Hip Hop Radio', artist: 'Lofi Girl', thumbnail: 'https://i.ytimg.com/vi/5qap5aO4i9A/mqdefault.jpg', durationFormatted: 'LIVE'),
    ],
    'long-mixes': [
      MusicTrack(id: '4xDzrJKXOOY', title: 'Synthwave Chill Mix', artist: 'Lofi Girl', thumbnail: 'https://i.ytimg.com/vi/4xDzrJKXOOY/mqdefault.jpg', durationFormatted: '1:00:00'),
      MusicTrack(id: 'wAPCSnAhhC8', title: 'Night Drive Mix', artist: 'Synthwave Beats', thumbnail: 'https://i.ytimg.com/vi/wAPCSnAhhC8/mqdefault.jpg', durationFormatted: '1:30:00'),
    ],
  };

  final List<Map<String, String>> _topPills = const [
    {'id': 'all', 'label': 'All', 'cat': 'trending'},
    {'id': 'music', 'label': 'Music', 'cat': 'malayalam'},
    {'id': 'tamil', 'label': 'Tamil', 'cat': 'tamil'},
    {'id': 'hindi', 'label': 'Hindi', 'cat': 'hindi'},
    {'id': 'lofi', 'label': 'Lo-Fi', 'cat': 'lofi'},
    {'id': 'mixes', 'label': 'Mixes', 'cat': 'long-mixes'},
  ];

  final List<Map<String, dynamic>> _popularRadios = const [
    {'title': 'Arijit Singh', 'subtitle': 'Arijit Singh, Pritam, Alka Yagnik, A.R. Rahman...', 'query': 'Arijit Singh hit songs', 'color': Color(0xFFFDE68A), 'cover': 'https://i.ytimg.com/vi/BddP6PYo2gs/mqdefault.jpg'},
    {'title': 'K.S. Harisankar', 'subtitle': 'Harisankar, K.S. Chithra, Yesudas, M.G. Sreekumar...', 'query': 'malayalam melody hit songs', 'color': Color(0xFF99F6E4), 'cover': 'https://i.ytimg.com/vi/P-jKtzUuVcM/mqdefault.jpg'},
    {'title': 'Anirudh Ravichander', 'subtitle': 'Anirudh, Sai Abhyankkar, Ilaiyaraaja, Yuvan...', 'query': 'Anirudh Ravichander hit songs', 'color': Color(0xFFFCA5A5), 'cover': 'https://i.ytimg.com/vi/IqwIOlhfCak/mqdefault.jpg'},
    {'title': 'Sushin Shyam', 'subtitle': 'Sushin Shyam, Justin Prabhakaran, Rex Vijayan...', 'query': 'Sushin Shyam malayalam songs', 'color': Color(0xFFC4B5FD), 'cover': 'https://i.ytimg.com/vi/HLSYAscUXnQ/mqdefault.jpg'},
    {'title': 'A.R. Rahman', 'subtitle': 'A.R. Rahman, Hariharan, Chinmayi, Karthik...', 'query': 'A R Rahman hit songs', 'color': Color(0xFFFED7AA), 'cover': 'https://i.ytimg.com/vi/6BbMethJZKo/mqdefault.jpg'},
    {'title': 'Justin Prabhakaran', 'subtitle': 'Justin Prabhakaran, Hesham, Govind Vasantha...', 'query': 'Justin Prabhakaran malayalam songs', 'color': Color(0xFFA7F3D0), 'cover': 'https://i.ytimg.com/vi/oZptUgr5kgE/mqdefault.jpg'},
    {'title': 'G.V. Prakash', 'subtitle': 'G.V. Prakash, Dhanush, Saindhavi, Yuvan...', 'query': 'G V Prakash hit songs', 'color': Color(0xFFBFDBFE), 'cover': 'https://i.ytimg.com/vi/jZEA2mMwL1k/mqdefault.jpg'},
    {'title': 'Shreya Ghoshal', 'subtitle': 'Shreya Ghoshal, Sonu Nigam, K.S. Chithra...', 'query': 'Shreya Ghoshal malayalam hindi hits', 'color': Color(0xFFFBCFE8), 'cover': 'https://i.ytimg.com/vi/Umqb9KENgmk/mqdefault.jpg'},
    {'title': 'Pritam', 'subtitle': 'Pritam, KK, Mohit Chauhan, Arijit Singh...', 'query': 'Pritam best bollywood hits', 'color': Color(0xFFD9F99D), 'cover': 'https://i.ytimg.com/vi/ElZfdU54Cp8/mqdefault.jpg'},
    {'title': 'Lofi Chill', 'subtitle': 'Lofi Girl, Synthwave, Chill Beats, Study...', 'query': 'lofi chill beats', 'color': Color(0xFFE9D5FF), 'cover': 'https://i.ytimg.com/vi/4xDzrJKXOOY/mqdefault.jpg'},
  ];

  final List<Map<String, dynamic>> _chartsList = const [
    {'title': 'Hot Hits Malayalam', 'subtitle': 'K.S. Harisankar, Sushin Shyam, Justin Prabhakaran...', 'tag': 'HOT HITS', 'region': 'MALAYALAM', 'query': 'malayalam hit songs 2025 2026', 'color': Color(0xFF991B1B), 'cover': 'https://i.ytimg.com/vi/P-jKtzUuVcM/mqdefault.jpg'},
    {'title': 'Hot Hits Tamil', 'subtitle': 'Anirudh Ravichander, A.R. Rahman, G.V. Prakash...', 'tag': 'HOT HITS', 'region': 'TAMIL', 'query': 'tamil hit songs', 'color': Color(0xFF7F1D1D), 'cover': 'https://i.ytimg.com/vi/IqwIOlhfCak/mqdefault.jpg'},
    {'title': 'Hot Hits Hindi', 'subtitle': 'Arijit Singh, Pritam, Sachin-Jigar, Vishal Mishra...', 'tag': 'HOT HITS', 'region': 'HINDI', 'query': 'hindi hit songs', 'color': Color(0xFF3F6212), 'cover': 'https://i.ytimg.com/vi/VAdGW7QDJiU/mqdefault.jpg'},
    {'title': 'Viral 50 India', 'subtitle': 'Ali Sethi, Anuv Jain, Hanumankind, Dabzee...', 'tag': 'VIRAL 50', 'region': 'INDIA', 'query': 'viral indian songs', 'color': Color(0xFF1E3A8A), 'cover': 'https://i.ytimg.com/vi/5Eqb_-j3FDA/mqdefault.jpg'},
    {'title': 'Top 50 Global', 'subtitle': 'Ed Sheeran, The Weeknd, Bruno Mars, Dua Lipa...', 'tag': 'TOP 50', 'region': 'GLOBAL', 'query': 'top global pop hits', 'color': Color(0xFF065F46), 'cover': 'https://i.ytimg.com/vi/JGwWNGJdvx8/mqdefault.jpg'},
    {'title': 'Mollywood Top 25', 'subtitle': 'Varathan, Pachuvum, Athiran, Hridayam...', 'tag': 'TOP 25', 'region': 'MOLLYWOOD', 'query': 'malayalam movie hit songs', 'color': Color(0xFF7C2D12), 'cover': 'https://i.ytimg.com/vi/HLSYAscUXnQ/mqdefault.jpg'},
    {'title': 'Kollywood Beats', 'subtitle': 'Leo, Moonwalk, Youth, Jailer, Vikram...', 'tag': 'BEATS', 'region': 'KOLLYWOOD', 'query': 'tamil mass hit songs', 'color': Color(0xFF581C87), 'cover': 'https://i.ytimg.com/vi/6BbMethJZKo/mqdefault.jpg'},
    {'title': 'Bollywood Romance', 'subtitle': 'Aashiqui 2, Brahmastra, Bhediya, Jawan...', 'tag': 'ROMANCE', 'region': 'BOLLYWOOD', 'query': 'bollywood romantic songs', 'color': Color(0xFF831843), 'cover': 'https://i.ytimg.com/vi/Umqb9KENgmk/mqdefault.jpg'},
    {'title': 'Indie Malayalam', 'subtitle': 'Saina Music Indie, Dabzee, Job Kurian...', 'tag': 'INDIE', 'region': 'KERALA', 'query': 'malayalam indie songs', 'color': Color(0xFF115E59), 'cover': 'https://i.ytimg.com/vi/5f1wS0e4G5w/mqdefault.jpg'},
    {'title': 'Night Drive Lo-Fi', 'subtitle': 'Lofi Girl, Synthwave, Ambient Chill...', 'tag': 'LO-FI', 'region': 'NIGHT', 'query': 'synthwave night drive lofi', 'color': Color(0xFF312E81), 'cover': 'https://i.ytimg.com/vi/wAPCSnAhhC8/mqdefault.jpg'},
  ];

  final List<Map<String, dynamic>> _indiasBestList = const [
    {'title': 'Top Tracks of 2026 India', 'subtitle': 'Ali Sethi, Arijit Singh, Anuv Jain, Banjaare...', 'query': 'top indian songs 2026', 'cover': 'https://i.ytimg.com/vi/5Eqb_-j3FDA/mqdefault.jpg'},
    {'title': 'Top Artists of 2026 India', 'subtitle': 'Arijit Singh, Pritam, Anirudh Ravichander...', 'query': 'best of indian music artists', 'cover': 'https://i.ytimg.com/vi/BddP6PYo2gs/mqdefault.jpg'},
    {'title': 'Top Malayalam Tracks', 'subtitle': 'K.S. Harisankar, Sushin Shyam, Justin Prabhakaran...', 'query': 'malayalam melody hit songs', 'cover': 'https://i.ytimg.com/vi/oZptUgr5kgE/mqdefault.jpg'},
    {'title': 'Top Tamil Tracks', 'subtitle': 'Anirudh, A.R. Rahman, G.V. Prakash, Sai...', 'query': 'top tamil hits', 'cover': 'https://i.ytimg.com/vi/IqwIOlhfCak/mqdefault.jpg'},
    {'title': 'Top Hindi Tracks', 'subtitle': 'Arijit Singh, Mithoon, Sachin-Jigar...', 'query': 'top hindi hits', 'cover': 'https://i.ytimg.com/vi/ElZfdU54Cp8/mqdefault.jpg'},
    {'title': 'Malayalam Evergreen', 'subtitle': 'Yesudas, Chithra, Vidyasagar, Ouseppachan...', 'query': 'malayalam evergreen melody songs', 'cover': 'https://i.ytimg.com/vi/P-jKtzUuVcM/mqdefault.jpg'},
    {'title': 'South Indian Bests', 'subtitle': 'Malayalam, Tamil, Telugu Chartbusters...', 'query': 'south indian hit songs', 'color': Color(0xFF14532D), 'cover': 'https://i.ytimg.com/vi/7C6V0Eo6DrY/mqdefault.jpg'},
    {'title': '90s Hindi Gold', 'subtitle': 'Udit Narayan, Kumar Sanu, Alka Yagnik...', 'query': '90s hindi romantic hits', 'cover': 'https://i.ytimg.com/vi/Umqb9KENgmk/mqdefault.jpg'},
    {'title': 'Desi Hip-Hop & Rap', 'subtitle': 'Dabzee, Hanumankind, Divine, Karan Aujla...', 'query': 'indian rap hip hop hits', 'cover': 'https://i.ytimg.com/vi/jZEA2mMwL1k/mqdefault.jpg'},
    {'title': 'Chill Study Mix', 'subtitle': 'Instrumental, Lo-Fi, Acoustic Melodies...', 'query': 'chill lofi study beats', 'cover': 'https://i.ytimg.com/vi/4xDzrJKXOOY/mqdefault.jpg'},
  ];

  final List<Map<String, String>> _popularArtists = const [
    {'name': 'Arijit Singh', 'cover': 'https://i.ytimg.com/vi/BddP6PYo2gs/mqdefault.jpg'},
    {'name': 'K.S. Harisankar', 'cover': 'https://i.ytimg.com/vi/P-jKtzUuVcM/mqdefault.jpg'},
    {'name': 'Anirudh', 'cover': 'https://i.ytimg.com/vi/IqwIOlhfCak/mqdefault.jpg'},
    {'name': 'Sushin Shyam', 'cover': 'https://i.ytimg.com/vi/HLSYAscUXnQ/mqdefault.jpg'},
    {'name': 'A.R. Rahman', 'cover': 'https://i.ytimg.com/vi/6BbMethJZKo/mqdefault.jpg'},
    {'name': 'Justin Prabhakaran', 'cover': 'https://i.ytimg.com/vi/oZptUgr5kgE/mqdefault.jpg'},
    {'name': 'G.V. Prakash', 'cover': 'https://i.ytimg.com/vi/jZEA2mMwL1k/mqdefault.jpg'},
    {'name': 'Shreya Ghoshal', 'cover': 'https://i.ytimg.com/vi/Umqb9KENgmk/mqdefault.jpg'},
    {'name': 'Ali Sethi', 'cover': 'https://i.ytimg.com/vi/5Eqb_-j3FDA/mqdefault.jpg'},
    {'name': 'Ed Sheeran', 'cover': 'https://i.ytimg.com/vi/JGwWNGJdvx8/mqdefault.jpg'},
  ];

  final List<Map<String, dynamic>> _searchTopCards = const [
    {'label': 'Music', 'query': 'trending songs', 'color': Color(0xFFDC148C), 'cover': 'https://i.ytimg.com/vi/JGwWNGJdvx8/mqdefault.jpg'},
    {'label': 'Malayalam', 'query': 'malayalam hit songs', 'color': Color(0xFF006450), 'cover': 'https://i.ytimg.com/vi/P-jKtzUuVcM/mqdefault.jpg'},
    {'label': 'Tamil Hits', 'query': 'tamil hit songs', 'color': Color(0xFF1E3264), 'cover': 'https://i.ytimg.com/vi/IqwIOlhfCak/mqdefault.jpg'},
    {'label': 'Live Vibes', 'query': 'live concert songs', 'color': Color(0xFF8400E7), 'cover': 'https://i.ytimg.com/vi/5Eqb_-j3FDA/mqdefault.jpg'},
    {'label': 'Home of\nI-Pop', 'query': 'indian pop hits', 'color': Color(0xFF1E3264), 'cover': 'https://i.ytimg.com/vi/BddP6PYo2gs/mqdefault.jpg'},
    {'label': 'Made For\nYou', 'query': 'melody hit songs', 'color': Color(0xFF7D4B9E), 'cover': 'https://i.ytimg.com/vi/HLSYAscUXnQ/mqdefault.jpg'},
  ];

  final List<Map<String, String>> _discoverReels = const [
    {'tag': '#mollywood', 'query': 'malayalam evergreen songs', 'cover': 'https://i.ytimg.com/vi/oZptUgr5kgE/mqdefault.jpg'},
    {'tag': '#malayalam\nindie', 'query': 'malayalam indie songs', 'cover': 'https://i.ytimg.com/vi/5f1wS0e4G5w/mqdefault.jpg'},
    {'tag': '#partyhits', 'query': 'tamil hindi party songs', 'cover': 'https://i.ytimg.com/vi/IqwIOlhfCak/mqdefault.jpg'},
    {'tag': '#trending', 'query': 'trending indian songs', 'cover': 'https://i.ytimg.com/vi/5Eqb_-j3FDA/mqdefault.jpg'},
  ];

  final List<Map<String, dynamic>> _browseAllGenres = const [
    {'label': 'Gaming', 'query': 'gaming phonk edm', 'color': Color(0xFFE11D48), 'cover': 'https://i.ytimg.com/vi/kJQP7kiw5Fk/mqdefault.jpg'},
    {'label': 'K-pop', 'query': 'kpop hits', 'color': Color(0xFFDC2626), 'cover': 'https://i.ytimg.com/vi/JGwWNGJdvx8/mqdefault.jpg'},
    {'label': 'Workout\nMusic', 'query': 'workout gym songs', 'color': Color(0xFF6B7280), 'cover': 'https://i.ytimg.com/vi/IqwIOlhfCak/mqdefault.jpg'},
    {'label': 'RADAR', 'query': 'new indie viral songs', 'color': Color(0xFFA16207), 'cover': 'https://i.ytimg.com/vi/5Eqb_-j3FDA/mqdefault.jpg'},
    {'label': 'EQUAL', 'query': 'shreya ghoshal chithra hits', 'color': Color(0xFF15803D), 'cover': 'https://i.ytimg.com/vi/P-jKtzUuVcM/mqdefault.jpg'},
    {'label': 'Rock', 'query': 'indian rock thaikkudam bridge', 'color': Color(0xFF0F766E), 'cover': 'https://i.ytimg.com/vi/HLSYAscUXnQ/mqdefault.jpg'},
    {'label': 'Indian\nClassical', 'query': 'indian classical carnatic flute', 'color': Color(0xFF92400E), 'cover': 'https://i.ytimg.com/vi/hoNb6HuNmU0/mqdefault.jpg'},
    {'label': 'Instru-\nmental', 'query': 'peaceful piano guitar instrumental', 'color': Color(0xFF475569), 'cover': 'https://i.ytimg.com/vi/4xDzrJKXOOY/mqdefault.jpg'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCategory('trending', 'all');
    // Warm up other category tabs in background for 0ms instant switching
    for (final cat in ['malayalam', 'tamil', 'hindi', 'lofi']) {
      _prefetchCategory(cat);
    }
  }

  Future<void> _prefetchCategory(String category) async {
    try {
      final res = await http
          .get(Uri.parse('${SupabaseConfig.webApiBase}/api/music/search?category=$category&page=1'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final raw = (data['tracks'] as List?) ?? [];
        final parsed = raw.map((e) => MusicTrack.fromJson(e as Map<String, dynamic>)).toList();
        if (parsed.isNotEmpty) {
          final filtered = widget.player.personalizeFeed(parsed);
          _categoryCache[category] = filtered.isNotEmpty ? filtered : parsed;
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategory(String category, [String? pillId]) async {
    final cached = _categoryCache[category];
    setState(() {
      if (pillId != null) _selectedPill = pillId;
      if (cached != null && cached.isNotEmpty) {
        _feedTracks = cached;
      }
    });
    try {
      final uris = <Uri>[
        Uri.parse('${SupabaseConfig.webApiBase}/api/music/search?category=$category&page=1'),
        Uri.parse('${SupabaseConfig.webApiBase}/api/music/search?category=$category&page=2'),
      ];
      final topArtists = widget.player.topPreferredArtists;
      if (topArtists.isNotEmpty && (category == 'trending' || category == 'malayalam')) {
        uris.add(Uri.parse(
          '${SupabaseConfig.webApiBase}/api/music/search?q=${Uri.encodeComponent('${topArtists.first} songs')}',
        ));
      }

      final responses = await Future.wait(
        uris.map((u) => http.get(u).timeout(const Duration(seconds: 12))),
      );

      final combined = <MusicTrack>[];
      for (final res in responses) {
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final raw = (data['tracks'] as List?) ?? [];
          combined.addAll(raw.map((e) => MusicTrack.fromJson(e as Map<String, dynamic>)));
        }
      }

      if (!mounted || combined.isEmpty) return;
      final personalized = widget.player.personalizeFeed(combined);
      final finalTracks = personalized.isNotEmpty ? personalized : combined;
      _categoryCache[category] = finalTracks;
      final currentCat = _topPills.firstWhere((p) => p['id'] == _selectedPill, orElse: () => _topPills.first)['cat'];
      if (currentCat == category) {
        setState(() {
          _feedTracks = finalTracks;
        });
      }
    } catch (_) {}
  }

  Future<void> _runSearch(String query, {bool autoPlayFirst = false}) async {
    final q = query.trim();
    if (q.isEmpty) return;
    setState(() {
      _tabIndex = 1;
      _searchController.text = q;
      _isSearching = true;
    });
    try {
      final uri = Uri.parse('${SupabaseConfig.webApiBase}/api/music/search?q=${Uri.encodeComponent(q)}');
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final raw = (data['tracks'] as List?) ?? [];
        final parsed = raw.map((e) => MusicTrack.fromJson(e as Map<String, dynamic>)).toList();
        if (!mounted) return;
        final filtered = widget.player.personalizeFeed(parsed);
        final finalTracks = filtered.isNotEmpty ? filtered : parsed;
        setState(() => _searchTracks = finalTracks);
        if (autoPlayFirst && finalTracks.isNotEmpty) {
          widget.player.playTrack(finalTracks.first, contextList: finalTracks);
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _openNowPlaying() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => NowPlayingSheet(player: widget.player),
    );
  }

  Widget _safeNetworkImage(String url, {required double width, required double height, double radius = 4}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        url,
        width: width,
        height: height,
        cacheWidth: (width * 2).round(),
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => Container(
          width: width,
          height: height,
          color: const Color(0xFF282828),
          child: const Icon(Icons.music_note_rounded, color: _spotifyGreen),
        ),
      ),
    );
  }

  Widget _userAvatarBadge() {
    final initial = (widget.currentUser?.name ?? 'P').trim();
    final letter = initial.isNotEmpty ? initial[0].toUpperCase() : 'P';
    return GestureDetector(
      onTap: () => setState(() => _tabIndex = 2),
      child: CircleAvatar(
        radius: 17,
        backgroundColor: const Color(0xFF4D94D4),
        child: Text(
          letter,
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 15),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF121212) : const Color(0xFFFFFFFF);

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          if (!kIsWeb && widget.player.webController != null)
            Positioned(
              left: 0,
              top: 0,
              width: 200,
              height: 120,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.01,
                  child: RepaintBoundary(
                    child: WebViewWidget(controller: widget.player.webController!),
                  ),
                ),
              ),
            ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                if (_tabIndex == 0) _buildHomeTopPills(isDark),
                if (_tabIndex == 1) _buildSearchHeader(isDark),
                if (_tabIndex == 2) _buildLibraryHeader(isDark),
                Expanded(
                  child: IndexedStack(
                    index: _tabIndex,
                    children: [
                      _buildHomeTab(theme, isDark),
                      _buildSearchTab(theme, isDark),
                      _buildLibraryTab(theme, isDark),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: widget.player,
                    builder: (context, _) => _buildMiniPlayer(theme, isDark),
                  ),
                  _buildBottomNav(isDark),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Screenshot 1 Top Row: Circular blue P avatar + rounded pills (All, Music, Tamil, Hindi...)
  Widget _buildHomeTopPills(bool isDark) {
    final textColor = isDark ? Colors.white : const Color(0xFF121212);
    final pillBg = isDark ? const Color(0xFF2A2A2A) : const Color(0xFFEFEFEF);

    return SizedBox(
      height: 54,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _topPills.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          if (idx == 0) return _userAvatarBadge();
          final pill = _topPills[idx - 1];
          final active = pill['id'] == _selectedPill;
          return GestureDetector(
            onTap: () => _loadCategory(pill['cat']!, pill['id']!),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: active ? _spotifyGreen : pillBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: Text(
                  pill['label']!,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.black : textColor,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Screenshot 5 Search Header: Circular P + Search + Theme/Import buttons
  Widget _buildSearchHeader(bool isDark) {
    final textColor = isDark ? Colors.white : const Color(0xFF121212);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
      child: Row(
        children: [
          _userAvatarBadge(),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Search',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textColor),
            ),
          ),
          IconButton(
            onPressed: _showImportPlaylistDialog,
            tooltip: 'Import Spotify / YouTube',
            icon: Icon(Icons.download_for_offline_outlined, color: textColor, size: 23),
          ),
          IconButton(
            onPressed: widget.themeController.toggleTheme,
            tooltip: 'Switch Theme',
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: textColor, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildLibraryHeader(bool isDark) {
    final textColor = isDark ? Colors.white : const Color(0xFF121212);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
      child: Row(
        children: [
          _userAvatarBadge(),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your Library',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textColor),
            ),
          ),
          IconButton(
            onPressed: widget.themeController.toggleTheme,
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: textColor, size: 22),
          ),
          IconButton(
            onPressed: _showCreateSheet,
            icon: Icon(Icons.add_rounded, color: textColor, size: 28),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab(ThemeData theme, bool isDark) {
    final textColor = isDark ? Colors.white : const Color(0xFF121212);
    final mutedColor = isDark ? const Color(0xFFB3B3B3) : const Color(0xFF606060);
    final bottomPad = widget.player.currentTrack != null ? 150.0 : 86.0;

    // Group feed tracks into columns of 3 for "Start listening" horizontal carousel
    final columns = <List<MusicTrack>>[];
    for (int i = 0; i < _feedTracks.length && columns.length < 5; i += 3) {
      columns.add(_feedTracks.sublist(i, (i + 3).clamp(0, _feedTracks.length)));
    }

    return RefreshIndicator(
      color: _spotifyGreen,
      onRefresh: () => _loadCategory(
        _topPills.firstWhere((p) => p['id'] == _selectedPill, orElse: () => _topPills.first)['cat']!,
      ),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          // 1. "Jump into a session based on your tastes" + "Start listening"
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jump into a session based on your tastes',
                    style: TextStyle(fontSize: 12.5, color: mutedColor, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Start listening',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: textColor),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: SizedBox(
              height: 204,
              child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: columns.length,
                  itemBuilder: (context, colIdx) {
                    final col = columns[colIdx];
                    return Container(
                      width: MediaQuery.of(context).size.width * 0.84,
                      margin: const EdgeInsets.only(right: 14),
                      child: Column(
                        children: col.map((track) {
                          return InkWell(
                            onTap: () => widget.player.playTrack(track, contextList: _feedTracks),
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  _safeNetworkImage(track.thumbnail, width: 52, height: 52, radius: 4),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          track.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: widget.player.currentTrack?.id == track.id ? _spotifyGreen : textColor,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          track.artist,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 12.5, color: mutedColor),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.more_vert_rounded, size: 20, color: mutedColor),
                                    onPressed: () => _showAddToPlaylistSheet(track),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ),
            ),

          // When a specific genre/language pill is selected, show lots of songs right below Start listening
          if (_selectedPill != 'all') ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Text(
                  '${_topPills.firstWhere((p) => p['id'] == _selectedPill, orElse: () => _topPills.first)['label']} Songs (${_feedTracks.length})',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: textColor),
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, idx) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _buildTrackRow(_feedTracks[idx], _feedTracks, theme, isDark),
                ),
                childCount: _feedTracks.length,
              ),
            ),
          ],

          // 2. "Popular radio"
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: Text(
                'Popular radio',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: textColor),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 214,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _popularRadios.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, idx) {
                  final radio = _popularRadios[idx];
                  final bg = radio['color'] as Color;
                  return GestureDetector(
                    onTap: () => _runSearch(radio['query'] as String, autoPlayFirst: true),
                    child: SizedBox(
                      width: 156,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 156,
                            height: 156,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const SpotifyLogo(size: 16),
                                    Text(
                                      'RADIO',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1,
                                        color: Colors.black.withValues(alpha: 0.8),
                                      ),
                                    ),
                                  ],
                                ),
                                ClipOval(
                                  child: _safeNetworkImage(
                                    radio['cover'] as String,
                                    width: 82,
                                    height: 82,
                                    radius: 999,
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    radio['title'] as String,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            radio['subtitle'] as String,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: mutedColor, height: 1.25),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 3. "Charts"
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: Text(
                'Charts',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: textColor),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 210,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _chartsList.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, idx) {
                  final chart = _chartsList[idx];
                  return GestureDetector(
                    onTap: () => _runSearch(chart['query'] as String, autoPlayFirst: true),
                    child: SizedBox(
                      width: 156,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Stack(
                              children: [
                                _safeNetworkImage(
                                  chart['cover'] as String,
                                  width: 156,
                                  height: 156,
                                  radius: 6,
                                ),
                                Container(
                                  width: 156,
                                  height: 156,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        (chart['color'] as Color).withValues(alpha: 0.45),
                                        Colors.black.withValues(alpha: 0.8),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 10,
                                  left: 10,
                                  child: const SpotifyLogo(size: 16),
                                ),
                                Positioned(
                                  bottom: 12,
                                  left: 10,
                                  right: 10,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        chart['tag'] as String,
                                        style: const TextStyle(
                                          color: Color(0xFFBEF264),
                                          fontWeight: FontWeight.w900,
                                          fontSize: 18,
                                          height: 1,
                                        ),
                                      ),
                                      Text(
                                        chart['region'] as String,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            chart['subtitle'] as String,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: mutedColor, height: 1.25),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 4. "India's Best"
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: Text(
                "India's Best",
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: textColor),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 210,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _indiasBestList.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, idx) {
                  final item = _indiasBestList[idx];
                  return GestureDetector(
                    onTap: () => _runSearch(item['query'] as String, autoPlayFirst: true),
                    child: SizedBox(
                      width: 156,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Stack(
                              children: [
                                _safeNetworkImage(
                                  item['cover'] as String,
                                  width: 156,
                                  height: 156,
                                  radius: 6,
                                ),
                                Container(
                                  width: 156,
                                  height: 156,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.85),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(top: 10, left: 10, child: const SpotifyLogo(size: 16)),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Text(
                                    '2026',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.9),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 10,
                                  left: 10,
                                  right: 10,
                                  child: Text(
                                    item['title'] as String,
                                    maxLines: 2,
                                    style: const TextStyle(
                                      color: Color(0xFFBEF264),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      height: 1.15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item['subtitle'] as String,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: mutedColor, height: 1.25),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 5. "Popular artists" (Circular Avatars)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: Text(
                'Popular artists',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: textColor),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 176,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _popularArtists.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, idx) {
                  final artist = _popularArtists[idx];
                  return GestureDetector(
                    onTap: () => _runSearch('${artist['name']} hit songs', autoPlayFirst: true),
                    child: SizedBox(
                      width: 132,
                      child: Column(
                        children: [
                          ClipOval(
                            child: _safeNetworkImage(
                              artist['cover']!,
                              width: 132,
                              height: 132,
                              radius: 999,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            artist['name']!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textColor),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          SliverToBoxAdapter(child: SizedBox(height: bottomPad)),
        ],
      ),
    );
  }

  Widget _buildSearchTab(ThemeData theme, bool isDark) {
    final textColor = isDark ? Colors.white : const Color(0xFF121212);
    final bottomPad = widget.player.currentTrack != null ? 150.0 : 86.0;

    Widget buildCategoryGrid(List<Map<String, dynamic>> items) {
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.95,
        ),
        itemCount: items.length,
        itemBuilder: (context, idx) {
          final cat = items[idx];
          return GestureDetector(
            onTap: () => _runSearch(cat['query'] as String),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: cat['color'] as Color),
                  Positioned(
                    right: -10,
                    bottom: -4,
                    child: Transform.rotate(
                      angle: 0.4,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(5),
                          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
                        ),
                        child: _safeNetworkImage(
                          cat['cover'] as String,
                          width: 64,
                          height: 64,
                          radius: 5,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Text(
                        cat['label'] as String,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
      children: [
        // White Spotify Search Bar (Screenshot 5 & 6)
        TextField(
          controller: _searchController,
          onSubmitted: _runSearch,
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w600, fontSize: 15),
          decoration: InputDecoration(
            hintText: 'What do you want to listen to?',
            hintStyle: const TextStyle(color: Color(0xFF404040), fontWeight: FontWeight.w600, fontSize: 15),
            prefixIcon: const Icon(Icons.search_rounded, color: Colors.black, size: 26),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, color: Colors.black87),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchTracks = []);
                    },
                  )
                : null,
            filled: true,
            fillColor: isDark ? Colors.white : const Color(0xFFF0F0F0),
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 16),

        if (_isSearching)
          const Padding(
            padding: EdgeInsets.all(36),
            child: Center(child: CircularProgressIndicator(color: _spotifyGreen)),
          )
        else if (_searchTracks.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Search Results', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textColor)),
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchTracks = []);
                },
                child: const Text('Clear', style: TextStyle(color: _spotifyGreen, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          ..._searchTracks.map((t) => _buildTrackRow(t, _searchTracks, theme, isDark)),
        ] else ...[
          // 1. Top 6 colorful category cards (Screenshot 5)
          buildCategoryGrid(_searchTopCards),
          const SizedBox(height: 22),

          // 2. "Discover something new" vertical portrait cards (#mollywood, #malayalam indie...)
          Text(
            'Discover something new',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textColor),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 178,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _discoverReels.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                final reel = _discoverReels[idx];
                return GestureDetector(
                  onTap: () => _runSearch(reel['query']!, autoPlayFirst: true),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      children: [
                        _safeNetworkImage(reel['cover']!, width: 118, height: 178, radius: 10),
                        Container(
                          width: 118,
                          height: 178,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Colors.black.withValues(alpha: 0.85)],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: Text(
                            reel['tag']!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 22),

          // 3. "Browse all" (Screenshot 6)
          Text(
            'Browse all',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textColor),
          ),
          const SizedBox(height: 12),
          buildCategoryGrid(_browseAllGenres),
        ],
      ],
    );
  }

  void _showCreateSheet() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const CircleAvatar(backgroundColor: _spotifyGreen, child: Icon(Icons.playlist_add_rounded, color: Colors.black)),
                title: const Text('Create Playlist', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Build a custom playlist synced to your account'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showCreatePlaylistDialog();
                },
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF282828), child: Icon(Icons.download_rounded, color: _spotifyGreen)),
                title: const Text('Import from Spotify or YouTube', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Paste any public Spotify or YouTube playlist link'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showImportPlaylistDialog();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCreatePlaylistDialog([MusicTrack? initialTrack]) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist name (e.g. Malayalam Chill)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            style: FilledButton.styleFrom(backgroundColor: _spotifyGreen, foregroundColor: Colors.black),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      await widget.player.createPlaylist(name, initialTrack: initialTrack);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Created playlist "$name"')),
        );
      }
    }
  }

  Future<void> _showImportPlaylistDialog() async {
    final urlController = TextEditingController();
    bool importing = false;
    String? errorMsg;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Import Spotify / YouTube'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste any public Spotify playlist/album link or YouTube playlist/Mix link:',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'https://open.spotify.com/playlist/... or youtube.com/...',
                  border: OutlineInputBorder(),
                ),
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 8),
                Text(errorMsg!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: importing ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: importing
                  ? null
                  : () async {
                      setDialogState(() {
                        importing = true;
                        errorMsg = null;
                      });
                      try {
                        final pl = await widget.player.importPlaylistFromUrl(urlController.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          setState(() => _tabIndex = 2);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Imported "${pl.name}" (${pl.tracks.length} songs)')),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          importing = false;
                          errorMsg = e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: _spotifyGreen, foregroundColor: Colors.black),
              icon: importing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : const Icon(Icons.download_rounded, size: 18),
              label: Text(importing ? 'Importing...' : 'Import & Play'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddToPlaylistSheet(MusicTrack track) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add "${track.title}"', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              ListTile(
                leading: const CircleAvatar(backgroundColor: _spotifyGreen, child: Icon(Icons.queue_music_rounded, color: Colors.black)),
                title: const Text('Add to Up Next Queue', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  widget.player.addToQueue(track);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Added to Up Next queue'), duration: Duration(seconds: 1)),
                  );
                },
              ),
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.add_rounded)),
                title: const Text('Create New Playlist', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  _showCreatePlaylistDialog(track);
                },
              ),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.redAccent.withValues(alpha: 0.16),
                  child: const Icon(Icons.thumb_down_off_alt_rounded, color: Colors.redAccent),
                ),
                title: const Text('Not interested (Hide song)', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.redAccent)),
                subtitle: const Text('Stop recommending similar tracks', style: TextStyle(fontSize: 11)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await widget.player.dislikeTrack(track);
                  if (mounted) {
                    setState(() {
                      _feedTracks = _feedTracks.where((t) => t.id != track.id).toList();
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Hidden from recommendations'), duration: Duration(seconds: 2)),
                    );
                  }
                },
              ),
              const Divider(),
              if (widget.player.playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No playlists yet. Create one above!', style: TextStyle(color: Colors.grey, fontSize: 13)),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: widget.player.playlists.length,
                    itemBuilder: (_, i) {
                      final pl = widget.player.playlists[i];
                      return ListTile(
                        leading: pl.coverUrl != null
                            ? _safeNetworkImage(pl.coverUrl!, width: 40, height: 40, radius: 6)
                            : const SizedBox(width: 40, height: 40, child: Icon(Icons.music_note_rounded)),
                        title: Text(pl.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${pl.tracks.length} songs'),
                        onTap: () async {
                          final added = await widget.player.addTrackToPlaylist(pl.id, track);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(added ? 'Added to "${pl.name}"' : 'Already in "${pl.name}"'),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPlaylistDetail(UserPlaylist playlist) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnimatedBuilder(
          animation: widget.player,
          builder: (context, _) {
            final currentPl = widget.player.playlists.firstWhere(
              (p) => p.id == playlist.id,
              orElse: () => playlist,
            );
            return Scaffold(
              appBar: AppBar(
                title: Text(currentPl.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                    onPressed: () async {
                      await widget.player.deletePlaylist(currentPl.id);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                ],
              ),
              body: currentPl.tracks.isEmpty
                  ? const Center(child: Text('No songs in this playlist yet.', style: TextStyle(color: Colors.grey)))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: currentPl.tracks.length + 1,
                      itemBuilder: (ctx, i) {
                        if (i == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: FilledButton.icon(
                              onPressed: () => widget.player.playTrack(currentPl.tracks.first, contextList: currentPl.tracks),
                              style: FilledButton.styleFrom(backgroundColor: _spotifyGreen, foregroundColor: Colors.black),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          );
                        }
                        final t = currentPl.tracks[i - 1];
                        return ListTile(
                          onTap: () => widget.player.playTrack(t, contextList: currentPl.tracks),
                          leading: _safeNetworkImage(t.thumbnail, width: 46, height: 46, radius: 6),
                          title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                          trailing: IconButton(
                            icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                            onPressed: () => widget.player.removeTrackFromPlaylist(currentPl.id, t.id),
                          ),
                        );
                      },
                    ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLibraryTab(ThemeData theme, bool isDark) {
    final bottomPad = widget.player.currentTrack != null ? 150.0 : 86.0;
    final cardBg = isDark ? const Color(0xFF222222) : const Color(0xFFF3F3F3);

    return AnimatedBuilder(
      animation: widget.player,
      builder: (context, _) {
        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
          children: [
            if (widget.currentUser != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    _safeNetworkImage(widget.currentUser!.avatar, width: 44, height: 44, radius: 999),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.currentUser!.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          Text(widget.currentUser!.email, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ),
                    if (widget.onLogout != null)
                      TextButton.icon(
                        onPressed: widget.onLogout,
                        icon: const Icon(Icons.logout_rounded, size: 18, color: Colors.redAccent),
                        label: const Text('Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _showCreatePlaylistDialog(),
                    style: FilledButton.styleFrom(backgroundColor: _spotifyGreen, foregroundColor: Colors.black),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New Playlist', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _showImportPlaylistDialog,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Spotify / YT', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: _spotifyGreen),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Dark / Light Theme', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Switch(
                    value: isDark,
                    activeThumbColor: _spotifyGreen,
                    onChanged: (_) => widget.themeController.toggleTheme(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('Your Playlists (${widget.player.playlists.length})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (widget.player.playlists.isEmpty)
              Text(
                'Create a playlist or import from Spotify / YouTube.',
                style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 13),
              )
            else
              ...widget.player.playlists.map(
                (pl) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  onTap: () => _openPlaylistDetail(pl),
                  leading: pl.coverUrl != null
                      ? _safeNetworkImage(pl.coverUrl!, width: 48, height: 48, radius: 6)
                      : Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: _spotifyGreen.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.queue_music_rounded, color: _spotifyGreen),
                        ),
                  title: Text(pl.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${pl.tracks.length} songs', style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
            const SizedBox(height: 18),
            Text('Liked Songs (${widget.player.likedTracks.length})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (widget.player.likedTracks.isEmpty)
              Text(
                'Tap the heart icon on any song to save it here.',
                style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 13),
              )
            else
              ...widget.player.likedTracks.map((t) => _buildTrackRow(t, widget.player.likedTracks, theme, isDark)),
            const SizedBox(height: 18),
            Text('Recently Played (${widget.player.recentTracks.length})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (widget.player.recentTracks.isEmpty)
              Text(
                'Songs you listen to will appear here.',
                style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 13),
              )
            else
              ...widget.player.recentTracks.map((t) => _buildTrackRow(t, widget.player.recentTracks, theme, isDark)),
          ],
        );
      },
    );
  }

  Widget _buildTrackRow(MusicTrack track, List<MusicTrack> contextList, ThemeData theme, bool isDark) {
    final textColor = isDark ? Colors.white : const Color(0xFF121212);
    final mutedColor = isDark ? const Color(0xFFB3B3B3) : const Color(0xFF606060);

    return AnimatedBuilder(
      animation: widget.player,
      builder: (context, _) {
        final isActive = widget.player.currentTrack?.id == track.id;
        final liked = widget.player.isLiked(track.id);
        return InkWell(
          onTap: () => widget.player.playTrack(track, contextList: contextList),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
            child: Row(
              children: [
                _safeNetworkImage(track.thumbnail, width: 48, height: 48, radius: 4),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isActive ? _spotifyGreen : textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${track.artist} • ${track.durationFormatted}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: mutedColor),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: 20,
                    color: liked ? _spotifyGreen : mutedColor,
                  ),
                  onPressed: () => widget.player.toggleLike(track),
                ),
                IconButton(
                  icon: Icon(Icons.more_vert_rounded, size: 20, color: mutedColor),
                  onPressed: () => _showAddToPlaylistSheet(track),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMiniPlayer(ThemeData theme, bool isDark) {
    final track = widget.player.currentTrack;
    if (track == null) return const SizedBox.shrink();
    final progress = (widget.player.position / widget.player.duration).clamp(0.0, 1.0);
    final barColor = isDark ? const Color(0xFF21342B) : const Color(0xFFE9F7EE);
    final textColor = isDark ? Colors.white : const Color(0xFF121212);
    final subColor = isDark ? const Color(0xFFB3C7BD) : const Color(0xFF4B5E53);

    return GestureDetector(
      onTap: _openNowPlaying,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 4),
        decoration: BoxDecoration(
          color: barColor,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 6, 7),
              child: Row(
                children: [
                  _safeNetworkImage(track.thumbnail, width: 40, height: 40, radius: 5),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: textColor),
                        ),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: subColor),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      widget.player.isLiked(track.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: widget.player.isLiked(track.id) ? _spotifyGreen : subColor,
                      size: 19,
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => widget.player.toggleLike(track),
                  ),
                  IconButton(
                    icon: Icon(Icons.skip_previous_rounded, size: 24, color: textColor),
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.player.playPrevious,
                  ),
                  IconButton(
                    icon: widget.player.isBuffering
                        ? SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: isDark ? _spotifyGreen : const Color(0xFF121212),
                            ),
                          )
                        : Icon(
                            widget.player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            size: 28,
                            color: textColor,
                          ),
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.player.togglePlay,
                  ),
                  IconButton(
                    icon: Icon(Icons.skip_next_rounded, size: 24, color: textColor),
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.player.playNext,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: widget.player.isBuffering ? null : progress,
                  minHeight: 2,
                  backgroundColor: textColor.withValues(alpha: 0.15),
                  valueColor: AlwaysStoppedAnimation(isDark ? Colors.white : _spotifyGreen),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Screenshot 1-6 Bottom Bar: Home, Search, Your Library, Create (+)
  Widget _buildBottomNav(bool isDark) {
    final activeColor = isDark ? Colors.white : const Color(0xFF121212);
    final inactiveColor = isDark ? const Color(0xFFA7A7A7) : const Color(0xFF707070);

    Widget navItem(int idx, IconData activeIcon, IconData icon, String label, {VoidCallback? onTapOverride}) {
      final selected = _tabIndex == idx;
      return Expanded(
        child: InkWell(
          onTap: onTapOverride ?? () => setState(() => _tabIndex = idx),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(selected ? activeIcon : icon, color: selected ? activeColor : inactiveColor, size: 24),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? activeColor : inactiveColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [const Color(0xFF121212).withValues(alpha: 0.94), const Color(0xFF000000)]
              : [Colors.white.withValues(alpha: 0.95), Colors.white],
        ),
      ),
      child: Row(
        children: [
          navItem(0, Icons.home_rounded, Icons.home_outlined, 'Home'),
          navItem(1, Icons.search_rounded, Icons.search_rounded, 'Search'),
          navItem(2, Icons.library_music_rounded, Icons.library_music_outlined, 'Your Library'),
          navItem(-1, Icons.add_rounded, Icons.add_rounded, 'Create', onTapOverride: _showCreateSheet),
        ],
      ),
    );
  }
}
