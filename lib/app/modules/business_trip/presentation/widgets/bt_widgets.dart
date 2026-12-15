import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

const btWarn = Color(0xFFC2620A);
const btWarnIcon = Color(0xFFEA7A1A);
const btWarnBg = Color(0xFFFFF4E5);
const btOkBg = Color(0xFFE9F7EE);
const btMutedBg = Color(0xFFEEF0F7);

/// White card, 14 px radius, the app's double soft shadow.
class BtCard extends StatelessWidget {
  const BtCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.color = white,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final body = Padding(padding: padding ?? REdgeInsets.all(16), child: child);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: Shadows.small,
      ),
      child: onTap == null
          ? body
          : Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14.r),
              clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: onTap, child: body),
            ),
    );
  }
}

/// Status as dot + text (no pill), as in the rest of MyRoyal.
class BtStatus extends StatelessWidget {
  const BtStatus(this.status, {super.key});
  final TripStatus status;

  @override
  Widget build(BuildContext context) {
    final c = BtFormat.statusColor(status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6.w,
          height: 6.w,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        SizedBox(width: 6.w),
        Text(status.label, style: TS.labelMedium.copyWith(color: c)),
      ],
    );
  }
}

class BtSectionTitle extends StatelessWidget {
  const BtSectionTitle(this.title, {super.key, this.trailing, this.padding});
  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? REdgeInsets.fromLTRB(0, 24, 0, 12),
      child: Row(
        children: [
          Expanded(child: Text(title, style: TS.titleMedium)),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class BtLink extends StatelessWidget {
  const BtLink(this.text,
      {super.key, this.onTap, this.icon, this.color = primary2});
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6.r),
      child: Padding(
        padding: REdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16.w, color: color),
              SizedBox(width: 6.w),
            ],
            Text(text, style: TS.labelMedium.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

enum BtButtonStyle { primary, outline, gold, danger, dangerOutline }

class BtButton extends StatelessWidget {
  const BtButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.style = BtButtonStyle.primary,
    this.icon,
    this.loading = false,
    this.height,
  });

  final String text;
  final VoidCallback? onPressed;
  final BtButtonStyle style;
  final IconData? icon;
  final bool loading;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final (Color bg, Color fg, Color? border) = switch (style) {
      BtButtonStyle.primary => (primary, white, null),
      BtButtonStyle.danger => (red, white, null),
      BtButtonStyle.outline => (white, primary, primary),
      BtButtonStyle.gold => (white, secondary, secondary),
      BtButtonStyle.dangerOutline => (white, red, red),
    };
    final bgEff =
        enabled ? bg : (border == null ? const Color(0xFFC9CCD8) : white);
    final fgEff = enabled ? fg : (border == null ? white : darkGrey);
    return SizedBox(
      height: height ?? 48.h,
      width: double.infinity,
      child: Material(
        color: bgEff,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: border == null
              ? BorderSide.none
              : BorderSide(color: enabled ? border : borderColor, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                }
              : null,
          child: Center(
            child: loading
                ? SizedBox(
                    width: 20.w,
                    height: 20.w,
                    child:
                        CircularProgressIndicator(strokeWidth: 2, color: fgEff),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 18.w, color: fgEff),
                        SizedBox(width: 8.w),
                      ],
                      Flexible(
                        child: Text(
                          text,
                          overflow: TextOverflow.ellipsis,
                          style: TS.labelLarge.copyWith(color: fgEff),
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

/// Fixed bottom area with a top hairline, for the screen's main actions.
class BtBottomBar extends StatelessWidget {
  const BtBottomBar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: white,
        border: Border(top: BorderSide(color: borderSubtle)),
      ),
      padding: EdgeInsets.fromLTRB(
          16.w, 12.h, 16.w, 12.h + MediaQuery.of(context).viewPadding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: 10.h),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Scaffold used by every Perjalanan Dinas screen: navy gradient app bar,
/// scrollable body, optional fixed bottom bar.
class BtScaffold extends StatelessWidget {
  const BtScaffold({
    super.key,
    required this.title,
    required this.body,
    this.bottom,
    this.onBack,
  });

  final String title;
  final Widget body;
  final Widget? bottom;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).viewPadding.top;
    return Scaffold(
      backgroundColor: bgColor,
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(gradient: Gradients.primary()),
            padding: EdgeInsets.only(top: top),
            height: 60 + top,
            child: Row(
              children: [
                Padding(
                  padding: REdgeInsets.fromLTRB(14, 8, 10, 8),
                  child: InkWell(
                    onTap: onBack ?? () => Navigator.of(context).maybePop(),
                    borderRadius: BorderRadius.circular(10.r),
                    child: Container(
                      width: 34.w,
                      height: 34.w,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(Icons.arrow_back_ios_new_rounded,
                          size: 16.w, color: white),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TS.titleSmall.copyWith(color: white),
                  ),
                ),
                SizedBox(width: 16.w),
              ],
            ),
          ),
          Expanded(child: body),
          if (bottom != null) bottom!,
        ],
      ),
    );
  }
}

/// Outlined pill choices (Jenis perjalanan, Kendaraan, Kategori).
class BtChoiceChips<T> extends StatelessWidget {
  const BtChoiceChips({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.columns = 3,
    this.isEnabled,
  });

  final List<T> values;
  final T? selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  final int columns;
  final bool Function(T)? isEnabled;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final gap = 8.w;
      final w = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: values.map((v) {
          final sel = v == selected;
          final enabled = isEnabled?.call(v) ?? true;
          return SizedBox(
            width: w,
            height: 40.h,
            child: Material(
              color: enabled ? white : btMutedBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
                side: BorderSide(
                  color: sel ? primary : borderSubtle,
                  width: sel ? 1.5 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: enabled ? () => onSelected(v) : null,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!enabled) ...[
                        Icon(Icons.lock_rounded, size: 13.w, color: darkGrey),
                        SizedBox(width: 4.w),
                      ],
                      Flexible(
                        child: Text(
                          label(v),
                          overflow: TextOverflow.ellipsis,
                          style: TS.labelMedium.copyWith(
                            color: !enabled
                                ? darkGrey
                                : (sel ? primary : greyText),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      );
    });
  }
}

/// Grey track with a solid navy selected segment (Mobil / Motor, Rumah / Kantor).
class BtSegmented<T> extends StatelessWidget {
  const BtSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.icon,
  });

  final List<T> values;
  final T? selected;
  final String Function(T) label;
  final IconData Function(T)? icon;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: REdgeInsets.all(4),
      decoration: BoxDecoration(
          color: btMutedBg, borderRadius: BorderRadius.circular(12.r)),
      child: Row(
        children: values.map((v) {
          final sel = v == selected;
          final fg = sel ? white : greyText;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelected(v),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 36.h,
                decoration: BoxDecoration(
                  color: sel ? primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(9.r),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon!(v), size: 16.w, color: fg),
                      SizedBox(width: 6.w),
                    ],
                    Flexible(
                      child: Text(
                        label(v),
                        overflow: TextOverflow.ellipsis,
                        style: TS.labelMedium.copyWith(color: fg),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class BtFieldLabel extends StatelessWidget {
  const BtFieldLabel(this.text, {super.key, this.required = false});
  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: REdgeInsets.only(bottom: 8),
      child: Text(
        required ? '$text *' : text,
        style: TS.labelLarge,
      ),
    );
  }
}

/// White input with a soft border, as on the Figma forms.
class BtTextField extends StatelessWidget {
  const BtTextField({
    super.key,
    this.controller,
    this.hint,
    this.errorText,
    this.maxLines = 1,
    this.keyboardType,
    this.prefix,
    this.prefixIcon,
    this.suffixText,
    this.onChanged,
    this.readOnly = false,
    this.onTap,
    this.maxLength,
    this.inputFormatters,
  });

  final TextEditingController? controller;
  final String? hint;
  final String? errorText;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? prefix;
  final IconData? prefixIcon;
  final String? suffixText;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final VoidCallback? onTap;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: c, width: w),
        );
    return TextField(
      controller: controller,
      maxLines: maxLines,
      minLines: maxLines > 1 ? 3 : 1,
      keyboardType: keyboardType,
      onChanged: onChanged,
      readOnly: readOnly,
      onTap: onTap,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      style: TS.bodyMedium,
      decoration: InputDecoration(
        filled: true,
        fillColor: white,
        hintText: hint,
        errorText: errorText,
        errorStyle: TS.bodySmall.copyWith(color: red),
        counterText: '',
        prefixText: prefix,
        prefixStyle: TS.bodyMedium,
        suffixText: suffixText,
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, size: 20.w, color: greyText),
        contentPadding: REdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: TS.bodyMedium.copyWith(color: appHintColor),
        border: b(borderSubtle),
        enabledBorder: b(borderSubtle),
        focusedBorder: b(secondary, 1.5),
        errorBorder: b(red),
        focusedErrorBorder: b(red, 1.5),
      ),
    );
  }
}

/// Tappable field that looks like an input (dates, pickers).
class BtPickerField extends StatelessWidget {
  const BtPickerField({
    super.key,
    required this.text,
    this.icon = Icons.calendar_today_outlined,
    this.onTap,
    this.error = false,
  });

  final String text;
  final IconData icon;
  final VoidCallback? onTap;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        height: 48.h,
        padding: REdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: error ? red : borderSubtle),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18.w, color: greyText),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(text,
                  style: TS.bodyMedium, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

enum BtBannerKind { warn, ok, info, error }

class BtBanner extends StatelessWidget {
  const BtBanner(
      {super.key,
      required this.text,
      this.kind = BtBannerKind.info,
      this.title});
  final String text;
  final String? title;
  final BtBannerKind kind;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, IconData icon, Color ic) = switch (kind) {
      BtBannerKind.warn => (
          btWarnBg,
          const Color(0xFFF7D9B0),
          Icons.warning_rounded,
          btWarnIcon
        ),
      BtBannerKind.ok => (
          btOkBg,
          const Color(0xFFBFE6CC),
          Icons.check_circle_rounded,
          green
        ),
      BtBannerKind.error => (
          const Color(0xFFFDECEC),
          const Color(0xFFF5C2C2),
          Icons.error_rounded,
          red
        ),
      BtBannerKind.info => (btMutedBg, btMutedBg, Icons.info_rounded, greyText),
    };
    return Container(
      width: double.infinity,
      padding: REdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18.w, color: ic),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(title!, style: TS.labelLarge),
                  SizedBox(height: 2.h),
                ],
                Text(text,
                    style:
                        TS.bodySmall.copyWith(color: neutral70, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Label on the left, value on the right.
class BtKeyValue extends StatelessWidget {
  const BtKeyValue(
    this.label,
    this.value, {
    super.key,
    this.sub,
    this.bold = false,
    this.valueColor,
    this.onTap,
    this.padding,
  });

  final String label;
  final String value;
  final String? sub;
  final bool bold;
  final Color? valueColor;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: padding ?? REdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: bold || sub != null
                      ? TS.titleSmall
                      : TS.bodyMedium.copyWith(color: greyText),
                ),
                if (sub != null) ...[
                  SizedBox(height: 2.h),
                  Text(sub!, style: TS.bodySmallMuted),
                ],
              ],
            ),
          ),
          SizedBox(width: 12.w),
          ConstrainedBox(
            // Long values (e.g. Tugas) wrap; short ones leave the label room.
            constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.5),
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: (bold ? TS.titleMedium : TS.titleSmall)
                  .copyWith(color: valueColor ?? appTextColor),
            ),
          ),
          if (onTap != null) ...[
            SizedBox(width: 8.w),
            Icon(Icons.chevron_right_rounded, size: 20.w, color: darkGrey),
          ],
        ],
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

