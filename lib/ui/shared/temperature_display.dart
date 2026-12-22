import 'package:material_ui/material_ui.dart';

import '../../core/design/app_typography.dart';
import '../../core/utils/temperature.dart';

/// Big temperature readout: `32` + raised `°C`. Scales down instead of
/// overflowing on narrow screens or large text settings.
class TemperatureDisplay extends StatelessWidget {
  const TemperatureDisplay({
    super.key,
    required this.celsius,
    required this.unit,
    required this.color,
    this.valueStyle,
    this.unitStyle,
  });

  final double celsius;
  final TemperatureUnit unit;
  final Color color;
  final TextStyle? valueStyle;
  final TextStyle? unitStyle;

  @override
  Widget build(BuildContext context) {
    final valueTheme = valueStyle ?? AppTypography.temperature;
    final unitTheme = unitStyle ?? AppTypography.temperatureUnit;
    final size = valueTheme.fontSize ?? 66;
    final value = roundedTemperature(celsius, unit);
    final suffix = unit.symbol;
    return Semantics(
      label: formatTemp(celsius, unit),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              maxLines: 1,
              style: valueTheme.copyWith(color: color),
            ),
            Padding(
              padding: EdgeInsets.only(top: size * 0.14, left: 2),
              child: Text(
                suffix,
                maxLines: 1,
                style: unitTheme.copyWith(color: color.withValues(alpha: 0.84)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small inline temperature used inside lists: `32°`.
class InlineTemperature extends StatelessWidget {
  const InlineTemperature({
    super.key,
    required this.celsius,
    required this.unit,
    this.style,
  });

  final double celsius;
  final TemperatureUnit unit;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(
      formatTempValue(celsius, unit),
      style: style ?? AppTypography.cardValue,
      maxLines: 1,
    );
  }
}
