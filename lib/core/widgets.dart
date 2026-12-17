import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart' show XFile;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../screens/selfie_camera_screen.dart';
import 'avatar_store.dart';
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
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, (0.5 - _anim.value) * widget.offsetY * 2),
        child: child,
      ),
      child: widget.child,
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
    }
  }

  Future<void> _load() async {
    final cached = CharacterIllustration._svgCache[widget.assetPath];
    if (cached != null) {
      if (mounted) {
        setState(() {
          _rawSvg = cached;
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
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _rawSvg = null;
          _failed = true;
        });
      }
    }
  }

  String _applyBrandTint(String raw) {
    final targetHex = widget.accentHex ?? (widget.onBlueSurface ? '#C8FF3E' : '#0A74FF');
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

  @override
  Widget build(BuildContext context) {
    if (_rawSvg != null) {
      return SvgPicture.string(
        _applyBrandTint(_rawSvg!),
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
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
                color: (disabled && !loading) ? AppColors.lime.withValues(alpha: 0.65) : AppColors.lime,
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
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadows.softCard,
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
        border: Border.all(color: AppColors.hairline),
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
        border: Border.all(color: AppColors.hairline),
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
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasValue ? AppColors.primary : AppColors.hairline,
            width: hasValue ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              prefixIcon,
              size: 19,
              color: hasValue ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hasValue ? selected.label : hint,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
                  color: hasValue ? AppColors.charcoal : AppColors.textMuted,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: hasValue ? AppColors.lime : AppColors.surfaceSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 19,
                color: hasValue ? AppColors.charcoal : AppColors.primary,
              ),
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
            padding: EdgeInsets.fromLTRB(18, 12, 18, bottomPad > 0 ? bottomPad + 10 : 18),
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
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      hintText: 'Cari pilihan...',
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                    ),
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
                                  border: Border.all(
                                    color: selected ? AppColors.charcoal : AppColors.hairline,
                                  ),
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
                                        border: Border.all(
                                          color: selected ? AppColors.lime : AppColors.hairline,
                                          width: 1.5,
                                        ),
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
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengambil foto kamera.')),
        );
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
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
                            decoration: BoxDecoration(
                              color: selected ? AppColors.charcoal : AppColors.surfaceInput,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: selected ? AppColors.charcoal : AppColors.hairline,
                              ),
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
                                        border: Border.all(
                                          color: selected ? AppColors.lime : AppColors.hairline,
                                          width: selected ? 2.2 : 1,
                                        ),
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

                      final topOffset = refreshing
                          ? 14.0
                          : (-42.0 + progress * 56.0).clamp(-42.0, 22.0);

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

/// Clean circular page loading spinner (flat Electric Blue ring).
class AppLoadingIndicator extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        color: color,
        strokeWidth: strokeWidth,
        strokeCap: StrokeCap.round,
      ),
    );
  }
}
