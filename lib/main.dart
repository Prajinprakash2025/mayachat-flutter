import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/supabase_config.dart';
import 'controllers/music_player_controller.dart';
import 'controllers/theme_controller.dart';
import 'models/chat_models.dart';
import 'screens/login_screen.dart';
import 'screens/security_notice_screen.dart';
import 'screens/spotify_home_screen.dart';
import 'services/auth_service.dart';
import 'widgets/spotify_logo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  final themeController = ThemeController();
  await themeController.load();

  final playerController = MusicPlayerController();
  await playerController.init();

  runApp(SpotifyApp(
    themeController: themeController,
    playerController: playerController,
  ));
}

class SpotifyApp extends StatefulWidget {
  final ThemeController themeController;
  final MusicPlayerController playerController;

  const SpotifyApp({
    super.key,
    required this.themeController,
    required this.playerController,
  });

  @override
  State<SpotifyApp> createState() => _SpotifyAppState();
}

class _SpotifyAppState extends State<SpotifyApp> {
  static const _noticeAcceptedKey = 'mayachat_security_notice_accepted';
  final AuthService _authService = AuthService();
  StaffUser? _currentUser;
  bool _noticeAccepted = false;
  bool _isBootstrapping = true;

  @override
  void initState() {
    super.initState();
    _restoreUser();
  }

  Future<void> _restoreUser() async {
    final prefs = await SharedPreferences.getInstance();
    final accepted = prefs.getBool(_noticeAcceptedKey) ?? false;
    final user = await _authService.getSavedUser();
    if (user != null) {
      await widget.playerController.setActiveUser(user.id);
    }
    if (!mounted) return;
    setState(() {
      _noticeAccepted = accepted;
      _currentUser = user;
      _isBootstrapping = false;
    });
  }

  Future<void> _acceptNotice() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_noticeAcceptedKey, true);
    if (!mounted) return;
    setState(() => _noticeAccepted = true);
  }

  Future<void> _handleLogin(StaffUser user) async {
    await widget.playerController.setActiveUser(user.id);
    if (!mounted) return;
    setState(() => _currentUser = user);
  }

  Future<void> _handleLogout() async {
    final uid = _currentUser?.id;
    await _authService.logout(uid);
    await widget.playerController.setActiveUser(null);
    if (!mounted) return;
    setState(() => _currentUser = null);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'Spotify',
          debugShowCheckedModeBanner: false,
          themeMode: widget.themeController.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFFFFFFF),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1ED760),
              brightness: Brightness.light,
            ),
            splashFactory: InkSparkle.splashFactory,
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF121212),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1ED760),
              brightness: Brightness.dark,
              surface: const Color(0xFF121212),
            ),
            splashFactory: InkSparkle.splashFactory,
          ),
          home: _isBootstrapping
              ? const Scaffold(
                  backgroundColor: Color(0xFF121212),
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SpotifyLogo(size: 88),
                        SizedBox(height: 20),
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Color(0xFF1ED760),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : !_noticeAccepted
                  ? SecurityNoticeScreen(onAccepted: _acceptNotice)
                  : _currentUser == null
                      ? LoginScreen(onLoginSuccess: _handleLogin)
                      : SpotifyHomeScreen(
                      themeController: widget.themeController,
                      player: widget.playerController,
                      currentUser: _currentUser,
                      onLogout: _handleLogout,
                    ),
        );
      },
    );
  }
}
