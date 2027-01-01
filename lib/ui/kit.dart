import 'package:flutter/material.dart';

import 'theme.dart';
import 'tokens.dart';

/// The app's shared pieces, drawn after the website's cards, stat tiles and
/// badges so a screen reads like the web's.

/// The orange "I" mark with the brand gradient.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.iraj;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: c.brand,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: c.brandTo.withValues(alpha: 0.25),
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.06),
          ),
        ],
      ),
      child: Text(
        'I',
        style: TextStyle(
          fontFamily: brandFont,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.52,
          color: c.onPrimary,
          height: 1,
        ),
      ),
    );
  }
}

/// "Iraj Core" in the brand type.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 22, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.iraj;
    return Text.rich(
      TextSpan(children: [
        TextSpan(
          text: 'Iraj ',
          style: TextStyle(color: color ?? c.foreground),
        ),
        TextSpan(text: 'Core', style: TextStyle(color: c.primary)),
      ]),
      style: TextStyle(
        fontFamily: brandFont,
        fontWeight: FontWeight.w700,
        fontSize: size,
        letterSpacing: -0.3,
      ),
    );
  }
}

/// A white card with the website's border, radius and soft shadow.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.borderColor,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final c = context.iraj;
    final radius = BorderRadius.circular(Radii.lg);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? c.card,
        borderRadius: radius,
        border: Border.all(color: borderColor ?? c.border),
        boxShadow: Shadows.xs,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// A button with the brand gradient, for the one main step on a screen.
class BrandButton extends StatelessWidget {
  const BrandButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.expand = true,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.iraj;
    final enabled = onPressed != null && !busy;
    final radius = BorderRadius.circular(Radii.md);
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: c.brand,
          borderRadius: radius,
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: c.brandTo.withValues(alpha: 0.22),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? onPressed : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (busy)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.2, color: c.onPrimary),
                    )
                  else if (icon != null)
                    Icon(icon, size: 20, color: c.onPrimary),
                  if (busy || icon != null) const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: sans,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: c.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small heading above a group of cards, with an optional action.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.padding});
  final String text;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(20, 22, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.titleMedium),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A round icon on a soft tint, as on the website's stat cards.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon,
      {super.key, this.size = 40, this.background, this.foreground});
  final IconData icon;
  final double size;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final c = context.iraj;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? c.accent,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Icon(icon, size: size * 0.5, color: foreground ?? c.accentForeground),
    );
  }
}

/// One figure: an icon, its label and the value, like the web's StatCard.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.tint,
    this.tintForeground,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color? tint;
  final Color? tintForeground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          IconBadge(icon,
              size: 38, background: tint, foreground: tintForeground),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 19,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum Tone { neutral, brand, success, warning, danger }

/// A small rounded badge, like the website's Badge.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tone = Tone.neutral, this.icon});
  final String text;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.iraj;
    final (bg, fg) = switch (tone) {
      Tone.neutral => (c.muted, c.mutedForeground),
      Tone.brand => (c.accent, c.accentForeground),
      Tone.success => (c.successSoft, c.success),
      Tone.warning => (c.warningSoft, c.warning),
      Tone.danger => (c.destructiveSoft, c.destructive),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontFamily: sans,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// A name's initials on a tinted square.
class Initials extends StatelessWidget {
  const Initials(this.name, {super.key, this.size = 42, this.done = false});
  final String name;
  final double size;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = context.iraj;
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final letters =
        words.take(2).map((w) => w.characters.first.toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done ? c.successSoft : c.accent,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: done
          ? Icon(Icons.check_rounded, color: c.success, size: size * 0.55)
          : Text(
              letters.isEmpty ? '?' : letters,
              style: TextStyle(
                fontFamily: sans,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.36,
                color: c.accentForeground,
              ),
            ),
    );
  }
}

/// A calm note in the middle of an empty list.
class EmptyNote extends StatelessWidget {
  const EmptyNote({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });
  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBadge(icon, size: 56),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(body!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: context.iraj.mutedForeground)),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// A row in a card list: leading, title, subtitle, pills and a chevron.
class RowCard extends StatelessWidget {
  const RowCard({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.pills = const [],
    this.trailing,
    this.onTap,
  });
  final Widget leading;
  final String title;
  final String? subtitle;
  final List<Widget> pills;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = context.iraj;
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontSize: 15)),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall),
                ],
                if (pills.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 4, children: pills),
                ],
              ],
            ),
          ),
          trailing ??
              Icon(Icons.chevron_right_rounded, color: c.mutedForeground),
        ],
      ),
    );
  }
}

/// A square action on a grid: icon over a label.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = context.iraj;
    final theme = Theme.of(context);
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Panel(
        onTap: onTap,
        color: primary ? c.accent : null,
        borderColor: primary ? c.primary.withValues(alpha: 0.4) : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconBadge(icon,
                size: 44,
                background: primary ? c.card : c.accent,
                foreground: c.accentForeground),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: theme.textTheme.titleSmall,
            ),
          ],
        ),
      ),
    );
  }
}
