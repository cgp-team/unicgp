import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:unicgp/core/theme/app_theme.dart';

class AppCard extends StatelessWidget {
  const AppCard(
      {super.key, required this.child, this.onTap, this.padding = 16});

  final Widget child;
  final VoidCallback? onTap;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(padding: EdgeInsets.all(padding), child: child),
      ),
    );
  }
}

class AppStatusChip extends StatelessWidget {
  const AppStatusChip(this.label, {super.key, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: colors.onPrimaryContainer),
            const SizedBox(width: 4),
          ],
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: colors.onPrimaryContainer)),
        ],
      ),
    );
  }
}

class AppAnimatedSwitch extends StatelessWidget {
  const AppAnimatedSwitch({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    return AnimatedSwitcher(
      duration: AppMotion.state,
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.curve,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.035), end: Offset.zero)
              .animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.success = false,
    this.style,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool success;
  final ButtonStyle? style;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled =
        widget.onPressed != null && !widget.loading && !widget.success;
    final foreground = widget.style?.foregroundColor?.resolve({}) ??
        Theme.of(context).colorScheme.onPrimary;
    return Listener(
      onPointerDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed && !AppMotion.reduced(context) ? 0.985 : 1,
        duration: AppMotion.duration(context, AppMotion.press),
        child: FilledButton(
          style: widget.style,
          onPressed: enabled ? widget.onPressed : null,
          onFocusChange: (focused) => setState(() => _pressed = focused),
          child: AppAnimatedSwitch(
            child: widget.loading
                ? Semantics(
                    label: '正在处理',
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.3,
                        color: foreground,
                      ),
                    ),
                  )
                : Row(
                    key: ValueKey('${widget.label}-${widget.success}'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                          widget.success
                              ? Icons.check_circle_outline
                              : widget.icon,
                          size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                          child: Text(widget.success ? '已完成' : widget.label)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class AppHero extends StatelessWidget {
  const AppHero({
    super.key,
    required this.title,
    required this.subtitle,
    this.leading,
    this.trailing,
    this.bottom,
    this.emphasized = true,
  });

  final String title;
  final String subtitle;
  final Widget? leading;
  final Widget? trailing;
  final Widget? bottom;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = emphasized ? colors.onPrimary : colors.onSurface;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: emphasized ? colors.primary : colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: emphasized
            ? null
            : Border.all(color: colors.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Stack(
        children: [
          if (emphasized)
            Positioned(
              right: -18,
              top: -12,
              child: SvgPicture.asset(
                'assets/icons/route_mark.svg',
                width: 150,
                height: 150,
                colorFilter: ColorFilter.mode(
                  foreground.withValues(alpha: 0.13),
                  BlendMode.srcIn,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (leading != null) leading!,
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(color: foreground),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: foreground.withValues(
                            alpha: emphasized ? 0.88 : 0.72),
                      ),
                ),
                if (trailing != null) trailing!,
                if (bottom != null) ...[
                  const SizedBox(height: 20),
                  bottom!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.brightness == Brightness.dark
            ? AppColors.darkSurface
            : AppColors.surface,
        border: Border(
            top: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.6))),
        boxShadow: [
          BoxShadow(
              color: colors.shadow.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
          top: false,
          child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), child: child)),
    );
  }
}

class AppListGroup extends StatelessWidget {
  const AppListGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index < children.length - 1)
              const Divider(height: 1, indent: 56, endIndent: 16),
          ],
        ],
      ),
    );
  }
}
