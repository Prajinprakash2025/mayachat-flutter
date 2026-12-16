class StaffUser {
  final String id;
  final String name;
  final String email;
  final String avatar;
  final String role;
  final String department;

  const StaffUser({
    required this.id,
    required this.name,
    required this.email,
    required this.avatar,
    required this.role,
    required this.department,
  });

  factory StaffUser.fromJson(Map<String, dynamic> json) {
    final name = (json['full_name'] ?? json['name'] ?? 'Member').toString();
    final email = (json['email'] ?? '').toString();
    final avatar = (json['avatar_url'] ?? json['avatar'] ?? '').toString();
    return StaffUser(
      id: (json['id'] ?? json['user_id'] ?? '').toString(),
      name: name,
      email: email,
      avatar: avatar.isNotEmpty
          ? avatar
          : 'https://api.dicebear.com/7.x/initials/svg?seed=${Uri.encodeComponent(name)}',
      role: (json['role'] ?? 'member').toString(),
      department: (json['department'] ?? 'dev').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'avatar': avatar,
        'role': role,
        'department': department,
      };
}

class ChatChannel {
  final String id;
  final String name;
  final String? topic;
  final bool isPrivate;

  const ChatChannel({
    required this.id,
    required this.name,
    this.topic,
    this.isPrivate = false,
  });

  factory ChatChannel.fromJson(Map<String, dynamic> json) {
    return ChatChannel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'general').toString(),
      topic: json['topic']?.toString(),
      isPrivate: json['is_private'] == true,
    );
  }
}

class ChatMessage {
  final String id;
  final String channelId;
  final String senderId;
  final String senderName;
  final String senderAvatar;
  final String content;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.channelId,
    required this.senderId,
    required this.senderName,
    required this.senderAvatar,
    required this.content,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final senderName = (json['sender_name'] ?? 'Colleague').toString();
    final avatar = (json['sender_avatar'] ?? '').toString();
    return ChatMessage(
      id: (json['id'] ?? '').toString(),
      channelId: (json['channel_id'] ?? '').toString(),
      senderId: (json['sender_id'] ?? '').toString(),
      senderName: senderName,
      senderAvatar: avatar.isNotEmpty
          ? avatar
          : 'https://api.dicebear.com/7.x/bottts/svg?seed=${Uri.encodeComponent(senderName)}',
      content: (json['content'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class MusicTrack {
  final String id;
  final String title;
  final String artist;
  final String thumbnail;
  final String durationFormatted;

  const MusicTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.thumbnail,
    required this.durationFormatted,
  });

  factory MusicTrack.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString();
    return MusicTrack(
      id: id,
      title: (json['title'] ?? 'Unknown Track').toString(),
      artist: (json['artist'] ?? 'Unknown Artist').toString(),
      thumbnail: (json['thumbnail'] ?? 'https://i.ytimg.com/vi/$id/hqdefault.jpg').toString(),
      durationFormatted: (json['durationFormatted'] ?? '3:30').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'thumbnail': thumbnail,
        'durationFormatted': durationFormatted,
      };
}

class UserPlaylist {
  final String id;
  final String name;
  final String? coverUrl;
  final List<MusicTrack> tracks;

  const UserPlaylist({
    required this.id,
    required this.name,
    this.coverUrl,
    required this.tracks,
  });

  factory UserPlaylist.fromJson(Map<String, dynamic> json) {
    final rawTracks = (json['tracks'] as List?) ?? [];
    return UserPlaylist(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'My Playlist').toString(),
      coverUrl: json['coverUrl']?.toString(),
      tracks: rawTracks.map((e) => MusicTrack.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'coverUrl': coverUrl ?? (tracks.isNotEmpty ? tracks.first.thumbnail : null),
        'tracks': tracks.map((t) => t.toJson()).toList(),
      };
}
