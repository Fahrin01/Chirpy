import 'package:flutter/material.dart';
import '../utils/avatar_colors.dart';

class UserAvatar extends StatelessWidget {
  final String userId;
  final String name;
  final String photoUrl;
  final double radius;
  final bool showOnlineDot;
  final bool isOnline;

  const UserAvatar({
    super.key,
    required this.userId,
    required this.name,
    this.photoUrl = '',
    this.radius = 24,
    this.showOnlineDot = false,
    this.isOnline = false,
  });

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty || parts[0].isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final avatarColor = AvatarColors.forUser(userId);

    Widget avatar;
    if (photoUrl.isNotEmpty) {
      avatar = CircleAvatar(
        radius: radius,
        backgroundColor: avatarColor,
        backgroundImage: NetworkImage(photoUrl),
      );
    } else {
      avatar = CircleAvatar(
        radius: radius,
        backgroundColor: avatarColor,
        child: Text(
          _initials(name),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: radius * 0.65,
          ),
        ),
      );
    }

    if (!showOnlineDot) return avatar;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        if (isOnline)
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: radius * 0.5,
              height: radius * 0.5,
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50),
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}
