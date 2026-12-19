import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../state/settings_scope.dart';

class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.prefix,
    this.suffixText,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.validator,
    this.textCapitalization = TextCapitalization.words,
    this.maxLines = 1,
    this.autofocus = false,
    this.optional = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? prefix;
  final String? suffixText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final bool autofocus;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              label,
              style: AppText.caption.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            if (optional) ...<Widget>[
              const SizedBox(width: 6),
              Text(context.tr('optional'),
                  style: AppText.caption.copyWith(color: c.textTertiary)),
            ],
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          validator: validator,
          textCapitalization: textCapitalization,
          maxLines: maxLines,
          autofocus: autofocus,
          style: AppText.bodyStrong.copyWith(fontSize: 15),
          cursorColor: c.blue,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: c.surface,
            hintText: hint,
            hintStyle: AppText.body.copyWith(color: c.textTertiary),
            prefixText: prefix,
            prefixStyle: AppText.bodyStrong.copyWith(
              fontSize: 15,
              color: c.textSecondary,
            ),
            suffixText: suffixText,
            suffixStyle: AppText.caption.copyWith(color: c.textSecondary),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: c.border, width: 1.2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: c.blue, width: 1.6),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: c.red, width: 1.2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: c.red, width: 1.6),
            ),
            errorStyle: AppText.caption.copyWith(color: c.red),
          ),
        ),
      ],
    );
  }
}

/// Read-only field used for the automatic kg / pending previews.
class ReadOnlyValueField extends StatelessWidget {
  const ReadOnlyValueField({
    super.key,
    required this.label,
    required this.value,
    this.accent,
    this.hint,
  });

  final String label;
  final String value;
  final Color? accent;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppText.caption.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border, width: 1.2),
          ),
          child: Text(
            value,
            style: AppText.bodyStrong.copyWith(
              fontSize: 15,
              color: accent ?? c.textPrimary,
            ),
          ),
        ),
        if (hint != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(hint!, style: AppText.caption.copyWith(color: c.textTertiary)),
        ],
      ],
    );
  }
}
