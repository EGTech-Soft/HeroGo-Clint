import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:tayer/util/images.dart';
import 'package:flutter/cupertino.dart';

class CustomImage extends StatelessWidget {
  final String image;
  final double? height;
  final double? width;
  final BoxFit? fit;
  final bool isNotification;
  final String placeholder;
  final bool isHovered;
  const CustomImage({
    super.key,
    required this.image,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.isNotification = false,
    this.placeholder = '',
    this.isHovered = false,
  });

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = width != null && width!.isFinite
        ? math.min((width! * pixelRatio).round(), 1600)
        : null;
    final cacheHeight = height != null && height!.isFinite
        ? math.min((height! * pixelRatio).round(), 1600)
        : null;

    return AnimatedScale(
      scale: isHovered ? 1.1 : 1.0, // Scale to 1.2 when hovered
      duration: const Duration(milliseconds: 300), // Animation duration
      curve: Curves.easeInOut,
      child: CachedNetworkImage(
        imageUrl: image,
        height: height,
        width: width,
        fit: fit,
        memCacheWidth: cacheWidth,
        memCacheHeight: cacheHeight,
        maxWidthDiskCache: cacheWidth,
        maxHeightDiskCache: cacheHeight,
        fadeInDuration: Duration.zero,
        useOldImageOnUrlChange: true,
        placeholder: (context, url) => Image.asset(
          placeholder.isNotEmpty
              ? placeholder
              : isNotification
              ? Images.notificationPlaceholder
              : Images.placeholder,
          height: height,
          width: width,
          fit: fit,
        ),
        errorWidget: (context, url, error) => Image.asset(
          placeholder.isNotEmpty
              ? placeholder
              : isNotification
              ? Images.notificationPlaceholder
              : Images.placeholder,
          height: height,
          width: width,
          fit: fit,
        ),
      ),
    );
  }
}
