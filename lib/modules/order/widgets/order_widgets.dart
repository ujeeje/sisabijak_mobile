import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The Order System palette is scoped to this module so the other team
/// members' screens keep their own existing styles.
abstract final class OrderColors {
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF171C17);
  static const primary = Color(0xFF41583B);
  static const dark = Color(0xFF304E32);
  static const muted = Color(0xFF68736A);
  static const faint = Color(0xFF8A948A);
  static const border = Color(0xFFD6DED3);
  static const surface = Color(0xFFE6EEE3);
  static const soft = Color(0xFFF4F8F2);
  static const pale = Color(0xFFDDEBDD);
  static const accent = Color(0xFFC8E0C7);
  static const tabs = Color(0xFFEEF0EE);
  static const disabled = Color(0xFFAAB3A8);
  static const photo = Color(0xFFF0EFEB);

  static const gentle = LinearGradient(
    colors: [Color(0xFFC9E0C7), Color(0xFFE5EFE3)],
  );
  static const balance = LinearGradient(
    colors: [Color(0xFF91B78E), Color(0xFFE2EEE0)],
  );
}

abstract final class OrderTypography {
  static const family = 'OrderInter';

  static TextStyle style({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = OrderColors.ink,
    double height = 1.3,
    TextDecoration? decoration,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
    color: color,
    height: height,
    decoration: decoration,
  );
}

class OrderText extends StatelessWidget {
  final String text;
  final double size;
  final bool bold;
  final Color color;
  final TextAlign? align;
  final double height;
  final TextDecoration? decoration;

  const OrderText(
    this.text, {
    super.key,
    this.size = 14,
    this.bold = false,
    this.color = OrderColors.ink,
    this.align,
    this.height = 1.3,
    this.decoration,
  });

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: OrderTypography.style(
      size: size,
      weight: bold ? FontWeight.w700 : FontWeight.w400,
      color: color,
      height: height,
      decoration: decoration,
    ),
  );
}

/// Preserve the original route when returning from a screen. Direct preview
/// routes also need a way back when they are the only navigator entry.
void orderGoBack(BuildContext context, Widget fallback) {
  if (Navigator.canPop(context)) {
    Navigator.pop(context);
  } else {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => fallback),
    );
  }
}

class OrderScaffold extends StatelessWidget {
  final String backLabel;
  final VoidCallback onBack;
  final Widget body;
  final Widget? headerAction;
  final Widget? topBar;
  final Widget? bottomNavigationBar;

  const OrderScaffold({
    super.key,
    this.backLabel = 'Back to Home',
    required this.onBack,
    required this.body,
    this.headerAction,
    this.topBar,
    this.bottomNavigationBar,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: OrderColors.white,
        primaryColor: OrderColors.primary,
        colorScheme: theme.colorScheme.copyWith(
          primary: OrderColors.primary,
          onPrimary: OrderColors.white,
          surface: OrderColors.white,
          onSurface: OrderColors.ink,
        ),
        textTheme: theme.textTheme.apply(
          fontFamily: OrderTypography.family,
          bodyColor: OrderColors.ink,
          displayColor: OrderColors.ink,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: OrderColors.white,
          selectedItemColor: OrderColors.primary,
          unselectedItemColor: OrderColors.muted,
          elevation: 1,
        ),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: OrderColors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: OrderColors.white,
          bottomNavigationBar: bottomNavigationBar,
          body: SafeArea(
            bottom: bottomNavigationBar == null,
            child: Column(
              children: [
                topBar ??
                    _OrderTopBar(
                      backLabel: backLabel,
                      onBack: onBack,
                      action: headerAction,
                    ),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderTopBar extends StatelessWidget {
  final String backLabel;
  final VoidCallback onBack;
  final Widget? action;

  const _OrderTopBar({
    required this.backLabel,
    required this.onBack,
    this.action,
  });

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: OrderColors.soft,
    child: Align(
      alignment: Alignment.center,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Tooltip(
                    message: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    child: TextButton(
                      onPressed: onBack,
                      style: TextButton.styleFrom(
                        foregroundColor: OrderColors.dark,
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.arrow_back, size: 18),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              backLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: OrderTypography.style(
                                size: 12,
                                weight: FontWeight.w600,
                                color: OrderColors.dark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const _OrderBrand(),
              ?action,
            ],
          ),
        ),
      ),
    ),
  );
}

class _OrderBrand extends StatelessWidget {
  const _OrderBrand();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 21,
        height: 21,
        decoration: BoxDecoration(
          color: OrderColors.pale,
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(
          Icons.eco_outlined,
          color: OrderColors.primary,
          size: 17,
        ),
      ),
      const SizedBox(width: 6),
      const OrderText(
        'SisaBijak',
        size: 13,
        bold: true,
        color: OrderColors.dark,
      ),
      const SizedBox(width: 8),
    ],
  );
}

class OrderBody extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  const OrderBody({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 24),
  });

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: SingleChildScrollView(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

class OrderPageHeading extends StatelessWidget {
  final String title;
  final String description;
  final double size;

  const OrderPageHeading(
    this.title,
    this.description, {
    super.key,
    this.size = 30,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OrderText(
          title,
          size: size,
          bold: true,
          color: OrderColors.dark,
          height: 34.5 / size,
        ),
        const SizedBox(height: 5),
        OrderText(
          description,
          size: 13,
          color: OrderColors.muted,
          height: 1.38,
        ),
      ],
    ),
  );
}

class OrderPanel extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final Color color;
  final bool outlined;
  final Gradient? gradient;
  final Widget? trailing;
  final double titleSpacing;