class BtAvatar extends StatelessWidget {
  const BtAvatar(this.initials, {super.key, this.size = 36});
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size.w,
      height: size.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: btMutedBg,
        shape: BoxShape.circle,
        border: Border.all(color: borderSubtle),
      ),
      child: Text(initials, style: TS.labelMedium.copyWith(color: primary2)),
    );
  }
}

class BtCheckRow extends StatelessWidget {
  const BtCheckRow({super.key, required this.flag, this.trailing, this.extra});
  final TripFlag flag;
  final Widget? trailing;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final ok = flag.severity == FlagSeverity.ok;
    return Padding(
      padding: REdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.warning_rounded,
            size: 20.w,
            color: ok ? green : btWarnIcon,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(flag.title, style: TS.labelLarge),
                SizedBox(height: 3.h),
                Text(flag.message, style: TS.bodySmallMuted),
                if (extra != null) extra!,
              ],
            ),
          ),
          if (flag.statusLabel != null) ...[
            SizedBox(width: 8.w),
            Text(
              flag.statusLabel!,
              style: TS.labelMedium.copyWith(color: ok ? green : btWarn),
            ),
          ],
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class BtEmpty extends StatelessWidget {
  const BtEmpty(
      {super.key,
      required this.title,
      required this.message,
      this.icon = Icons.event_note_rounded});
  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return BtCard(
      padding: REdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          Container(
            width: 52.w,
            height: 52.w,
            decoration:
                const BoxDecoration(color: btMutedBg, shape: BoxShape.circle),
            child: Icon(icon, color: primary2, size: 24.w),
          ),
          SizedBox(height: 14.h),
          Text(title, style: TS.titleSmall, textAlign: TextAlign.center),
          SizedBox(height: 6.h),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TS.bodySmallMuted.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}

class BtError extends StatelessWidget {
  const BtError({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: REdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 40.w, color: darkGrey),
            SizedBox(height: 12.h),
            Text('Gagal memuat', style: TS.titleSmall),
            SizedBox(height: 6.h),
            Text(message,
                textAlign: TextAlign.center,
                style: TS.bodySmall.copyWith(color: greyText)),
            SizedBox(height: 16.h),
            SizedBox(
                width: 160.w,
                child: BtButton(
                    text: 'Coba lagi',
                    onPressed: onRetry,
                    style: BtButtonStyle.outline)),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet frame with a grab handle.
Future<T?> showBtSheet<T>(BuildContext context, {required Widget child}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: REdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                      color: borderSubtle,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              SizedBox(height: 16.h),
              child,
            ],
          ),
        ),
      ),
    ),
  );
}

