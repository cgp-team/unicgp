import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.image,
    this.height = 128,
    this.width = double.infinity,
    this.fit = BoxFit.cover,
  });

  final String? image;
  final double height;
  final double width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final value = image?.trim();
    Widget placeholder() => Container(
          height: height,
          width: width,
          color: colors.secondaryContainer,
          alignment: Alignment.center,
          child: Icon(
            Icons.inventory_2_outlined,
            size: height.isFinite
                ? (height * 0.35).clamp(24.0, 96.0).toDouble()
                : 64,
            color: colors.onSurfaceVariant,
          ),
        );
    if (value?.startsWith('assets/') == true) {
      return Image.asset(
        value!,
        height: height,
        width: width,
        fit: fit,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, synchronous) {
          return frame == null && !synchronous ? placeholder() : child;
        },
        errorBuilder: (context, error, stackTrace) => placeholder(),
      );
    }
    return placeholder();
  }
}
