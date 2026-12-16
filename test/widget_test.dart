import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mayachat_flutter/controllers/music_player_controller.dart';
import 'package:mayachat_flutter/controllers/theme_controller.dart';
import 'package:mayachat_flutter/screens/security_notice_screen.dart';
import 'package:mayachat_flutter/screens/spotify_home_screen.dart';
import 'package:mayachat_flutter/utils/saavn_des.dart';

void main() {
  test('DES-ECB decrypts encrypted audio URL to 320kbps aac stream', () {
    const enc = 'ID2ieOjCrwfgWvL5sXl4B1ImC5QfbsDyOiwuA7fSGH7GbBXCGwqDK9aeBrO/A9K2vGJNGTMXZGssyHI0luoghBw7tS9a8Gtq';
    expect(
      decryptSaavnMediaUrl(enc),
      'https://aac.saavncdn.com/485/28d223dd762ff6dc232df2e2ed05e4a4_320.mp4',
    );
  });

  testWidgets('Security Notice requires confirmation before continuing', (WidgetTester tester) async {
    bool accepted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: SecurityNoticeScreen(onAccepted: () => accepted = true),
      ),
    );

    expect(find.text('Privacy & Security Notice'), findsOneWidget);
    await tester.tap(find.text('OK, Continue to Login'));
    expect(accepted, isFalse);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('OK, Continue to Login'));
    expect(accepted, isTrue);
  });

  testWidgets('Spotify Home UI renders core sections and nav', (WidgetTester tester) async {
    final themeController = ThemeController();
    final playerController = MusicPlayerController();

    await tester.pumpWidget(
      MaterialApp(
        home: SpotifyHomeScreen(
          themeController: themeController,
          player: playerController,
        ),
      ),
    );

    expect(find.text('Start listening'), findsOneWidget);
    expect(find.text('Popular radio'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Your Library'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
  });
}
