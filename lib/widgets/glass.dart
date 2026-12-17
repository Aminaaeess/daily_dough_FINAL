import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Cream background with soft yellow light, so the glass has something to blur.
class AppBackground extends StatelessWidget {
  AppBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget blob(double size, double alpha) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [
              AppTheme.yellow.withValues(alpha: alpha),
              AppTheme.yellow.withValues(alpha: 0),
            ]),
          ),
        );
    return Stack(children: [
      Positioned.fill(child: ColoredBox(color: AppTheme.cream)),
      Positioned(right: -180, top: -140, child: blob(420, AppTheme.glow)),
      Positioned(left: -180, top: 420, child: blob(400, AppTheme.glow * .66)),
      Positioned.fill(child: child),
    ]);
  }
}

/// Frosted white card: blur + translucent fill + bright hairline border.
class Glass extends StatelessWidget {
  Glass({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding = const EdgeInsets.all(20),
    this.tint,
    this.gradient,
    this.onTap,
    this.onLongPress,
    this.shadow = true,
    this.width,
    this.height,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? tint;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool shadow;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null || onLongPress != null) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(onTap: onTap, onLongPress: onLongPress, borderRadius: br, child: content),
      );
    }
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: shadow
            ? [BoxShadow(color: AppTheme.shadow, blurRadius: 28, offset: Offset(0, 10))]
            : null,
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: gradient == null ? (tint ?? AppTheme.glassFill) : null,
              gradient: gradient,
              borderRadius: br,
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// Round glass icon button (back, search, edit, …).
class GlassIconButton extends StatelessWidget {
  GlassIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 52,
    this.badge = false,
    this.tint,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;
  final bool badge;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(children: [
          Glass(
            radius: size / 2,
            padding: EdgeInsets.zero,
            tint: tint,
            onTap: onTap,
            width: size,
            height: size,
            child: Center(child: Icon(icon, size: 22, color: tint == AppTheme.yellow ? AppTheme.onAccent : AppTheme.ink)),
          ),
          if (badge)
            Positioned(
              top: size * .22,
              right: size * .24,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppTheme.red,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.surface, width: 2),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Yellow round button with a soft glow (play, send…).
class AccentCircleButton extends StatelessWidget {
  AccentCircleButton({super.key, required this.icon, required this.label, required this.onTap, this.size = 54});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: AppTheme.yellow.withValues(alpha: .6), blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: Material(
          color: AppTheme.yellow,
          shape: CircleBorder(),
          child: InkWell(
            customBorder: CircleBorder(),
            onTap: onTap,
            child: Icon(icon, color: AppTheme.onAccent, size: size * .42),
          ),
        ),
      ),
    );
  }
}

/// Pill button: dark (default) or yellow, optional arrow chip and subtitle.
class PillButton extends StatelessWidget {
  PillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.dark = true,
    this.arrow = false,
    this.height = 62,
    this.subtitle,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onTap;
  final bool dark;
  final bool arrow;
  final double height;
  final String? subtitle;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? AppTheme.contrastBg : AppTheme.yellow;
    final fg = dark ? AppTheme.contrastFg : AppTheme.onAccent;
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: arrow ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Text(label, style: TextStyle(fontSize: height > 54 ? 17 : 15, fontWeight: FontWeight.w700, color: fg)),
        if (subtitle != null)
          Text(subtitle!, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: dark ? AppTheme.yellow : AppTheme.onAccent)),
      ],
    );
    return Container(
      height: height,
      width: expand ? double.infinity : null,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height / 2),
        boxShadow: [
          BoxShadow(
            color: (dark ? AppTheme.contrastBg : AppTheme.yellow).withValues(alpha: dark ? .22 : .55),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(height / 2),
        child: InkWell(
          borderRadius: BorderRadius.circular(height / 2),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.only(left: arrow ? 22 : 20, right: arrow ? 7 : 20),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: arrow ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
              children: [
                text,
                if (arrow) ...[
                  SizedBox(width: 14),
                  Container(
                    width: height - 14,
                    height: height - 14,
                    decoration: BoxDecoration(color: AppTheme.yellow, shape: BoxShape.circle),
                    child: Icon(Icons.arrow_forward_rounded, size: 18, color: AppTheme.onAccent),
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

/// Picture from a URL (Firebase Storage / any https), an asset path, or a
/// soft placeholder when nothing is set yet.
class MediaBox extends StatelessWidget {
  MediaBox({
    super.key,
    this.url = '',
    this.label = 'Зураг',
    this.radius = 0,
    this.width,
    this.height,
    this.color,
    this.icon = Icons.image_outlined,
    this.circle = false,
  });

  final String url;
  final String label;
  final double radius;
  final double? width;
  final double? height;
  final Color? color;
  final IconData icon;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: color ?? AppTheme.yellowLight,
      alignment: Alignment.center,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: AppTheme.muted, size: 22),
        if (label.isNotEmpty) ...[
          SizedBox(height: 4),
          Text(label, style: Txt.sub, textAlign: TextAlign.center),
        ],
      ]),
    );
    Widget child;
    if (url.isEmpty) {
      child = placeholder;
    } else if (url.startsWith('http')) {
      child = Image.network(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (_, __, ___) => placeholder,
        loadingBuilder: (_, img, progress) => progress == null ? img : placeholder,
      );
    } else {
      child = Image.asset(url, width: width, height: height, fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder);
    }
    if (circle) return ClipOval(child: SizedBox(width: width, height: height, child: child));
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: SizedBox(width: width, height: height, child: child));
  }
}

/// Section title with an optional underlined action on the right.
class SectionHeader extends StatelessWidget {
  SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: Text(title, style: Txt.h2)),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(foregroundColor: AppTheme.ink, padding: EdgeInsets.symmetric(horizontal: 4)),
            child: Text(action!, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, decoration: TextDecoration.underline)),
          ),
      ],
    );
  }
}

/// Small rounded label (e.g. "Өдөр 12").
class Tag extends StatelessWidget {
  Tag(this.text, {super.key, this.color = AppTheme.yellow, this.textColor = AppTheme.onAccent, this.icon});
  final String text;
  final Color color;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: textColor), SizedBox(width: 4)],
        Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textColor)),
      ]),
    );
  }
}

/// Chip used for filters and tabs.
class ChoicePill extends StatelessWidget {
  ChoicePill({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: selected ? AppTheme.onAccent : AppTheme.ink));
    if (selected) {
      return Material(
        color: AppTheme.yellow,
        borderRadius: BorderRadius.circular(21),
        child: InkWell(
          borderRadius: BorderRadius.circular(21),
          onTap: onTap,
          child: Container(height: 42, padding: EdgeInsets.symmetric(horizontal: 18), alignment: Alignment.center, child: text),
        ),
      );
    }
    return Glass(
      radius: 21,
      height: 42,
      padding: EdgeInsets.symmetric(horizontal: 18),
      onTap: onTap,
      shadow: false,
      child: Center(child: text),
    );
  }
}

/// Letter avatar circle.
class InitialAvatar extends StatelessWidget {
  InitialAvatar(this.name, {super.key, this.size = 42, this.color = AppTheme.yellow, this.textColor});
  final String name;
  final double size;
  final Color color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: AppTheme.surface, width: 2)),
      alignment: Alignment.center,
      child: Text(letter, style: TextStyle(fontSize: size * .36, fontWeight: FontWeight.w700, color: textColor ?? (color == AppTheme.yellow ? AppTheme.onAccent : AppTheme.ink))),
    );
  }
}

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
