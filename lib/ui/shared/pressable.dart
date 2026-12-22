import 'package:flutter/widgets.dart';

import '../../core/design/app_motion.dart';

/// Tap wrapper with a subtle press scale and accessible semantics.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.semanticLabel,
    this.semanticValue,
    this.pressedScale = 0.96,
    this.enabled = true,
    this.excludeChildSemantics = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final String? semanticValue;
  final double pressedScale;
  final bool enabled;
  final bool excludeChildSemantics;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final active =
        widget.enabled && (widget.onTap != null || widget.onLongPress != null);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      enabled: active,
      label: widget.semanticLabel,
      value: widget.semanticValue,
      excludeSemantics:
          widget.semanticLabel != null && widget.excludeChildSemantics,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: active ? widget.onTap : null,
        onLongPress: active ? widget.onLongPress : null,
        onTapDown: active ? (_) => _setPressed(true) : null,
        onTapUp: active ? (_) => _setPressed(false) : null,
        onTapCancel: active ? () => _setPressed(false) : null,
        child: AnimatedScale(
          scale: _pressed && !reduceMotion ? widget.pressedScale : 1.0,
          duration: AppMotion.micro,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
