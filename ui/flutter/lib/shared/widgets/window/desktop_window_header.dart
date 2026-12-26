import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart' show Colors;
import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

import '../../../core/window/app_window_bootstrap.dart';
import '../../../core/window/app_window_chrome.dart';
import '../../theme/app_design_tokens.dart';
import '../../theme/app_palette.dart';

class DesktopWindowHeader extends StatelessWidget {
  const DesktopWindowHeader({super.key, this.title, this.maximizable = true});

  final String? title;
  final bool maximizable;

  @override
  Widget build(BuildContext context) {
    if (!AppWindowChrome.usesCustomChrome && title == null) {
      return const SizedBox.shrink();
    }

    final caption = title == null
        ? const SizedBox.expand()
        : Padding(
            padding: EdgeInsetsDirectional.only(
              start: defaultTargetPlatform == TargetPlatform.macOS
                  ? AppDesignTokens.railWidth
                  : AppDesignTokens.space12,
              end: AppDesignTokens.space8,
            ),
            child: Row(
              children: [
                Image.asset('assets/icon/icon_512.png', width: 16, height: 16, excludeFromSemantics: true),
                const SizedBox(width: AppDesignTokens.space8),
                Expanded(
                  child: Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppPalette.of(context).textPrimary,
                      fontSize: AppDesignTokens.desktopMenuFontSize,
                    ),
                  ),
                ),
              ],
            ),
          );
    return SizedBox(
      height: AppDesignTokens.windowHeaderHeight,
      child: Row(
        children: [
          Expanded(
            child: maximizable
                ? DragToMoveArea(window: AppWindowBootstrap.window, child: caption)
                : GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onPanStart: (_) => AppWindowBootstrap.window.startDragging(),
                    child: caption,
                  ),
          ),
          if (AppWindowChrome.usesCustomChrome) WindowCaptionControls(maximizable: maximizable),
        ],
      ),
    );
  }
}

class WindowCaptionControls extends StatefulWidget {
  const WindowCaptionControls({super.key, this.maximizable = true});

  final bool maximizable;

  @override
  State<WindowCaptionControls> createState() => _WindowCaptionControlsState();
}

class _WindowCaptionControlsState extends State<WindowCaptionControls> {
  static const double _captionGlyphSize = 20;
  final _window = AppWindowBootstrap.window;
  ListenerId? _listener;
  bool _isMaximized = false;

  @override
  void initState() {
    super.initState();
    if (!widget.maximizable) return;
    _isMaximized = _window.isMaximized;
    _listener = _window.addListener((event) {
      if (event.windowId != _window.id || !mounted) return;
      if (event is WindowMaximizedEvent || event is WindowRestoredEvent) {
        setState(() => _isMaximized = _window.isMaximized);
      }
    });
  }

  @override
  void dispose() {
    if (_listener != null) _window.removeListener(_listener!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!AppWindowChrome.usesCustomChrome) {
      return const SizedBox.shrink();
    }

    final palette = AppPalette.of(context);
    final textColor = palette.textSecondary;
    final isLinux = defaultTargetPlatform == TargetPlatform.linux;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        _CaptionControlButton(
          icon: const _MinimizeGlyph(),
          foreground: textColor,
          size: isLinux ? 28 : 30,
          radius: isLinux ? 999 : 4,
          background: isLinux ? const Color(0x0DFFFFFF) : Colors.transparent,
          hoverBackground: isLinux ? const Color(0x1AE95420) : palette.captionButtonHover,
          hoverForeground: textColor,
          onPressed: _window.minimize,
        ),
        SizedBox(width: isLinux ? 8 : 4),
        _CaptionControlButton(
          icon: _isMaximized ? const _RestoreGlyph() : const _MaximizeGlyph(),
          foreground: textColor,
          size: isLinux ? 28 : 30,
          radius: isLinux ? 999 : 4,
          background: isLinux ? const Color(0x0DFFFFFF) : Colors.transparent,
          hoverBackground: isLinux ? const Color(0x1AE95420) : palette.captionButtonHover,
          hoverForeground: textColor,
          onPressed: !widget.maximizable ? null : (_isMaximized ? _window.unmaximize : _window.maximize),
        ),
        SizedBox(width: isLinux ? 8 : 4),
        _CaptionControlButton(
          icon: const _CloseGlyph(),
          foreground: isLinux ? const Color(0xFFE95420) : textColor,
          background: isLinux ? const Color(0x33E95420) : Colors.transparent,
          size: isLinux ? 28 : 30,
          radius: isLinux ? 999 : 4,
          hoverBackground: isLinux ? const Color(0xFFE95420) : const Color(0xFFE81123),
          hoverForeground: const Color(0xFFFFFFFF),
          onPressed: _window.close,
        ),
      ],
    );
  }
}