  const OrderPanel({
    super.key,
    this.title,
    required this.children,
    this.padding = const EdgeInsets.all(16),
    this.color = OrderColors.surface,
    this.outlined = false,
    this.gradient,
    this.trailing,
    this.titleSpacing = 12,
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color,
      gradient: gradient,
      borderRadius: BorderRadius.circular(18),
      border: outlined ? Border.all(color: OrderColors.border) : null,
    ),
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          Row(
            children: [
              Expanded(
                child: OrderText(
                  title!,
                  size: 17,
                  bold: true,
                  color: OrderColors.dark,
                  height: 1.2,
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          SizedBox(height: titleSpacing),
        ],
        ...children,
      ],
    ),
  );
}

class OrderButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool outline;
  final IconData? icon;
  final IconData? trailingIcon;
  final double minHeight;
  final double fontSize;

  const OrderButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.outline = false,
    this.icon,
    this.trailingIcon,
    this.minHeight = 46,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    final labelWidget = Row(
      mainAxisSize: trailingIcon == null ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
        if (trailingIcon != null) const SizedBox(width: 26),
        if (trailingIcon == null)
          Flexible(child: Text(label, textAlign: TextAlign.center))
        else
          Expanded(child: Text(label, textAlign: TextAlign.center)),
        if (trailingIcon != null) ...[
          const SizedBox(width: 8),
          Icon(trailingIcon, size: 18),
        ],
      ],
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(50),
    );
    final textStyle = OrderTypography.style(
      size: fontSize,
      weight: FontWeight.w700,
    );
    return SizedBox(
      width: double.infinity,
      child: outline
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: OrderColors.dark,
                backgroundColor: OrderColors.white,
                disabledForegroundColor: OrderColors.muted,
                side: const BorderSide(color: OrderColors.primary),
                minimumSize: Size(0, minHeight),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                shape: shape,
                textStyle: textStyle,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: labelWidget,
            )
          : FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: OrderColors.primary,
                foregroundColor: OrderColors.white,
                disabledBackgroundColor: OrderColors.disabled,
                disabledForegroundColor: OrderColors.white,
                minimumSize: Size(0, minHeight),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                shape: shape,
                textStyle: textStyle,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: labelWidget,
            ),
    );
  }
}

class OrderBadge extends StatelessWidget {
  final String label;
  const OrderBadge(this.label, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: OrderColors.accent,
      borderRadius: BorderRadius.circular(30),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
    child: OrderText(
      label,
      size: 11.5,
      bold: true,
      color: OrderColors.dark,
      height: 1.2,
    ),
  );
}

class OrderRoundIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;
  final Color background;
  const OrderRoundIcon(
    this.icon, {
    super.key,
    this.size = 36,
    this.color = OrderColors.dark,
    this.background = OrderColors.pale,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: background, shape: BoxShape.circle),
    child: Icon(icon, size: size * 0.56, color: color),
  );
}

class OrderDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final double size;
  const OrderDetailRow(
    this.label,
    this.value, {
    super.key,
    this.valueColor = OrderColors.ink,
    this.size = 13,
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: 5,
        child: OrderText(
          label,
          color: OrderColors.muted,
          size: size,
          height: 1.2,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        flex: 6,
        child: OrderText(
          value,
          size: size,
          bold: true,
          color: valueColor,
          align: TextAlign.end,
          height: 1.2,
        ),
      ),
    ],
  );
}

class OrderDivider extends StatelessWidget {
  final double height;
  const OrderDivider({super.key, this.height = 20});
  @override
  Widget build(BuildContext context) =>
      Divider(height: height, thickness: 1, color: OrderColors.border);
}

class OrderMeta extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? note;
  const OrderMeta({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.note,
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OrderRoundIcon(icon),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OrderText(label, size: 11.5, color: OrderColors.muted, height: 1.2),
            const SizedBox(height: 1),
            OrderText(value, size: 14, bold: true, height: 1.15),
            if (note != null) ...[
              const SizedBox(height: 2),
              OrderText(
                note!,
                size: 11,
                color: OrderColors.muted,
                height: 1.25,
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class OrderProductPhoto extends StatelessWidget {
  final String url;
  final double size;
  final String placeholderLabel;
  const OrderProductPhoto({
    super.key,
    required this.url,
    this.size = 84,
    this.placeholderLabel = 'Package photo',
  });

  Widget _placeholder() => ColoredBox(
    color: OrderColors.photo,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.image_outlined, size: 24, color: OrderColors.faint),
        const SizedBox(height: 6),
        OrderText(placeholderLabel, size: 10.5, color: OrderColors.muted),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url.isEmpty
          ? _placeholder()
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _placeholder(),
            ),
    ),
  );
}

class OrderEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final double minHeight;
  const OrderEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.minHeight = 200,
  });

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: minHeight),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          OrderRoundIcon(icon, size: 62),
          const SizedBox(height: 18),
          OrderText(
            title,
            size: 17.5,
            bold: true,
            color: OrderColors.dark,
            align: TextAlign.center,
          ),
          const SizedBox(height: 8),
          OrderText(
            message,
            size: 13,
            color: OrderColors.muted,
            align: TextAlign.center,
            height: 1.45,
          ),
          if (action != null) ...[const SizedBox(height: 18), action!],
        ],
      ),
    ),
  );
}

class OrderNotice extends StatelessWidget {
  final String message;
  const OrderNotice(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: OrderColors.soft,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: OrderColors.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const OrderRoundIcon(Icons.info_outline, size: 30),
        const SizedBox(width: 10),
        Expanded(child: OrderText(message, size: 13, color: OrderColors.muted)),
      ],
    ),
  );
}

class OrderTabs extends StatelessWidget {
  final List<Tab> tabs;
  final TabController? controller;
  const OrderTabs({super.key, required this.tabs, this.controller});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: OrderColors.tabs,
      borderRadius: BorderRadius.circular(30),
    ),
    padding: const EdgeInsets.all(4),
    child: TabBar(
      controller: controller,
      tabs: tabs,
      labelStyle: OrderTypography.style(size: 14, weight: FontWeight.w700),
      unselectedLabelStyle: OrderTypography.style(
        size: 14,
        weight: FontWeight.w600,
      ),
      labelColor: OrderColors.white,
      unselectedLabelColor: OrderColors.ink,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: BoxDecoration(
        color: OrderColors.primary,
        borderRadius: BorderRadius.circular(30),
      ),
      dividerColor: Colors.transparent,
      splashBorderRadius: BorderRadius.circular(30),
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
    ),
  );
}
