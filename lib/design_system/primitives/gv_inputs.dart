import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/gold_theme.dart';

/// Unified Apple stone/obsidian inset text input with label, helper, inline error,
/// keyboard focus ring, multiline support, and hero amount mode.
class GVTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String hintText;
  final String? label;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final int? minLines;
  final bool autofocus;
  final FocusNode? focusNode;
  final TextAlign textAlign;
  final List<TextInputFormatter>? inputFormatters;
  final bool isDisplayAmount;
  final TextStyle? displayStyle;

  const GVTextField({
    super.key,
    this.controller,
    required this.hintText,
    this.label,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.autofocus = false,
    this.focusNode,
    this.textAlign = TextAlign.start,
    this.inputFormatters,
    this.isDisplayAmount = false,
    this.displayStyle,
  });

  @override
  State<GVTextField> createState() => _GVTextFieldState();
}

class _GVTextFieldState extends State<GVTextField> {
  FocusNode? _internalFocusNode;
  bool _focused = false;

  FocusNode get _focusNode => widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant GVTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChange);
      _focusNode.addListener(_handleFocusChange);
    }
  }

  void _handleFocusChange() {
    if (mounted && _focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    if (widget.isDisplayAmount) {
      return TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        autofocus: widget.autofocus,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        keyboardType: widget.keyboardType ?? const TextInputType.numberWithOptions(decimal: true),
        textInputAction: widget.textInputAction,
        textAlign: widget.textAlign,
        inputFormatters: widget.inputFormatters,
        style: widget.displayStyle ?? GVTxt.display(c, color: c.txt),
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintStyle: GVTxt.display(c, color: c.placeholder),
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
        ),
      );
    }

    final borderColor = hasError ? c.red : (_focused ? c.focusRing : c.lineStrong);
    final borderWidth = _focused || hasError ? 1.5 : 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null && widget.label!.isNotEmpty) ...[
          Text(
            widget.label!,
            style: GVTxt.xs(c, weight: FontWeight.w600, color: c.mut),
          ),
          const SizedBox(height: GVSpacing.xs),
        ],
        AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: c.card2,
            borderRadius: BorderRadius.circular(GVRadius.control),
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _focusNode,
            autofocus: widget.autofocus,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            maxLines: widget.maxLines,
            minLines: widget.minLines,
            textAlign: widget.textAlign,
            inputFormatters: widget.inputFormatters,
            style: widget.maxLines > 1 ? GVTxt.sm(c, color: c.txt) : GVTxt.body(c),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: GVTxt.sm(c, color: c.placeholder),
              suffixIcon: widget.suffixIcon,
              prefixIcon: widget.prefixIcon != null
                  ? Icon(widget.prefixIcon, size: 18, color: c.tertiary)
                  : null,
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: widget.prefixIcon != null ? GVSpacing.xxs : GVSpacing.s14,
                vertical: widget.maxLines > 1 ? GVSpacing.s12 : 13,
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: GVSpacing.xs),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.errorText!,
              style: GVTxt.xs(c, color: c.red, weight: FontWeight.w600),
            ),
          ),
        ] else if (widget.helperText != null && widget.helperText!.isNotEmpty) ...[
          const SizedBox(height: GVSpacing.xs),
          Text(widget.helperText!, style: GVTxt.xs(c, color: c.mut)),
        ],
      ],
    );
  }
}
