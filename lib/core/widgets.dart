import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart' show XFile;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../screens/selfie_camera_screen.dart';
import 'api_service.dart';
import 'avatar_store.dart';
import 'notification_service.dart';
import 'theme.dart';

/// Tactile bouncy scale press widget matching sporty editorial motion language.
class BouncyTap extends StatefulWidget {
  const BouncyTap({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;

  @override
  State<BouncyTap> createState() => _BouncyTapState();
}

class _BouncyTapState extends State<BouncyTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: widget.onTap == null ? null : () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scaleDown : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Subtle staggered entrance fade + vertical slide.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delayMs = 0,
  });

  final Widget child;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, t, c) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, 10 * (1 - t)), child: c),
      ),
      child: child,
    );
  }
}

/// Gentle floating bob motion for hero human character illustrations.
class FloatingBob extends StatefulWidget {
  const FloatingBob({
    super.key,
    required this.child,
    this.offsetY = 5.0,
    this.duration = const Duration(milliseconds: 2800),
  });

  final Widget child;
  final double offsetY;
  final Duration duration;

  @override
  State<FloatingBob> createState() => _FloatingBobState();
}

class _FloatingBobState extends State<FloatingBob> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration)..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutSine);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, (0.5 - _anim.value) * widget.offsetY * 2),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Pulsing live status indicator dot.
class LivePulseDot extends StatefulWidget {
  const LivePulseDot({super.key, this.color = Colors.white, this.size = 6});
  final Color color;
  final double size;

  @override
  State<LivePulseDot> createState() => _LivePulseDotState();
}

class _LivePulseDotState extends State<LivePulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 1.0).animate(_ctrl),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}

/// Cached open-source human character SVG renderer with brand-aware dynamic accent tinting.
/// - On Electric Blue surfaces (`onBlueSurface: true`), recolors primary accent `#0A74FF` -> `#C8FF3E` (Acid Lime).
/// - On light / white / lime surfaces (`onBlueSurface: false`), preserves crisp `#0A74FF` (Electric Blue).
class CharacterIllustration extends StatefulWidget {
  const CharacterIllustration({
    super.key,
    required this.assetPath,
    this.width,
    this.height,
    this.onBlueSurface = false,
    this.accentHex,
    this.fit = BoxFit.contain,
    this.fallbackIcon = Icons.person_rounded,
  });

  final String assetPath;
  final double? width;
  final double? height;
  final bool onBlueSurface;
  final String? accentHex;
  final BoxFit fit;
  final IconData fallbackIcon;

  static final Map<String, String> _svgCache = {};

  /// Loads and caches the raw SVG string for an asset path.
  static Future<String?> loadRawSvg(String assetPath) async {
    final cached = _svgCache[assetPath];
    if (cached != null) return cached;
    try {
      final raw = await rootBundle.loadString(assetPath);
      _svgCache[assetPath] = raw;
      return raw;
    } catch (_) {
      return null;
    }
  }

  /// Applies Griyasoft brand color tinting identically for in-app and home widgets.
  static String applyBrandTint(String raw, {bool onBlueSurface = false, String? accentHex}) {
    final targetHex = accentHex ?? (onBlueSurface ? '#C8FF3E' : '#0A74FF');
    var out = raw
        .replaceAll(RegExp(r'var\(--primary-svg-color\)', caseSensitive: false), targetHex)
        .replaceAll(RegExp(r'#6C63FF', caseSensitive: false), targetHex)
        .replaceAll(RegExp(r'#407BFF', caseSensitive: false), targetHex)
        .replaceAll(RegExp(r'#2563EB', caseSensitive: false), targetHex);
    if (targetHex.toUpperCase() != '#0A74FF') {
      out = out.replaceAll(RegExp(r'#0A74FF', caseSensitive: false), targetHex);
    }
    return out;
  }

  /// Preload a batch of character SVGs into memory so transitions are instantaneous.
  static Future<void> precache(List<String> paths) async {
    for (final path in paths) {
      if (_svgCache.containsKey(path)) continue;
      try {
        _svgCache[path] = await rootBundle.loadString(path);
      } catch (_) {}
    }
  }

  @override
  State<CharacterIllustration> createState() => _CharacterIllustrationState();
}

class _CharacterIllustrationState extends State<CharacterIllustration> {
  String? _rawSvg;
  String? _tintedSvg;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant CharacterIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath) {
      _load();
    } else if (oldWidget.onBlueSurface != widget.onBlueSurface || oldWidget.accentHex != widget.accentHex) {
      if (_rawSvg != null) {
        _tintedSvg = _applyBrandTint(_rawSvg!);
      }
    }
  }

  Future<void> _load() async {
    final cached = CharacterIllustration._svgCache[widget.assetPath];
    if (cached != null) {
      if (mounted) {
        setState(() {
          _rawSvg = cached;
          _tintedSvg = _applyBrandTint(cached);
          _failed = false;
        });
      }
      return;
    }

    try {
      final raw = await rootBundle.loadString(widget.assetPath);
      CharacterIllustration._svgCache[widget.assetPath] = raw;
      if (mounted) {
        setState(() {
          _rawSvg = raw;
          _tintedSvg = _applyBrandTint(raw);
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _rawSvg = null;
          _tintedSvg = null;
          _failed = true;
        });
      }
    }
  }

  String _applyBrandTint(String raw) => CharacterIllustration.applyBrandTint(
        raw,
        onBlueSurface: widget.onBlueSurface,
        accentHex: widget.accentHex,
      );

  @override
  Widget build(BuildContext context) {
    if (_tintedSvg != null) {
      return RepaintBoundary(
        child: SvgPicture.string(
          _tintedSvg!,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
        ),
      );
    }
    if (_failed) {
      final iconColor = widget.onBlueSurface ? AppColors.lime : AppColors.primary;
      final bgColor = widget.onBlueSurface ? AppColors.primaryChip : AppColors.surfaceSoft;
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: Center(
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(widget.fallbackIcon, color: iconColor, size: 28),
          ),
        ),
      );
    }
    return SizedBox(
      width: widget.width ?? 64,
      height: widget.height ?? 64,
    );
  }
}