class _CaptionControlButton extends StatefulWidget {
  const _CaptionControlButton({
    required this.icon,
    required this.foreground,
    required this.onPressed,
    required this.size,
    required this.radius,
    required this.background,
    this.hoverBackground,
    this.hoverForeground,
  });

  final Widget icon;
  final Color foreground;
  final VoidCallback? onPressed;
  final double size;
  final double radius;
  final Color background;
  final Color? hoverBackground;
  final Color? hoverForeground;

  @override
  State<_CaptionControlButton> createState() => _CaptionControlButtonState();
}

class _CaptionControlButtonState extends State<_CaptionControlButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = widget.onPressed != null;
    final hovered = enabled && _hovered;
    final background = hovered ? (widget.hoverBackground ?? palette.captionButtonHover) : widget.background;
    final foreground = !enabled
        ? palette.textMuted
        : (hovered ? widget.hoverForeground ?? widget.foreground : widget.foreground);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: Container(
          width: widget.size,
          height: widget.size,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(widget.radius)),
          child: IconTheme(
            data: IconThemeData(color: foreground),
            child: Center(child: widget.icon),
          ),
        ),
      ),
    );
  }
}

class _MinimizeGlyph extends StatelessWidget {
  const _MinimizeGlyph();

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? Colors.white;
    final size = _WindowCaptionControlsState._captionGlyphSize;
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Container(
          width: size * 0.72,
          height: size <= 12 ? 1.2 : 1.6,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
        ),
      ),
    );
  }
}

class _MaximizeGlyph extends StatelessWidget {
  const _MaximizeGlyph();

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? Colors.white;
    final size = _WindowCaptionControlsState._captionGlyphSize;
    final boxSize = size * 0.62;
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Container(
          width: boxSize,
          height: boxSize,
          decoration: BoxDecoration(
            border: Border.all(color: color, width: size <= 12 ? 0.9 : 0.95),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ),
    );
  }
}

class _RestoreGlyph extends StatelessWidget {
  const _RestoreGlyph();

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? Colors.white;
    final size = _WindowCaptionControlsState._captionGlyphSize;
    final boxSize = size * 0.56;
    final topBoxLeft = size * 0.40;
    final topBoxTop = size * 0.16;
    final bottomBoxLeft = size * 0.16;
    final bottomBoxTop = size * 0.40;
    final borderWidth = size <= 12 ? 1.0 : 1.15;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned(
            left: topBoxLeft,
            top: topBoxTop,
            child: Container(
              width: boxSize,
              height: boxSize,
              decoration: BoxDecoration(
                border: Border.all(color: color, width: borderWidth),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
          Positioned(
            left: bottomBoxLeft,
            top: bottomBoxTop,
            child: Container(
              width: boxSize,
              height: boxSize,
              decoration: BoxDecoration(
                color: Colors.transparent,
                border: Border.all(color: color, width: borderWidth),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CloseGlyph extends StatelessWidget {
  const _CloseGlyph();

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? Colors.white;
    return SizedBox(
      width: _WindowCaptionControlsState._captionGlyphSize,
      height: _WindowCaptionControlsState._captionGlyphSize,
      child: CustomPaint(painter: _CrossPainter(color)),
    );
  }
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width <= 12 ? 1.2 : 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.28, size.height * 0.28),
      Offset(size.width * 0.72, size.height * 0.72),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.72, size.height * 0.28),
      Offset(size.width * 0.28, size.height * 0.72),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CrossPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
