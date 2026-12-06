import 'package:flutter/material.dart';

import '../core/theme.dart';

class Mark extends StatelessWidget {
  const Mark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: VpColors.forest,
            border: Border.all(color: VpColors.ink, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Image.asset(
              'assets/images/mark.png',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(Icons.park, color: Colors.white, size: 20),
            ),
          ),
        ),
      ],
    );
  }
}