/// Signature Electric Blue solid rounded top header (clean flat sporty editorial).
class AppBlueHeader extends StatelessWidget {
  const AppBlueHeader({
    super.key,
    required this.padding,
    required this.child,
    this.borderRadius = 32,
  });

  final EdgeInsetsGeometry padding;
  final Widget child;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(borderRadius)),
      ),
      child: child,
    );
  }
}

/// Signature Jet-Black capsule CTA button with Acid-Lime circular trailing icon badge.
class AppPrimaryPillButton extends StatelessWidget {
  const AppPrimaryPillButton({
    super.key,
    required this.label,
    required this.icon,
    this.onTap,
    this.loading = false,
    this.disabled = false,
    this.height = 54,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool loading;
  final bool disabled;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isInteractive = !loading && !disabled && onTap != null;
    final circleSize = height - 10;

    return BouncyTap(
      onTap: isInteractive ? onTap : null,
      scaleDown: 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: height,
        padding: const EdgeInsets.fromLTRB(22, 5, 5, 5),
        decoration: BoxDecoration(
          color: (disabled && !loading) ? AppColors.textMuted : AppColors.charcoal,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: circleSize,
              height: circleSize,
              decoration: BoxDecoration(
                color: (disabled && !loading) ? AppColors.surfaceSecondary : AppColors.lime,
                shape: BoxShape.circle,
              ),
              child: loading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(color: AppColors.charcoal, strokeWidth: 2.2),
                    )
                  : Icon(icon, color: AppColors.charcoal, size: 21),
            ),
          ],
        ),
      ),
    );
  }
}

/// Polished empty state card featuring an open-source human character illustration.
class AppEmptyStateCard extends StatelessWidget {
  const AppEmptyStateCard({
    super.key,
    required this.assetPath,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String assetPath;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 160,
            height: 124,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(24),
            ),
            child: CharacterIllustration(
              assetPath: assetPath,
              onBlueSurface: false,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 15.5,
              color: AppColors.charcoal,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
              height: 1.45,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            BouncyTap(
              onTap: onAction,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.charcoal,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w800, fontSize: 12.5),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.arrow_forward_rounded, color: AppColors.lime, size: 15),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// iOS inset-grouped list container (single white surface + hairline dividers + soft shadow).
class IosInsetGroupedList extends StatelessWidget {
  const IosInsetGroupedList({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i < children.length - 1) {
        rows.add(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Divider(height: 1, thickness: 1),
          ),
        );
      }
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        ),
      ),
    );
  }
}

class IosGroupedActionRow extends StatelessWidget {
  const IosGroupedActionRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.trailingText,
    this.trailingColor,
    this.trailingWidget,
    this.showChevron = false,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final String? trailingText;
  final Color? trailingColor;
  final Widget? trailingWidget;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isKeyValueRow = leadingIcon == null && subtitle == null && !showChevron;

    final content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: isKeyValueRow ? 13 : 13,
      ),
      child: Row(
        crossAxisAlignment: isKeyValueRow ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          if (leadingIcon != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(leadingIcon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
          ],
          if (isKeyValueRow) ...[
            Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMuted),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: trailingWidget ??
                    Text(
                      trailingText ?? '-',
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: trailingColor ?? AppColors.charcoal,
                      ),
                    ),
              ),
            ),
          ] else ...[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                  ],
                ],
              ),
            ),
            if (trailingWidget != null) ...[
              const SizedBox(width: AppSpacing.md),
              trailingWidget!,
            ] else if (trailingText != null) ...[
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Text(
                  trailingText!,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: trailingColor ?? AppColors.textMuted),
                ),
              ),
            ],
            if (showChevron) ...[
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.chevron_right_rounded, size: 19, color: AppColors.textMuted),
            ],
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}

/// Centered max-width container so mobile UI stays crisp even in wide Chrome tabs.
class MobileMaxWidth extends StatelessWidget {
  const MobileMaxWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
        child: child,
      ),
    );
  }
}

/// Option item model used by [AppSelectField] and [AppSegmentedFilter].
class AppSelectOption<T> {
  const AppSelectOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
}

