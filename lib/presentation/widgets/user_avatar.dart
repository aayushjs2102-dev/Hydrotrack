import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// A reusable avatar widget that shows the Firebase user's Google profile photo
/// when available, otherwise falls back to a default person icon.
class UserAvatar extends StatelessWidget {
  final double size;
  final Color? backgroundColor;
  final Color? iconColor;
  final Color? borderColor;
  final double borderWidth;

  const UserAvatar({
    super.key,
    this.size = 64,
    this.backgroundColor,
    this.iconColor,
    this.borderColor,
    this.borderWidth = 2,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final photoUrl = user?.photoURL;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor ?? AppColors.primary.withAlpha(25),
        border: Border.all(
          color: borderColor ?? AppColors.primary.withAlpha(80),
          width: borderWidth,
        ),
      ),
      child: ClipOval(
        child: photoUrl != null
            ? Image.network(
                photoUrl,
                fit: BoxFit.cover,
                width: size,
                height: size,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.person,
                  color: iconColor ?? AppColors.primary,
                  size: size * 0.5,
                ),
              )
            : Icon(
                Icons.person,
                color: iconColor ?? AppColors.primary,
                size: size * 0.5,
              ),
      ),
    );
  }
}
