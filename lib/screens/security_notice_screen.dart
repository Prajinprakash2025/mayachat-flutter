import 'package:flutter/material.dart';
import '../widgets/spotify_logo.dart';

class SecurityNoticeScreen extends StatefulWidget {
  final VoidCallback onAccepted;

  const SecurityNoticeScreen({super.key, required this.onAccepted});

  @override
  State<SecurityNoticeScreen> createState() => _SecurityNoticeScreenState();
}

class _SecurityNoticeScreenState extends State<SecurityNoticeScreen> {
  bool _hasConfirmed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF121212) : Colors.white;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF5F7F6);
    final textColor = isDark ? Colors.white : const Color(0xFF121212);
    final mutedColor = isDark ? const Color(0xFFB3B3B3) : const Color(0xFF555555);

    Widget bullet(IconData icon, String en, String ml) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFF1ED760).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: const Color(0xFF1ED760)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(en, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: textColor)),
                  const SizedBox(height: 3),
                  Text(ml, style: TextStyle(fontSize: 12.5, color: mutedColor, height: 1.35)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: SpotifyLogo(size: 50)),
                    const SizedBox(height: 14),
                    Text(
                      'Privacy & Security Notice',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: textColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'സുരക്ഷയും സ്വകാര്യതയും — ദയവായി വായിക്കുക',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: const Color(0xFF1ED760)),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF1ED760).withValues(alpha: 0.25)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          bullet(
                            Icons.verified_user_rounded,
                            'Not a Cracked / Modded App — Safe Workspace Player',
                            'ഇതൊരു Spotify crack അല്ലെങ്കിൽ mod app അല്ല. നമ്മുടെ ടീമിനായി നിർമ്മിച്ച ലളിതവും സുരക്ഷിതവുമായ ഒരു music player മാത്രമാണ്.',
                          ),
                          bullet(
                            Icons.phonelink_lock_rounded,
                            'Zero Phone Access — Your Data Stays Private',
                            'ഈ ആപ്പ് നിങ്ങളുടെ ഫോണിലെ Contacts, Gallery/Files, Camera, Mic, SMS, Location എന്നിവയൊന്നും എടുക്കുകയോ access ചെയ്യുകയോ ഇല്ല.',
                          ),
                          bullet(
                            Icons.wifi_rounded,
                            'Only Internet & Playlist Sync',
                            'പാട്ടുകൾ stream ചെയ്യാനും നിങ്ങളുടെ playlist-കളും liked songs-ഉം save ചെയ്യാനും മാത്രമാണ് Internet ഉപയോഗിക്കുന്നത്.',
                          ),
                          bullet(
                            Icons.lock_outline_rounded,
                            'No Official Spotify Login Needed',
                            'നിങ്ങളുടെ official Spotify അക്കൗണ്ട് password ഇവിടെ നൽകേണ്ടതില്ല. നമ്മുടെ വെബ്സൈറ്റ് (MayaChat) അക്കൗണ്ട് ഉപയോഗിച്ച് മാത്രം login ചെയ്യുക.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: textColor.withValues(alpha: 0.08))),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CheckboxListTile(
                    value: _hasConfirmed,
                    onChanged: (v) => setState(() => _hasConfirmed = v ?? false),
                    activeColor: const Color(0xFF1ED760),
                    checkColor: Colors.black,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      'I have read and understood / ഞാൻ ഇത് വായിച്ച് മനസ്സിലാക്കി',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textColor),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _hasConfirmed ? widget.onAccepted : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1ED760),
                        foregroundColor: Colors.black,
                        disabledBackgroundColor: textColor.withValues(alpha: 0.14),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      child: const Text(
                        'OK, Continue to Login',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