/// Drawn map placeholder: streets, blocks, a river, the planned route dashed
/// and the driven route solid. Replaced by Google Maps once the backend
/// returns polylines.
class BtMap extends StatelessWidget {
  const BtMap({
    super.key,
    this.height,
    this.driven = 1,
    this.showPlanned = false,
    this.showCurrent = false,
    this.seed = 1,
    this.radius = 0,
  });

  final double? height;

  /// 0..1 share of the route already driven.
  final double driven;
  final bool showPlanned;
  final bool showCurrent;
  final int seed;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height ?? double.infinity,
        width: double.infinity,
        child: CustomPaint(
          painter: _MapPainter(
              driven: driven,
              planned: showPlanned,
              current: showCurrent,
              seed: seed),
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(
      {required this.driven,
      required this.planned,
      required this.current,
      required this.seed});
  final double driven;
  final bool planned;
  final bool current;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFEDEEE8));

    final rnd = math.Random(seed);
    final block = Paint()..color = const Color(0xFFDCDDD6);
    final park = Paint()..color = const Color(0xFFD5E6CF);
    for (var i = 0; i < 26; i++) {
      final bw = 24.0 + rnd.nextDouble() * 50;
      final bh = 18.0 + rnd.nextDouble() * 40;
      final r =
          Rect.fromLTWH(rnd.nextDouble() * w, rnd.nextDouble() * h, bw, bh);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)),
          i % 9 == 0 ? park : block);
    }

    final river = Paint()
      ..color = const Color(0xFFCFE0EE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    final rp = Path()
      ..moveTo(0, h * 0.86)
      ..quadraticBezierTo(w * 0.4, h * 0.78, w * 0.7, h * 0.9)
      ..quadraticBezierTo(w * 0.85, h * 0.96, w, h * 0.92);
    canvas.drawPath(rp, river);

    final road = Paint()
      ..color = white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    canvas.drawLine(Offset(0, h * 0.18), Offset(w, h * 0.26), road);
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.62)
        ..quadraticBezierTo(w * 0.5, h * 0.5, w, h * 0.58),
      road,
    );
    canvas.drawLine(
        Offset(w * 0.22, 0), Offset(w * 0.25, h), road..strokeWidth = 7);
    canvas.drawLine(Offset(w * 0.7, 0), Offset(w * 0.68, h), road);

    final start = Offset(w * 0.1, h * 0.84);
    final end = Offset(w * 0.88, h * 0.14);
    final route = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(w * 0.3, h * 0.55, w * 0.45, h * 0.32, w * 0.62, h * 0.2)
      ..quadraticBezierTo(w * 0.75, h * 0.1, end.dx, end.dy);

    if (planned) {
      final dash = Paint()
        ..color = const Color(0xFF9A9DB0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      final pp = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(w * 0.55, h * 0.15, end.dx, end.dy);
      for (final m in pp.computeMetrics()) {
        for (double d = 0; d < m.length; d += 10) {
          canvas.drawPath(m.extractPath(d, d + 5), dash);
        }
      }
    }

    final metric = route.computeMetrics().first;
    final drivenPath =
        metric.extractPath(0, metric.length * driven.clamp(0, 1));
    canvas.drawPath(
      drivenPath,
      Paint()
        ..color = primary2
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(start, 6, Paint()..color = white);
    canvas.drawCircle(start, 4.5, Paint()..color = green);

    if (current) {
      final pos = metric
          .getTangentForOffset(metric.length * driven.clamp(0, 1))!
          .position;
      canvas.drawCircle(pos, 20, Paint()..color = secondary);
      canvas.drawCircle(
          pos,
          9,
          Paint()
            ..color = white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
    } else {
      canvas.drawCircle(end, 6, Paint()..color = white);
      canvas.drawCircle(end, 4.5, Paint()..color = red);
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) =>
      old.driven != driven || old.planned != planned || old.current != current;
}

/// Press and hold to confirm (ending a drive must not happen by accident).
class BtHoldButton extends StatefulWidget {
  const BtHoldButton(
      {super.key,
      required this.text,
      required this.onConfirmed,
      this.icon = Icons.block_rounded});
  final String text;
  final IconData icon;
  final VoidCallback onConfirmed;

  @override
  State<BtHoldButton> createState() => _BtHoldButtonState();
}

class _BtHoldButtonState extends State<BtHoldButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        HapticFeedback.heavyImpact();
        widget.onConfirmed();
        _c.reset();
      }
    });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _release() {
    if (!mounted) return;
    _c.reverse();
  }

  @override
  Widget build(BuildContext context) {
    // The dev build wraps the whole app in the HTTP inspector's
    // GestureDetector(onLongPress). A bare Listener doesn't enter the gesture
    // arena, so that ancestor long-press would win after 500 ms and open the
    // inspector. The eager recognizer claims every pointer that lands on the
    // button, which rejects the ancestor's long-press; the Listener still
    // drives the hold animation.
    return RawGestureDetector(
      gestures: <Type, GestureRecognizerFactory>{
        EagerGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
          () => EagerGestureRecognizer(),
          (_) {},
        ),
      },
      child: Listener(
        onPointerDown: (_) {
          HapticFeedback.selectionClick();
          _c.forward();
        },
        // Confirming usually swaps this button out (e.g. for a spinner) while
        // the finger is still down; the pointer-up still reaches this
        // Listener after dispose, so ignore it then.
        onPointerUp: (_) => _release(),
        onPointerCancel: (_) => _release(),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Container(
            height: 52.h,
            decoration: BoxDecoration(
                color: red, borderRadius: BorderRadius.circular(12.r)),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                FractionallySizedBox(
                  widthFactor: _c.value,
                  child: Container(color: const Color(0xFF9F1B1B)),
                ),
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(widget.icon, color: white, size: 20.w),
                      SizedBox(width: 8.w),
                      Text(widget.text,
                          style: TS.labelLarge.copyWith(color: white)),
                    ],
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

/// Distance vs. route-check limit bar.
class BtLimitBar extends StatelessWidget {
  const BtLimitBar(
      {super.key,
      required this.value,
      required this.limit,
      this.estimate,
      this.height = 8});
  final double value;
  final double limit;
  final double? estimate;
  final double height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final scale = math.max(value, limit);
      final within = math.min(value, limit) / scale;
      final over = value > limit ? (value - limit) / scale : 0.0;
      return SizedBox(
        height: height.h + 6.h,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Container(
              height: height.h,
              decoration: BoxDecoration(
                  color: btMutedBg, borderRadius: BorderRadius.circular(4.r)),
            ),
            Row(
              children: [
                Container(
                  width: c.maxWidth * within,
                  height: height.h,
                  decoration: BoxDecoration(
                      color: primary2,
                      borderRadius:
                          BorderRadius.horizontal(left: Radius.circular(4.r))),
                ),
                if (over > 0)
                  Container(
                    width: math.max(c.maxWidth * over, 4),
                    height: height.h,
                    decoration: BoxDecoration(
                      color: urgentColor,
                      borderRadius:
                          BorderRadius.horizontal(right: Radius.circular(4.r)),
                    ),
                  ),
              ],
            ),
            if (estimate != null)
              Positioned(
                left: c.maxWidth * (estimate! / scale) - 1,
                child:
                    Container(width: 2, height: height.h + 6.h, color: primary),
              ),
          ],
        ),
      );
    });
  }
}

class BtDivider extends StatelessWidget {
  const BtDivider({super.key, this.vertical = 12});
  final double vertical;

  @override
  Widget build(BuildContext context) => Padding(
      padding: REdgeInsets.symmetric(vertical: vertical),
      child: const Divider(height: 1, color: borderSubtle));
}

/// Formats digits as 1.280.000 while typing.
class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final text = BtFormat.number(int.parse(digits));
    return TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

int parseRupiah(String s) =>
    int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
