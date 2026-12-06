import 'package:flutter/material.dart';

import '../core/theme.dart';

class VpPanel extends StatelessWidget {
  const VpPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.shadowColor = VpColors.forest,
    this.color = Colors.white,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color shadowColor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: VpColors.ink, width: 2),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            offset: const Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}

class VpButton extends StatelessWidget {
  const VpButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.pending = false,
    this.filled = true,
    this.gold = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool pending;
  final bool filled;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !pending;
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: Material(
        color: filled
            ? (gold ? VpColors.gold : VpColors.forest)
            : Colors.white,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: VpColors.ink, width: 2),
            ),
            child: Text(
              pending ? 'Please wait' : label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: filled && !gold ? Colors.white : VpColors.ink,
                    fontSize: 13,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class VpField extends StatelessWidget {
  const VpField({
    super.key,
    required this.label,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.hint,
    this.mono = false,
    this.maxLength,
    this.onChanged,
    this.prefix,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? hint;
  final bool mono;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final Widget? prefix;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLength: maxLength,
          onChanged: onChanged,
          textCapitalization: textCapitalization,
          style: mono ? monoStyle(fontSize: 16) : const TextStyle(fontSize: 16),
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            prefixIcon: prefix,
          ),
        ),
      ],
    );
  }
}