/// Sporty editorial flat segmented option bar (zero shadow, Charcoal + Acid-Lime active pill).
class AppSegmentedFilter<T> extends StatelessWidget {
  const AppSegmentedFilter({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<AppSelectOption<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: options.map((opt) {
          final active = opt.value == value;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (!active) {
                  HapticFeedback.selectionClick();
                  onChanged(opt.value);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                decoration: BoxDecoration(
                  color: active ? AppColors.charcoal : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  opt.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: active ? AppColors.lime : AppColors.textMuted,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Modern focus-reactive input field designed for crisp mobile typing UX.
/// Features animated label color, 34x34 leading icon badge, crisp 3px flat focus ring,
/// tap-anywhere focus, tap-outside keyboard dismiss, clear button, and password toggle.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.label,
    this.requiredMark = false,
    this.labelTrailing,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffix,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.isPassword = false,
    this.showClearButton = true,
    this.isValid = false,
    this.readOnly = false,
    this.enabled = true,
    this.minLines = 1,
    this.maxLines = 1,
    this.maxLength,
    this.showCounter = false,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
  });

  final TextEditingController controller;
  final String? label;
  final bool requiredMark;
  final Widget? labelTrailing;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffix;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool isPassword;
  final bool showClearButton;
  final bool isValid;
  final bool readOnly;
  final bool enabled;
  final int minLines;
  final int maxLines;
  final int? maxLength;
  final bool showCounter;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  FocusNode? _internalFocus;
  late bool _obscure;
  bool _focused = false;
  bool _hasText = false;

  FocusNode get _focusNode => widget.focusNode ?? (_internalFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _obscure = widget.isPassword;
    _hasText = widget.controller.text.isNotEmpty;
    _focused = _focusNode.hasFocus;
    _focusNode.addListener(_handleFocusChange);
    widget.controller.addListener(_handleTextChange);
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocus)?.removeListener(_handleFocusChange);
      if (widget.focusNode != null) {
        _internalFocus?.dispose();
        _internalFocus = null;
      }
      _focused = _focusNode.hasFocus;
      _focusNode.addListener(_handleFocusChange);
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleTextChange);
      _hasText = widget.controller.text.isNotEmpty;
      widget.controller.addListener(_handleTextChange);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    widget.controller.removeListener(_handleTextChange);
    _internalFocus?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    final next = _focusNode.hasFocus;
    if (next != _focused) {
      setState(() => _focused = next);
    }
  }

  void _handleTextChange() {
    if (!mounted) return;
    final nextHasText = widget.controller.text.isNotEmpty;
    if (nextHasText != _hasText || widget.showCounter || widget.maxLength != null) {
      setState(() => _hasText = nextHasText);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final isMultiline = widget.maxLines > 1 || widget.minLines > 1;
    final showClear = widget.showClearButton &&
        !widget.isPassword &&
        !widget.readOnly &&
        widget.enabled &&
        !isMultiline &&
        _focused &&
        _hasText;

    final Color bgColor;
    final Color borderColor;
    final double borderWidth;

    if (hasError) {
      bgColor = AppColors.roseSoft;
      borderColor = AppColors.rose;
      borderWidth = 1.4;
    } else if (_focused) {
      bgColor = AppColors.surface;
      borderColor = AppColors.primary;
      borderWidth = 1.5;
    } else {
      bgColor = AppColors.surfaceInput;
      borderColor = AppColors.hairline;
      borderWidth = 1.0;
    }

    final Color iconColor;
    if (hasError) {
      iconColor = AppColors.rose;
    } else if (_focused) {
      iconColor = AppColors.primary;
    } else {
      iconColor = AppColors.textMuted;
    }

    final Color labelColor = hasError
        ? AppColors.rose
        : _focused
            ? AppColors.primary
            : AppColors.textMuted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null || widget.labelTrailing != null) ...[
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: Row(
              children: [
                if (widget.label != null)
                  Expanded(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 140),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: labelColor,
                        letterSpacing: 0.2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              widget.label!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (widget.requiredMark) ...[
                            const SizedBox(width: 2),
                            Text(
                              '*',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: hasError ? AppColors.rose : AppColors.primary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                if (widget.labelTrailing != null) ...[
                  const SizedBox(width: 8),
                  widget.labelTrailing!,
                ],
              ],
            ),
          ),
        ],
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (widget.onTap != null) {
              widget.onTap!();
              return;
            }
            if (widget.enabled && !widget.readOnly && !_focusNode.hasFocus) {
              _focusNode.requestFocus();
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            padding: EdgeInsets.fromLTRB(
              14,
              isMultiline ? 11 : 6,
              10,
              isMultiline ? 11 : 6,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor, width: borderWidth),
            ),
            child: Row(
              crossAxisAlignment: isMultiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: [
                if (widget.prefixIcon != null) ...[
                  Padding(
                    padding: EdgeInsets.only(top: isMultiline ? 3 : 0),
                    child: Icon(widget.prefixIcon, size: 19, color: iconColor),
                  ),
                  const SizedBox(width: 11),
                ],
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    readOnly: widget.readOnly,
                    obscureText: widget.isPassword ? _obscure : false,
                    obscuringCharacter: '•',
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    textCapitalization: widget.textCapitalization,
                    autofillHints: widget.autofillHints,
                    minLines: widget.minLines,
                    maxLines: widget.isPassword ? 1 : widget.maxLines,
                    maxLength: widget.maxLength,
                    cursorColor: AppColors.primary,
                    cursorWidth: 1.8,
                    cursorRadius: const Radius.circular(2),
                    scrollPadding: const EdgeInsets.only(bottom: 130),
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    onTap: widget.onTap,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.charcoal,
                      height: 1.4,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      counterText: '',
                      hintText: widget.hintText,
                      hintStyle: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF94A3B8),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: isMultiline ? 3 : 8,
                      ),
                    ),
                  ),
                ),
                if (showClear) ...[
                  const SizedBox(width: 4),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.controller.clear();
                      widget.onChanged?.call('');
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(5),
                      child: Icon(Icons.close_rounded, size: 17, color: AppColors.textMuted),
                    ),
                  ),
                ],
                if (widget.isPassword) ...[
                  const SizedBox(width: 2),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _obscure = !_obscure);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        size: 19,
                        color: _obscure ? AppColors.textMuted : AppColors.primary,
                      ),
                    ),
                  ),
                ],
                if (widget.suffix != null) ...[
                  const SizedBox(width: 4),
                  widget.suffix!,
                ],
              ],
            ),
          ),
        ),
        if (hasError || widget.helperText != null) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              hasError ? widget.errorText! : widget.helperText!,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: hasError ? FontWeight.w600 : FontWeight.w400,
                color: hasError ? AppColors.rose : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Clean sporty editorial option selector replacing raw Material dropdowns.
