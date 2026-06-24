import 'package:flutter/material.dart';

class ProgressStars extends StatelessWidget {
  final int total;
  final int filled;

  const ProgressStars({super.key, required this.total, required this.filled});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (i) {
        return Icon(
          i < filled ? Icons.star : Icons.star_border,
          color: i < filled ? const Color(0xFFFFD740) : Colors.white54,
          size: 22,
        );
      }),
    );
  }
}
