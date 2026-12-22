import 'package:flutter/widgets.dart';

import '../../core/design/app_typography.dart';
import 'tone.dart';

/// Section heading used inside cards and above lists.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.color,
    this.fontSize,
  });

  final String title;
  final Widget? trailing;
  final Color? color;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final tone = ToneScope.of(context);
    final style = AppTypography.sectionTitle.copyWith(
      color: color ?? tone.foreground,
      fontSize: fontSize,
    );
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ?trailing,
      ],
    );
  }
}
