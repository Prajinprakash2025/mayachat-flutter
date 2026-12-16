import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat_models.dart';
import '../services/auth_service.dart';
import 'chat_room_screen.dart';
import 'music_screen.dart';

class HomeScreen extends StatefulWidget {
  final StaffUser currentUser;
  final VoidCallback onLogout;

  const HomeScreen({
    super.key,
    required this.currentUser,
    required this.onLogout,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SupabaseClient _client = Supabase.instance.client;
  final AuthService _authService = AuthService();
  int _selectedIndex = 0;
  List<ChatChannel> _channels = [];
  List<Map<String, dynamic>> _members = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWorkspaceData();
  }

  Future<void> _loadWorkspaceData() async {
    setState(() => _isLoading = true);
    try {
      final channelsData = await _client.from('channels').select().order('created_at', ascending: true);
      final presenceData = await _client.from('user_presence').select();

      if (!mounted) return;
      setState(() {
        _channels = (channelsData as List)
            .map((e) => ChatChannel.fromJson(e as Map<String, dynamic>))
            .where((c) => !c.name.startsWith('dm_'))
            .toList();
        _members = List<Map<String, dynamic>>.from(presenceData as List);
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLogout() async {
    await _authService.logout(widget.currentUser.id);
    widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['MayaChat Workspace', 'MayaChat Music', 'Profile'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex], style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (_selectedIndex == 0)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadWorkspaceData,
            ),
        ],
      ),
      body: _selectedIndex == 0
          ? _buildChatsTab()
          : _selectedIndex == 1
              ? const MusicScreen()
              : _buildProfileTab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum), label: 'Chats'),
          NavigationDestination(icon: Icon(Icons.music_note_outlined), selectedIcon: Icon(Icons.music_note), label: 'Music'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildChatsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _loadWorkspaceData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('CHANNELS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.grey)),
          const SizedBox(height: 8),
          if (_channels.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No channels found in workspace.', style: TextStyle(color: Colors.grey)),
            ),
          ..._channels.map(
            (channel) => ListTile(
              leading: Icon(channel.isPrivate ? Icons.lock_outline : Icons.tag, color: const Color(0xFF10B981)),
              title: Text(channel.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: channel.topic != null ? Text(channel.topic!, maxLines: 1, overflow: TextOverflow.ellipsis) : null,
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChatRoomScreen(channel: channel, currentUser: widget.currentUser),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const Text('TEAM MEMBERS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.grey)),
          const SizedBox(height: 8),
          ..._members.map((m) {
            final name = (m['name'] ?? 'Member').toString();
            final status = (m['status'] ?? 'offline').toString();
            final avatar = (m['avatar'] ?? '').toString();
            return ListTile(
              leading: Stack(
                children: [
                  CircleAvatar(
                    backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                    child: avatar.isEmpty ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?') : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: status == 'online' ? const Color(0xFF10B981) : Colors.grey,
                        shape: BoxShape.circle,
                        border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${m['role'] ?? 'member'} • ${m['department'] ?? 'team'}', style: const TextStyle(fontSize: 12)),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildProfileTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          CircleAvatar(
            radius: 42,
            backgroundImage: NetworkImage(widget.currentUser.avatar),
          ),
          const SizedBox(height: 14),
          Text(widget.currentUser.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(widget.currentUser.email, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Chip(
            label: Text('${widget.currentUser.role.toUpperCase()} • ${widget.currentUser.department.toUpperCase()}'),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _handleLogout,
              icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
              label: const Text('Sign Out', style: TextStyle(color: Colors.redAccent)),
            ),
          ),
        ],
      ),
    );
  }
}
