import 'package:flutter/material.dart';

class AutoScrollMarqueeText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final double velocityPixelsPerSecond;
  final Duration pauseDuration;
  final TextAlign textAlign;

  const AutoScrollMarqueeText({
    super.key,
    required this.text,
    required this.style,
    this.velocityPixelsPerSecond = 28.0,
    this.pauseDuration = const Duration(milliseconds: 1100),
    this.textAlign = TextAlign.start,
  });

  @override
  State<AutoScrollMarqueeText> createState() => _AutoScrollMarqueeTextState();
}

class _AutoScrollMarqueeTextState extends State<AutoScrollMarqueeText> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoopRunning = false;
  int _generation = 0;

  @override
  void didUpdateWidget(covariant AutoScrollMarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.style != widget.style) {
      _generation++;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      _scheduleScrollCheck();
    }
  }

  @override
  void initState() {
    super.initState();
    _scheduleScrollCheck();
  }

  void _scheduleScrollCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _runInfiniteLoop(_generation);
    });
  }

  Future<void> _runInfiniteLoop(int currentGen) async {
    if (_isLoopRunning && currentGen == _generation) return;
    _isLoopRunning = true;

    while (mounted && currentGen == _generation) {
      if (!_scrollController.hasClients) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        continue;
      }

      final maxExtent = _scrollController.position.maxScrollExtent;
      if (maxExtent <= 1.5) {
        _isLoopRunning = false;
        return;
      }

      await Future<void>.delayed(widget.pauseDuration);
      if (!mounted || currentGen != _generation || !_scrollController.hasClients) {
        break;
      }

      final currentMax = _scrollController.position.maxScrollExtent;
      if (currentMax <= 1.5) {
        _isLoopRunning = false;
        return;
      }

      final durationMs =
          ((currentMax / widget.velocityPixelsPerSecond) * 1000).round().clamp(
                900,
                18000,
              );

      await _scrollController.animateTo(
        currentMax,
        duration: Duration(milliseconds: durationMs),
        curve: Curves.linear,
      );

      if (!mounted || currentGen != _generation || !_scrollController.hasClients) {
        break;
      }

      await Future<void>.delayed(widget.pauseDuration);
      if (!mounted || currentGen != _generation || !_scrollController.hasClients) {
        break;
      }

      await _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }

    _isLoopRunning = false;
  }

  @override
  void dispose() {
    _generation++;
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textPainter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: double.infinity);

        final exceedsWidth =
            constraints.hasBoundedWidth && textPainter.width > constraints.maxWidth + 1.0;

        if (!exceedsWidth) {
          return Text(
            widget.text,
            style: widget.style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: widget.textAlign,
          );
        }

        if (!_isLoopRunning) {
          _scheduleScrollCheck();
        }

        return SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              widget.text,
              style: widget.style,
              maxLines: 1,
            ),
          ),
        );
      },
    );
  }
}

class AutoScrollMarqueeWidget extends StatefulWidget {
  final Widget child;
  final Object? contentKey;
  final double velocityPixelsPerSecond;
  final Duration pauseDuration;

  const AutoScrollMarqueeWidget({
    super.key,
    required this.child,
    this.contentKey,
    this.velocityPixelsPerSecond = 28.0,
    this.pauseDuration = const Duration(milliseconds: 1100),
  });

  @override
  State<AutoScrollMarqueeWidget> createState() =>
      _AutoScrollMarqueeWidgetState();
}

class _AutoScrollMarqueeWidgetState extends State<AutoScrollMarqueeWidget> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoopRunning = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _scheduleScrollCheck();
  }

  @override
  void didUpdateWidget(covariant AutoScrollMarqueeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contentKey != widget.contentKey) {
      _generation++;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      _scheduleScrollCheck();
    }
  }

  void _scheduleScrollCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _runInfiniteLoop(_generation);
    });
  }

  Future<void> _runInfiniteLoop(int currentGen) async {
    if (_isLoopRunning && currentGen == _generation) return;
    _isLoopRunning = true;

    while (mounted && currentGen == _generation) {
      if (!_scrollController.hasClients) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        continue;
      }

      final maxExtent = _scrollController.position.maxScrollExtent;
      if (maxExtent <= 1.5) {
        _isLoopRunning = false;
        return;
      }

      await Future<void>.delayed(widget.pauseDuration);
      if (!mounted || currentGen != _generation || !_scrollController.hasClients) {
        break;
      }

      final currentMax = _scrollController.position.maxScrollExtent;
      if (currentMax <= 1.5) {
        _isLoopRunning = false;
        return;
      }

      final durationMs =
          ((currentMax / widget.velocityPixelsPerSecond) * 1000).round().clamp(
                900,
                22000,
              );

      await _scrollController.animateTo(
        currentMax,
        duration: Duration(milliseconds: durationMs),
        curve: Curves.linear,
      );

      if (!mounted || currentGen != _generation || !_scrollController.hasClients) {
        break;
      }

      await Future<void>.delayed(widget.pauseDuration);
      if (!mounted || currentGen != _generation || !_scrollController.hasClients) {
        break;
      }

      await _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }

    _isLoopRunning = false;
  }

  @override
  void dispose() {
    _generation++;
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: widget.child,
      ),
    );
  }
}