/// Opens a flat rounded bottom sheet with Charcoal + Acid-Lime active cards, optional search,
/// and zero grey highlights or drop shadows.
class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.value,
    required this.options,
    required this.hint,
    required this.sheetTitle,
    required this.onChanged,
    this.prefixIcon = Icons.list_alt_rounded,
    this.manualSwitchLabel,
    this.onSwitchToManual,
  });

  final T? value;
  final List<AppSelectOption<T>> options;
  final String hint;
  final String sheetTitle;
  final ValueChanged<T> onChanged;
  final IconData prefixIcon;
  final String? manualSwitchLabel;
  final VoidCallback? onSwitchToManual;

  Future<void> _openPicker(BuildContext context) async {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    final picked = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AppOptionSheet<T>(
        title: sheetTitle,
        options: options,
        selectedValue: value,
        itemIcon: prefixIcon,
        manualSwitchLabel: manualSwitchLabel,
        onSwitchToManual: onSwitchToManual,
      ),
    );
    if (picked != null) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppSelectOption<T>? selected;
    for (final opt in options) {
      if (opt.value == value) {
        selected = opt;
        break;
      }
    }
    final hasValue = selected != null;

    return BouncyTap(
      onTap: () => _openPicker(context),
      scaleDown: 0.985,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceInput,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline, width: 1.0),
        ),
        child: Row(
          children: [
            Icon(
              prefixIcon,
              size: 19,
              color: hasValue ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                hasValue ? selected.label : hint,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.8,
                  fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                  color: hasValue ? AppColors.charcoal : const Color(0xFF94A3B8),
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: hasValue ? AppColors.charcoal : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _AppOptionSheet<T> extends StatefulWidget {
  const _AppOptionSheet({
    required this.title,
    required this.options,
    required this.selectedValue,
    required this.itemIcon,
    this.manualSwitchLabel,
    this.onSwitchToManual,
  });

  final String title;
  final List<AppSelectOption<T>> options;
  final T? selectedValue;
  final IconData itemIcon;
  final String? manualSwitchLabel;
  final VoidCallback? onSwitchToManual;

  @override
  State<_AppOptionSheet<T>> createState() => _AppOptionSheetState<T>();
}

class _AppOptionSheetState<T> extends State<_AppOptionSheet<T>> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final showSearch = widget.options.length > 5;
    final filtered = _query.trim().isEmpty
        ? widget.options
        : widget.options.where((o) {
            final q = _query.trim().toLowerCase();
            return o.label.toLowerCase().contains(q) ||
                (o.subtitle?.toLowerCase().contains(q) ?? false);
          }).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: Container(
            padding: EdgeInsets.fromLTRB(14, 12, 14, bottomPad > 0 ? bottomPad + 10 : 18),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.hairline,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.lime,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(widget.itemIcon, size: 19, color: AppColors.charcoal),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: AppColors.charcoal,
                              letterSpacing: -0.3,
                            ),
                          ),
                          Text(
                            '${widget.options.length} pilihan tersedia',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    BouncyTap(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceSecondary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded, size: 18, color: AppColors.charcoal),
                      ),
                    ),
                  ],
                ),
                if (showSearch) ...[
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _searchCtrl,
                    prefixIcon: Icons.search_rounded,
                    hintText: 'Cari pilihan...',
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ],
                const SizedBox(height: 12),
                Flexible(
                  child: filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.search_off_rounded, size: 34, color: AppColors.textMuted),
                              const SizedBox(height: 8),
                              Text(
                                'Tidak ditemukan untuk "$_query"',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final opt = filtered[idx];
                            final selected = opt.value == widget.selectedValue;
                            return BouncyTap(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.pop(context, opt.value);
                              },
                              scaleDown: 0.985,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                                decoration: BoxDecoration(
                                  color: selected ? AppColors.charcoal : AppColors.surfaceInput,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  children: [
                                    if (opt.icon != null) ...[
                                      Icon(
                                        opt.icon,
                                        size: 18,
                                        color: selected ? AppColors.lime : AppColors.primary,
                                      ),
                                      const SizedBox(width: 10),
                                    ],
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            opt.label,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: selected ? Colors.white : AppColors.charcoal,
                                              height: 1.3,
                                            ),
                                          ),
                                          if (opt.subtitle != null && opt.subtitle!.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              opt.subtitle!,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: selected ? AppColors.lime : AppColors.textMuted,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: selected ? AppColors.lime : Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: selected
                                          ? const Icon(Icons.check_rounded, size: 15, color: AppColors.charcoal)
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                if (widget.onSwitchToManual != null) ...[
                  const SizedBox(height: 12),
                  BouncyTap(
                    onTap: () {
                      Navigator.pop(context);
                      widget.onSwitchToManual!();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.edit_outlined, size: 16, color: AppColors.primary),
                          const SizedBox(width: 7),
                          Text(
                            widget.manualSwitchLabel ?? 'Tidak ada di daftar? Ketik manual',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular profile avatar widget synced with [AvatarStore].
/// Automatically defaults to male (`male_1.svg` / avatar_rafi from repo) or female (`female_1.svg`)
/// based on student gender, and supports custom preset/photo replacement.
class UserAvatarView extends StatelessWidget {
  const UserAvatarView({
    super.key,
    this.size = 48,
    this.gender,
    this.borderColor = AppColors.lime,
    this.borderWidth = 2.0,
    this.showEditBadge = false,
    this.onTap,
  });

  final double size;
  final String? gender;
  final Color borderColor;
  final double borderWidth;
  final bool showEditBadge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final avatarWidget = ValueListenableBuilder<AvatarSelection>(
      valueListenable: AvatarStore.instance.notifier,
      builder: (context, selection, _) {
        final effectiveGender = (gender != null && gender!.trim().isNotEmpty)
            ? gender!
            : selection.userGender;
        final resolvedSelection = AvatarSelection(
          presetId: selection.presetId,
          customPhotoBytes: selection.customPhotoBytes,
          userGender: effectiveGender,
        );
        final preset = resolvedSelection.effectivePreset;

        Widget buildSvgFallback() {
          final cached = AvatarStore.instance.getCachedFullSvg(preset.assetPath);
          return cached != null
              ? SvgPicture.string(cached, fit: BoxFit.cover)
              : SvgPicture.asset(preset.assetPath, fit: BoxFit.cover);
        }

        Widget inner;
        if (resolvedSelection.customPhotoBytes != null && resolvedSelection.customPhotoBytes!.isNotEmpty) {
          inner = Image.memory(
            resolvedSelection.customPhotoBytes!,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => buildSvgFallback(),
          );
        } else {
          inner = buildSvgFallback();
        }

        final circle = Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: borderWidth > 0 ? Border.all(color: borderColor, width: borderWidth) : null,
          ),
          child: ClipOval(child: inner),
        );

        if (!showEditBadge) return circle;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            circle,
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.edit_rounded, size: 11, color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (onTap == null) return avatarWidget;
    return BouncyTap(onTap: onTap, child: avatarWidget);
  }
}

/// Opens a clean bottom sheet where the user can switch between male/female SVG face presets,
/// upload a custom gallery photo, or reset back to the gender default.
Future<void> showAvatarPickerSheet(BuildContext context, {String? gender}) async {
  FocusScope.of(context).unfocus();
  await AvatarStore.instance.load();
  if (gender != null && gender.trim().isNotEmpty) {
    await AvatarStore.instance.setGender(gender);
  }
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AvatarPickerSheet(),
  );
}

class _AvatarPickerSheet extends StatefulWidget {
  const _AvatarPickerSheet();

  @override
  State<_AvatarPickerSheet> createState() => _AvatarPickerSheetState();
}

class _AvatarPickerSheetState extends State<_AvatarPickerSheet> {
  late String _tab;

  @override
  void initState() {
    super.initState();
    final sel = AvatarStore.instance.notifier.value;
    _tab = sel.isFemaleDefault ? 'FEMALE' : 'ALL';
  }

  Future<void> _takeInAppSelfie() async {
    try {
      final captured = await Navigator.of(context).push<XFile?>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const SelfieCameraScreen(
            title: 'Foto Profil Muka',
            statusLabel: 'Kamera in-app · Tanpa upload file',
            statusOk: true,
          ),
        ),
      );
      if (captured == null) return;
      final bytes = await captured.readAsBytes();
      if (bytes.isEmpty) return;
      await AvatarStore.instance.setCustomPhoto(bytes);
      unawaited(ApiService.instance.updateAvatar(photo: captured).catchError((_) {}));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        AppTopToast.error(context, 'Gagal mengambil foto kamera.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return ValueListenableBuilder<AvatarSelection>(
      valueListenable: AvatarStore.instance.notifier,
      builder: (context, selection, _) {
        final filtered = AvatarStore.presets.where((p) {
          if (_tab == 'MALE') return !p.isFemale;
          if (_tab == 'FEMALE') return p.isFemale;
          return true;
        }).toList();

        final activePreset = selection.effectivePreset;
        final hasCustomPhoto = selection.customPhotoBytes != null;

        return Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
              maxHeight: MediaQuery.sizeOf(context).height * 0.84,
            ),
            child: Container(
              padding: EdgeInsets.fromLTRB(18, 12, 18, bottomPad > 0 ? bottomPad + 12 : 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.hairline,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const UserAvatarView(
                        size: 46,
                        borderColor: AppColors.lime,
                        borderWidth: 2,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ganti Profil Avatar',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.charcoal,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              'Pilih karakter wajah atau foto kamera langsung',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      BouncyTap(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceSecondary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded, size: 18, color: AppColors.charcoal),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppSegmentedFilter<String>(
                    value: _tab,
                    options: const [
                      AppSelectOption(value: 'ALL', label: 'Semua'),
                      AppSelectOption(value: 'MALE', label: 'Cowok'),
                      AppSelectOption(value: 'FEMALE', label: 'Cewek'),
                    ],
                    onChanged: (v) => setState(() => _tab = v),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: GridView.builder(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        mainAxisExtent: 98,
                      ),
                      itemBuilder: (_, idx) {
                        final preset = filtered[idx];
                        final selected = !hasCustomPhoto && activePreset.id == preset.id;
                        final cachedSvg = AvatarStore.instance.getCachedFullSvg(preset.assetPath);

                        return BouncyTap(
                          onTap: () async {
                            HapticFeedback.selectionClick();
                            await AvatarStore.instance.selectPreset(preset.id);
                            unawaited(ApiService.instance.updateAvatar(preset: preset.id).catchError((_) {}));
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
                            decoration: BoxDecoration(
                              color: selected ? AppColors.charcoal : AppColors.surfaceInput,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        border: selected
                                            ? Border.all(color: AppColors.lime, width: 2.2)
                                            : null,
                                      ),
                                      child: ClipOval(
                                        child: cachedSvg != null
                                            ? SvgPicture.string(cachedSvg, fit: BoxFit.cover)
                                            : SvgPicture.asset(preset.assetPath, fit: BoxFit.cover),
                                      ),
                                    ),
                                    if (selected)
                                      Positioned(
                                        right: -2,
                                        bottom: -2,
                                        child: Container(
                                          width: 18,
                                          height: 18,
                                          decoration: const BoxDecoration(
                                            color: AppColors.lime,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.check_rounded, size: 12, color: AppColors.charcoal),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Flexible(
                                  child: Text(
                                    preset.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: selected ? AppColors.lime : AppColors.charcoal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: BouncyTap(
                          onTap: _takeInAppSelfie,
                          child: Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.camera_alt_rounded, size: 17, color: AppColors.primary),
                                SizedBox(width: 7),
                                Text(
                                  'Foto Kamera',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (selection.isCustomized) ...[
                        const SizedBox(width: 8),
                        BouncyTap(
                          onTap: () async {
                            HapticFeedback.selectionClick();
                            await AvatarStore.instance.resetToDefault();
                          },
                          child: Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSecondary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'Default',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Renders ONLY the character's face/head without circular background or border,
/// matching the spinning refresh head from fanajalh/absensi-pkl-flutter.
class CharacterHeadGlyph extends StatelessWidget {
  const CharacterHeadGlyph({super.key, this.size = 42});
  final double size;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AvatarSelection>(
      valueListenable: AvatarStore.instance.notifier,
      builder: (context, selection, _) {
        final preset = selection.effectivePreset;
        final headSvg = AvatarStore.instance.getCachedHeadSvg(preset.assetPath);
        if (headSvg != null) {
          return SizedBox(
            width: size,
            height: size,
            child: ClipOval(
              child: SvgPicture.string(headSvg, fit: BoxFit.contain),
            ),
          );
        }
        return FutureBuilder<String?>(
          future: AvatarStore.instance.getFullSvg(preset.assetPath),
          builder: (context, snap) {
            final loaded = AvatarStore.instance.getCachedHeadSvg(preset.assetPath);
            if (loaded != null) {
              return SizedBox(
                width: size,
                height: size,
                child: ClipOval(
                  child: SvgPicture.string(loaded, fit: BoxFit.contain),
                ),
              );
            }
            return SizedBox(
              width: size,
              height: size,
              child: ClipOval(
                child: SvgPicture.asset(preset.assetPath, fit: BoxFit.contain),
              ),
            );
          },
        );
      },
    );
  }
}

/// Custom Pull-to-Refresh indicator styled with ONLY the spinning character head,
/// adapted from fanajalh/absensi-pkl-flutter.
class CharacterRefreshIndicator extends StatefulWidget {
  const CharacterRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<CharacterRefreshIndicator> createState() => _CharacterRefreshIndicatorState();
}

class _CharacterRefreshIndicatorState extends State<CharacterRefreshIndicator>
    with SingleTickerProviderStateMixin {
  static const double _triggerDistance = 64.0;
  static const double _maxDrag = 110.0;

  late final AnimationController _spinController;
  final ValueNotifier<double> _dragOffset = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> _isRefreshing = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    _dragOffset.dispose();
    _isRefreshing.dispose();
    super.dispose();
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (!mounted || _isRefreshing.value) return false;
    if (notification.depth != 0) return false;

    if (notification is OverscrollNotification) {
      if (notification.overscroll < 0 && notification.dragDetails != null) {
        final next = (_dragOffset.value - notification.overscroll * 0.55).clamp(0.0, _maxDrag);
        if (next != _dragOffset.value) {
          _dragOffset.value = next;
        }
      }
    } else if (notification is ScrollUpdateNotification) {
      if (notification.metrics.pixels < 0) {
        final next = (-notification.metrics.pixels * 0.75).clamp(0.0, _maxDrag);
        if (next != _dragOffset.value) {
          _dragOffset.value = next;
        }
      } else if (_dragOffset.value > 0 && notification.metrics.pixels > 0) {
        _dragOffset.value = 0.0;
      }
    } else if (notification is ScrollEndNotification) {
      _handleRelease();
    }
    return false;
  }

  void _handleRelease() {
    if (!mounted || _isRefreshing.value || _dragOffset.value <= 0) return;

    if (_dragOffset.value >= _triggerDistance) {
      unawaited(_triggerRefresh());
    } else {
      _dragOffset.value = 0.0;
    }
  }

  Future<void> _triggerRefresh() async {
    if (!mounted || _isRefreshing.value) return;
    unawaited(HapticFeedback.mediumImpact());
    _isRefreshing.value = true;
    _dragOffset.value = _triggerDistance;
    _spinController.repeat();

    final minSpin = Future<void>.delayed(const Duration(milliseconds: 520));
    try {
      await Future.wait<void>([
        widget.onRefresh().catchError((_) {}),
        minSpin,
      ]);
    } catch (_) {
    } finally {
      if (mounted) {
        _spinController.stop();
        _spinController.reset();
        _isRefreshing.value = false;
        _dragOffset.value = 0.0;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerUp: (_) => _handleRelease(),
      onPointerCancel: (_) => _handleRelease(),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _handleScrollNotification,
            child: widget.child,
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: ValueListenableBuilder<bool>(
                valueListenable: _isRefreshing,
                builder: (context, refreshing, _) {
                  return ValueListenableBuilder<double>(
                    valueListenable: _dragOffset,
                    builder: (context, offset, _) {
                      final progress = (offset / _triggerDistance).clamp(0.0, 1.0);
                      final isVisible = refreshing || offset > 2.0;
                      if (!isVisible) return const SizedBox.shrink();

                      final safeTop = MediaQuery.paddingOf(context).top;
                      final restingTop = safeTop + 26.0;
                      final topOffset = refreshing
                          ? restingTop
                          : (-42.0 + progress * (restingTop + 42.0)).clamp(-42.0, restingTop + 6.0);

                      return Align(
                        alignment: Alignment.topCenter,
                        child: Transform.translate(
                          offset: Offset(0, topOffset),
                          child: AnimatedScale(
                            scale: refreshing ? 1.0 : (0.68 + progress * 0.32),
                            duration: const Duration(milliseconds: 120),
                            child: refreshing
                                ? RotationTransition(
                                    turns: _spinController,
                                    child: const CharacterHeadGlyph(size: 44),
                                  )
                                : Transform.rotate(
                                    angle: progress * math.pi * 2.0,
                                    child: const CharacterHeadGlyph(size: 44),
                                  ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom Griyasoft dual-arc animated loading indicator.
class AppLoadingIndicator extends StatefulWidget {
  const AppLoadingIndicator({
    super.key,
    this.size = 34,
    this.color = AppColors.primary,
    this.strokeWidth = 3.2,
  });

  final double size;
  final Color color;
  final double strokeWidth;

  @override
  State<AppLoadingIndicator> createState() => _AppLoadingIndicatorState();
}

class _AppLoadingIndicatorState extends State<AppLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = widget.color == AppColors.primary
        ? AppColors.lime
        : widget.color.withValues(alpha: 0.45);

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return CustomPaint(
            painter: _GriyasoftSpinnerPainter(
              progress: _ctrl.value,
              primaryColor: widget.color,
              accentColor: accentColor,
              strokeWidth: widget.strokeWidth,
            ),
          );
        },
      ),
    );
  }
}

class _GriyasoftSpinnerPainter extends CustomPainter {
  const _GriyasoftSpinnerPainter({
    required this.progress,
    required this.primaryColor,
    required this.accentColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color primaryColor;
  final Color accentColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = (size.shortestSide - strokeWidth) / 2;
    if (outerRadius <= 0) return;

    // Subtle track ring
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = primaryColor.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    // Outer primary arc
    const pi2 = 6.283185307179586;
    final startAngle = progress * pi2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outerRadius),
      startAngle,
      pi2 * 0.42,
      false,
      Paint()
        ..color = primaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    // Inner counter-rotating accent arc
    final innerRadius = outerRadius * 0.58;
    if (innerRadius > 2) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerRadius),
        -progress * pi2 * 1.4,
        pi2 * 0.34,
        false,
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = (strokeWidth * 0.82).clamp(1.8, 3.0)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GriyasoftSpinnerPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.strokeWidth != strokeWidth;
}

enum AppToastType { info, success, error }

/// Top-anchored slide-down notification banner replacing bottom SnackBars.
class AppTopToast {
  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void show(
    BuildContext context,
    String message, {
    AppToastType type = AppToastType.info,
    Duration duration = const Duration(milliseconds: 2800),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _dismissTimer?.cancel();
    _activeEntry?.remove();
    _activeEntry = null;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _TopToastOverlay(
        message: message,
        type: type,
        onDismiss: () {
          _dismissTimer?.cancel();
          if (_activeEntry == entry) {
            _activeEntry?.remove();
            _activeEntry = null;
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
    _dismissTimer = Timer(duration, () {
      if (_activeEntry == entry) {
        _activeEntry?.remove();
        _activeEntry = null;
      }
    });
  }

  static void success(BuildContext context, String message) =>
      show(context, message, type: AppToastType.success);

  static void error(BuildContext context, String message) =>
      show(context, message, type: AppToastType.error);

  static void info(BuildContext context, String message) =>
      show(context, message, type: AppToastType.info);
}

class _TopToastOverlay extends StatefulWidget {
  const _TopToastOverlay({
    required this.message,
    required this.type,
    required this.onDismiss,
  });

  final String message;
  final AppToastType type;
  final VoidCallback onDismiss;

  @override
  State<_TopToastOverlay> createState() => _TopToastOverlayState();
}

class _TopToastOverlayState extends State<_TopToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    final curved = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(begin: const Offset(0, -1.1), end: Offset.zero).animate(curved);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final (Color bg, Color iconBg, Color iconColor, IconData icon) = switch (widget.type) {
      AppToastType.success => (
          AppColors.emerald,
          Colors.white.withValues(alpha: 0.2),
          Colors.white,
          Icons.check_circle_rounded,
        ),
      AppToastType.error => (
          AppColors.rose,
          Colors.white.withValues(alpha: 0.2),
          Colors.white,
          Icons.error_rounded,
        ),
      AppToastType.info => (
          AppColors.charcoal,
          AppColors.lime,
          AppColors.charcoal,
          Icons.notifications_active_rounded,
        ),
    };

    return Positioned(
      top: topPad + 10,
      left: 14,
      right: 14,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
          child: SlideTransition(
            position: _slide,
            child: FadeTransition(
              opacity: _fade,
              child: Dismissible(
                key: UniqueKey(),
                direction: DismissDirection.up,
                onDismissed: (_) => widget.onDismiss(),
                child: Material(
                  color: Colors.transparent,
                  child: GestureDetector(
                    onTap: widget.onDismiss,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: iconBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(icon, size: 18, color: iconColor),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              widget.message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                height: 1.35,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen GoPay-style success celebration screen (shared for attendance, upload bukti, approval, etc.).
Future<void> showActionSuccessDialog(
  BuildContext context, {
  required String badge,
  required String title,
  required String subtitle,
  String buttonLabel = 'Selesai',
  bool playSound = true,
}) async {
  if (playSound) {
    NotificationService.instance.playSuccess();
  } else {
    HapticFeedback.mediumImpact();
  }

  await Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (routeCtx, _, _) => _ActionSuccessFullScreen(
        badge: badge,
        title: title,
        subtitle: subtitle,
        buttonLabel: buttonLabel,
      ),
      transitionsBuilder: (_, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

/// Full-screen GoPay-style attendance success celebration screen.
Future<void> showAttendanceSuccessDialog(
  BuildContext context, {
  required bool isCheckOut,
  String? subtitle,
  bool isLate = false,
}) async {
  final headline = isCheckOut
      ? 'Terima kasih sudah\nabsen pulang hari ini!'
      : (isLate
          ? 'Absen masuk berhasil\ndicatat hari ini!'
          : 'Terima kasih sudah\nabsen tepat waktu!');

  final subtext = subtitle?.trim().isNotEmpty == true
      ? subtitle!
      : (isCheckOut
          ? 'Aktivitas PKL hari ini selesai. Hati-hati di jalan!'
          : 'Semangat menjalani aktivitas PKL hari ini di Griyasoft.');

  if (isLate) {
    NotificationService.instance.playAbsenLate();
  } else {
    NotificationService.instance.playAbsenOnTime();
  }

  await showActionSuccessDialog(
    context,
    badge: isCheckOut ? 'ABSEN PULANG' : 'ABSEN MASUK',
    title: headline,
    subtitle: subtext,
    playSound: false,
  );
}

class _ActionSuccessFullScreen extends StatefulWidget {
  const _ActionSuccessFullScreen({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
  });

  final String badge;
  final String title;
  final String subtitle;
  final String buttonLabel;

  @override
  State<_ActionSuccessFullScreen> createState() => _ActionSuccessFullScreenState();
}

class _ActionSuccessFullScreenState extends State<_ActionSuccessFullScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _ringScale;
  late final Animation<double> _checkProgress;
  late final Animation<double> _contentFade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();
    _ringScale = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.52, curve: Curves.elasticOut),
    );
    _checkProgress = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.28, 0.80, curve: Curves.easeOutCubic),
    );
    _contentFade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.45, 1.0, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        top: false,
        bottom: false,
        child: MobileMaxWidth(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, bottomPad > 0 ? bottomPad + 16 : 24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryChip,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded, size: 15, color: AppColors.lime),
                          const SizedBox(width: 6),
                          Text(
                            widget.badge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryChip,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
                const Spacer(flex: 2),
                AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, _) {
                    return Transform.scale(
                      scale: _ringScale.value.clamp(0.4, 1.12),
                      child: Container(
                        width: 118,
                        height: 118,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.emerald,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.lime, width: 4.5),
                          ),
                          child: CustomPaint(
                            painter: _AnimatedCheckPainter(progress: _checkProgress.value),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 26),
                FadeTransition(
                  opacity: _contentFade,
                  child: Column(
                    children: [
                      Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFDCEBFF),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 3),
                BouncyTap(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      widget.buttonLabel,
                      style: const TextStyle(
                        color: AppColors.charcoal,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fullscreen zoomable photo viewer for attendance, journal, leave, and payment photos.
Future<void> showFullScreenImageViewer(
  BuildContext context, {
  String? imageUrl,
  Uint8List? imageBytes,
  String? title,
  String? subtitle,
}) async {
  final hasUrl = imageUrl != null && imageUrl.trim().isNotEmpty;
  final hasBytes = imageBytes != null && imageBytes.isNotEmpty;
  if (!hasUrl && !hasBytes) return;

  await Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black.withValues(alpha: 0.94),
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, _, _) => _FullScreenImagePage(
        imageUrl: hasUrl ? ApiService.instance.resolveMediaUrl(imageUrl) : null,
        imageBytes: hasBytes ? imageBytes : null,
        title: title,
        subtitle: subtitle,
      ),
      transitionsBuilder: (_, anim, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      ),
    ),
  );
}

class _FullScreenImagePage extends StatelessWidget {
  const _FullScreenImagePage({
    this.imageUrl,
    this.imageBytes,
    this.title,
    this.subtitle,
  });

  final String? imageUrl;
  final Uint8List? imageBytes;
  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.5,
              child: imageBytes != null
                  ? Image.memory(
                      imageBytes!,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                    )
                  : Image.network(
                      imageUrl!,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: AppLoadingIndicator(color: AppColors.lime),
                        );
                      },
                      errorBuilder: (_, _, _) => const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image_outlined, size: 48, color: Colors.white54),
                          SizedBox(height: 10),
                          Text(
                            'Gagal memuat foto',
                            style: TextStyle(color: Colors.white70, fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.72),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (title != null && title!.trim().isNotEmpty)
                          Text(
                            title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        if (subtitle != null && subtitle!.trim().isNotEmpty)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  BouncyTap(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: bottomPad > 0 ? bottomPad + 14 : 20,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Cubit untuk memperbesar foto',
                  style: TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedCheckPainter extends CustomPainter {
  const _AnimatedCheckPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final p1 = Offset(size.width * 0.28, size.height * 0.52);
    final p2 = Offset(size.width * 0.44, size.height * 0.67);
    final p3 = Offset(size.width * 0.73, size.height * 0.35);

    final path = Path()..moveTo(p1.dx, p1.dy);
    if (progress < 0.4) {
      final t = (progress / 0.4).clamp(0.0, 1.0);
      final mid = Offset.lerp(p1, p2, t)!;
      path.lineTo(mid.dx, mid.dy);
    } else {
      path.lineTo(p2.dx, p2.dy);
      final t = ((progress - 0.4) / 0.6).clamp(0.0, 1.0);
      final end = Offset.lerp(p2, p3, t)!;
      path.lineTo(end.dx, end.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _AnimatedCheckPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Reusable notched-label divided auth input (idle soft slate -> focused Electric Blue).
class AppAuthInputField extends StatefulWidget {
  const AppAuthInputField({
    super.key,
    required this.controller,
    required this.label,
    required this.prefixIcon,
    this.focusNode,
    this.hintText,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.isPassword = false,
    this.isValid = false,
    this.minLines = 1,
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final IconData prefixIcon;
  final FocusNode? focusNode;
  final String? hintText;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool isPassword;
  final bool isValid;
  final int minLines;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppAuthInputField> createState() => _AppAuthInputFieldState();
}

class _AppAuthInputFieldState extends State<AppAuthInputField> {
  FocusNode? _internalFocus;
  late bool _obscure;
  bool _focused = false;

  FocusNode get _focusNode => widget.focusNode ?? (_internalFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _obscure = widget.isPassword;
    _focused = _focusNode.hasFocus;
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant AppAuthInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocus)?.removeListener(_onFocusChange);
      if (widget.focusNode != null) {
        _internalFocus?.dispose();
        _internalFocus = null;
      }
      _focused = _focusNode.hasFocus;
      _focusNode.addListener(_onFocusChange);
    }
  }

  void _onFocusChange() {
    if (mounted) setState(() => _focused = _focusNode.hasFocus);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _internalFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const idleInk = Color(0xFF475569);
    const idleBorder = Color(0xFF94A3B8);
    final activeColor = widget.errorText != null
        ? AppColors.rose
        : (_focused ? AppColors.primary : idleInk);

    return TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      autofillHints: widget.autofillHints,
      obscureText: widget.isPassword ? _obscure : false,
      minLines: widget.minLines,
      maxLines: widget.isPassword ? 1 : widget.maxLines,
      scrollPadding: const EdgeInsets.only(bottom: 110),
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.charcoal,
      ),
      decoration: InputDecoration(
        labelText: widget.label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: widget.hintText,
        errorText: widget.errorText,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: activeColor,
        ),
        floatingLabelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: activeColor,
        ),
        hintStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF94A3B8),
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 14, right: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.prefixIcon,
                size: 19,
                color: activeColor,
              ),
              const SizedBox(width: 12),
              Container(width: 1.2, height: 22, color: _focused ? AppColors.primary : const Color(0xFFCBD5E1)),
            ],
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: widget.isPassword
            ? IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 19,
                  color: activeColor,
                ),
              )
            : (widget.isValid
                ? Icon(Icons.check_circle_rounded, size: 19, color: _focused ? AppColors.primary : idleInk)
                : null),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: widget.errorText != null ? AppColors.rose : idleBorder,
            width: 1.25,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: widget.errorText != null ? AppColors.rose : AppColors.primary,
            width: 1.9,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.rose, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.rose, width: 1.9),
        ),
      ),
    );
  }
}
