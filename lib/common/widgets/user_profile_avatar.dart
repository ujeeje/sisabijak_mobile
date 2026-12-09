import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../constants/api_endpoints.dart';
import '../constants/colors.dart';

/// Avatar lingkaran profil pengguna yang menampilkan:
/// 1. Foto lokal baru ([previewBytes]) saat sedang memilih foto di Edit Profile
/// 2. Foto profil dari server ([photoUrl], otomatis menormalisasi path relatif `/media/...`)
/// 3. Fallback inisial nama dengan palet SisaBijak jika belum ada foto atau gagal dimuat.
class UserProfileAvatar extends StatelessWidget {
  final String displayName;
  final String? photoUrl;
  final Uint8List? previewBytes;
  final double size;
  final bool darkVariant;
  final Color? borderColor;
  final double borderWidth;
  final bool showEditBadge;

  const UserProfileAvatar({
    super.key,
    required this.displayName,
    this.photoUrl,
    this.previewBytes,
    this.size = 44,
    this.darkVariant = false,
    this.borderColor,
    this.borderWidth = 1.5,
    this.showEditBadge = false,
  });

  static String resolvePhotoUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '${ApiEndpoints.baseUrl}$trimmed';
    }
    return '${ApiEndpoints.baseUrl}/$trimmed';
  }

  static String computeInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'SB';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = resolvePhotoUrl(photoUrl);
    final effectiveBorderColor =
        borderColor ??
        (darkVariant
            ? Colors.white
            : AppColors.figmaPinePrimary.withValues(alpha: 0.25));

    Widget buildFallback() {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: darkVariant
                ? const [AppColors.figmaForestBrand, AppColors.figmaPinePrimary]
                : const [AppColors.figmaSageCard, Color(0xFFCDE0CA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          computeInitials(displayName),
          style: TextStyle(
            color: darkVariant ? Colors.white : AppColors.figmaForestBrand,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.34,
          ),
        ),
      );
    }

    Widget content;
    if (previewBytes != null && previewBytes!.isNotEmpty) {
      content = Image.memory(
        previewBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => buildFallback(),
      );
    } else if (resolvedUrl.isNotEmpty) {
      content = Image.network(
        resolvedUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => buildFallback(),
      );
    } else {
      content = buildFallback();
    }

    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: effectiveBorderColor, width: borderWidth),
      ),
      child: ClipOval(child: content),
    );

    if (!showEditBadge) return avatar;

    final badgeSize = (size * 0.32).clamp(22.0, 30.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: badgeSize,
            height: badgeSize,
            decoration: BoxDecoration(
              color: AppColors.figmaPinePrimary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Icon(
              Icons.camera_alt_rounded,
              color: Colors.white,
              size: badgeSize * 0.56,
            ),
          ),
        ),
      ],
    );
  }
}
