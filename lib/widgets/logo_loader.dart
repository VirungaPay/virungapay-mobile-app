import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'mark.dart';

class LogoLoader extends StatefulWidget {
  const LogoLoader({super.key, this.label = 'Loading'});

  final String label;

  @override
  State<LogoLoader> createState() => _LogoLoaderState();
}

class _LogoLoaderState extends State<LogoLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ScaleTransition(
          scale: Tween(begin: 0.86, end: 1.0).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
          ),
          child: FadeTransition(
            opacity: Tween(begin: 0.4, end: 1.0).animate(_controller),
            child: const Mark(size: 56),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: VpColors.ink,
                fontSize: 12,
              ),
        ),
      ],
    );
  }
}
