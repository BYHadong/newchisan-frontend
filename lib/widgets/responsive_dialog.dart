import 'package:flutter/material.dart';

class ResponsiveAlertDialog extends StatelessWidget {
  const ResponsiveAlertDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.maxContentWidth = 520.0,
  });

  final Widget title;
  final Widget content;
  final List<Widget> actions;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isCompact = size.width < 600;
    final horizontalInset = isCompact ? 16.0 : 32.0;
    final contentHorizontalPadding = isCompact ? 18.0 : 24.0;
    final targetWidth =
        (size.width - horizontalInset * 2 - contentHorizontalPadding * 2)
            .clamp(220.0, maxContentWidth);

    return AlertDialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: horizontalInset,
        vertical: isCompact ? 16 : 24,
      ),
      titlePadding: EdgeInsets.fromLTRB(
        contentHorizontalPadding,
        isCompact ? 18 : 22,
        contentHorizontalPadding,
        0,
      ),
      contentPadding: EdgeInsets.fromLTRB(
        contentHorizontalPadding,
        14,
        contentHorizontalPadding,
        16,
      ),
      actionsPadding: EdgeInsets.fromLTRB(
        contentHorizontalPadding,
        0,
        contentHorizontalPadding,
        isCompact ? 14 : 18,
      ),
      title: DefaultTextStyle.merge(
        style: TextStyle(
          fontSize: isCompact ? 18 : 20,
          fontWeight: FontWeight.w700,
        ),
        child: title,
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: size.height * 0.78),
        child: SizedBox(
          width: targetWidth,
          child: SingleChildScrollView(child: content),
        ),
      ),
      actions: actions,
    );
  }
}

class ResponsiveChipGroup extends StatelessWidget {
  const ResponsiveChipGroup({
    super.key,
    required this.chips,
    this.spacing = 8.0,
    this.runSpacing = 8.0,
  });

  final List<Widget> chips;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 600;
    if (!isCompact) {
      return Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < chips.length; i++) ...[
                if (i > 0) SizedBox(width: spacing),
                chips[i],
              ],
            ],
          ),
        ),
      );
    }
    return Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      children: chips,
    );
  }
}
