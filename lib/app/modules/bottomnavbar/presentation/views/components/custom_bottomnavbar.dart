import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

/// Flat white tab bar with a hairline top border.
class CustomButtomBar extends StatelessWidget {
  const CustomButtomBar({
    super.key,
    required this.listBottomNav,
  });

  final List<Widget> listBottomNav;

  /// Bar height without the bottom safe-area inset; pages pad by this.
  static double get height => 76.h;

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.of(context).viewPadding.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: white,
        border: Border(top: BorderSide(color: borderSubtle)),
      ),
      padding: EdgeInsets.fromLTRB(
        16.w,
        10.h,
        16.w,
        safeBottom > 0 ? safeBottom : 22.h,
      ),
      child: Row(children: listBottomNav),
    );
  }
}

class IconTab extends StatelessWidget {
  const IconTab({
    super.key,
    this.name,
    required this.icon,
    required this.isSelected,
    this.onTap,
  });
  final Function()? onTap;
  final String? name;
  final String icon;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? primary : darkGrey;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!isSelected) {
          HapticFeedback.selectionClick();
        }
        if (onTap != null) onTap!();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            icon,
            width: 24.r,
            height: 24.r,
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          ),
          if (name != null) ...[
            4.verticalSpace,
            Text(name!, style: TS.labelSmall.copyWith(color: color)),
          ],
        ],
      ),
    );
  }
}
