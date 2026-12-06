import 'package:flutter/material.dart';

/// One-time reveal when a section enters the owning scroll viewport.
class RevealOnScroll extends StatefulWidget {
  const RevealOnScroll({
    super.key,
    required this.controller,
    this.child,
    this.builder,
    this.duration = const Duration(milliseconds: 450),
    this.delay = Duration.zero,
  }) : assert(child != null || builder != null);

  final ScrollController controller;
  final Widget? child;
  final Widget Function(BuildContext context, bool visible)? builder;
  final Duration duration;
  final Duration delay;

  @override
  State<RevealOnScroll> createState() => _RevealOnScrollState();
}

class _RevealOnScrollState extends State<RevealOnScroll> {
  final _key = GlobalKey();
  bool _visible = false;
  bool _checkScheduled = false;
  bool _revealScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_scheduleVisibilityCheck);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  @override
  void didUpdateWidget(covariant RevealOnScroll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_scheduleVisibilityCheck);
    widget.controller.addListener(_scheduleVisibilityCheck);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  void _scheduleVisibilityCheck() {
    if (_checkScheduled || !mounted) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      _checkVisibility();
    });
  }

  void _checkVisibility() {
    if (!mounted || _visible || _revealScheduled) return;
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      setState(() => _visible = true);
      return;
    }
    final render = _key.currentContext?.findRenderObject();
    if (render is! RenderBox || !render.hasSize) return;
    final top = render.localToGlobal(Offset.zero).dy;
    final bottom = top + render.size.height;
    final height = MediaQuery.sizeOf(context).height;
    if (bottom > 72 && top < height - 32) {
      _revealScheduled = true;
      Future<void>.delayed(widget.delay, () {
        if (mounted) setState(() => _visible = true);
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_scheduleVisibilityCheck);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    key: _key,
    opacity: _visible ? 1 : 0,
    duration: (MediaQuery.maybeOf(context)?.disableAnimations ?? false)
        ? Duration.zero
        : widget.duration,
    curve: Curves.easeOutCubic,
    child: AnimatedSlide(
      offset: _visible ? Offset.zero : const Offset(0, .045),
      duration: (MediaQuery.maybeOf(context)?.disableAnimations ?? false)
          ? Duration.zero
          : widget.duration,
      curve: Curves.easeOutCubic,
      child: widget.builder?.call(context, _visible) ?? widget.child!,
    ),
  );
}
