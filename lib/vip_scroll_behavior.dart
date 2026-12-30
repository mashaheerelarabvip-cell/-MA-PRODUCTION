import 'package:flutter/material.dart';

/// Visible gold scroll thumb on the physical right, including RTL touch devices.
/// Scope to vertically scrollable views and let Flutter manage its own controller.
class VipScrollBehavior extends MaterialScrollBehavior {
  const VipScrollBehavior();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    if (axisDirectionToAxis(details.direction) != Axis.vertical ||
        details.controller == null ||
        details.physics is NeverScrollableScrollPhysics) {
      return child;
    }
    return RawScrollbar(
      controller: details.controller,
      thumbVisibility: true,
      interactive: true,
      scrollbarOrientation: ScrollbarOrientation.right,
      thumbColor: const Color(0xffe5c477),
      trackVisibility: true,
      trackColor: const Color(0x332f2024),
      thickness: 7,
      radius: const Radius.circular(5),
      child: child,
    );
  }
}
