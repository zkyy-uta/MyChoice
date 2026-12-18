import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import 'guided_tour_controller.dart';
import 'guided_tour_target.dart';

/// Hosts the tour overlay above the real Navigator so the tour can highlight
/// real UI elements on every page without creating a separate page or route.
class GuidedTourHost extends StatelessWidget {
  const GuidedTourHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    GuidedTourController? controller;
    try {
      controller = context.watch<GuidedTourController>();
    } catch (_) {
      controller = null;
    }
    final active = controller?.showOverlay ?? false;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (active) GuidedTourTargetRegistry.notifyScroll();
        return false;
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (active && controller != null)
            _GuidedTourOverlay(controller: controller),
        ],
      ),
    );
  }
}

class _GuidedTourOverlay extends StatefulWidget {
  const _GuidedTourOverlay({required this.controller});

  final GuidedTourController controller;

  @override
  State<_GuidedTourOverlay> createState() => _GuidedTourOverlayState();
}

class _GuidedTourOverlayState extends State<_GuidedTourOverlay> {
  Rect? _targetRect;
  int _measureAttempts = 0;
  int _scrollAttempts = 0;
  int _lastIndex = -1;

  @override
  void initState() {
    super.initState();
    _lastIndex = widget.controller.currentIndex;
    GuidedTourTargetRegistry.revision.addListener(_onTargetsChanged);
    GuidedTourTargetRegistry.scrollRevision.addListener(_onPageScrolled);
    _scheduleMeasure();
  }

  @override
  void dispose() {
    GuidedTourTargetRegistry.revision.removeListener(_onTargetsChanged);
    GuidedTourTargetRegistry.scrollRevision.removeListener(_onPageScrolled);
    super.dispose();
  }

  void _onPageScrolled() {
    if (!mounted) return;
    _scheduleMeasure(allowScroll: false);
  }

  void _onTargetsChanged() {
    if (!mounted) return;
    _measureAttempts = 0;
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant _GuidedTourOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Both widgets share the same controller, so oldWidget.controller already
    // has the new index. Track the step we measured instead.
    final index = widget.controller.currentIndex;
    if (_lastIndex != index) {
      _lastIndex = index;
      _scrollAttempts = 0;
      _measureAttempts = 0;
      _targetRect = null;
      _scheduleMeasure();
    }
  }

  void _scheduleMeasure({bool allowScroll = true}) {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _measure(allowScroll: allowScroll),
    );
  }

  void _scheduleRetry({bool allowScroll = true}) {
    if (_measureAttempts >= 40) return;
    _measureAttempts++;
    _scheduleMeasure(allowScroll: allowScroll);
    WidgetsBinding.instance.scheduleFrame();
  }

  void _measure({bool allowScroll = true}) {
    if (!mounted || !widget.controller.isActive) return;
    final id = widget.controller.currentStep.targetKey;
    final targetContext = id == null
        ? null
        : GuidedTourTargetRegistry.contextFor(id);
    if (targetContext == null) {
      // The target page may still be pushing or animating. Keep measuring for
      // a short number of frames until the element is mounted.
      if (id != null) _scheduleRetry(allowScroll: allowScroll);
      return;
    }
    final renderObject = targetContext.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize) {
      _scheduleRetry(allowScroll: allowScroll);
      return;
    }
    final offset = renderObject.localToGlobal(Offset.zero);
    final rect = offset & renderObject.size;
    final overlayBox = context.findRenderObject();
    final screen = overlayBox is RenderBox && overlayBox.hasSize
        ? overlayBox.size
        : MediaQuery.of(context).size;
    // The highlighted element is below or above the visible area (for example
    // the Make a Decision button at the bottom of a long form). Scroll it into
    // view so the user can see and tap the real element.
    final offscreen =
        rect.height <= 0 ||
        rect.bottom <= 40 ||
        rect.top < 0 ||
        rect.top > screen.height - 120;
    if (allowScroll && offscreen && _scrollAttempts < 3) {
      _scrollAttempts++;
      final scrollable = Scrollable.maybeOf(targetContext);
      if (scrollable == null) {
        _finishMeasure(rect);
        return;
      }
      scrollable
          .position
          .ensureVisible(renderObject, alignment: 0.3)
          .then((_) {
            if (!mounted) return;
            _measureAttempts = 0;
            _scheduleMeasure();
          });
      return;
    }
    _finishMeasure(rect);
  }

  void _finishMeasure(Rect rect) {
    if (!mounted) return;
    if (rect != _targetRect) {
      setState(() => _targetRect = rect);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          _buildOverlay(context, constraints.biggest),
    );
  }

  Widget _buildOverlay(BuildContext context, Size screen) {
    final controller = widget.controller;
    final step = controller.currentStep;
    final padding = 10.0;

    Rect? hole;
    final rect = _targetRect;
    if (rect != null && rect.width > 0 && rect.height > 0) {
      final left = (rect.left - padding).clamp(0.0, screen.width);
      final top = (rect.top - padding).clamp(0.0, screen.height);
      final right = (rect.right + padding).clamp(0.0, screen.width);
      final bottom = (rect.bottom + padding).clamp(0.0, screen.height);
      if (right - left > 4 && bottom - top > 4) {
        hole = Rect.fromLTRB(left, top, right, bottom);
      }
    }

    const dim = Color(0x99000000);
    final card = _TourCard(
      controller: controller,
      step: step,
      index: controller.currentIndex,
      total: controller.stepCount,
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          if (hole == null)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: Container(color: dim),
              ),
            )
          else ...[
            // Dim everything outside the highlighted element. The hole itself
            // is not covered, so the real widget stays interactive.
            Positioned(
              left: 0,
              top: 0,
              right: 0,
              height: hole.top,
              child: _DimBlock(),
            ),
            Positioned(
              left: 0,
              top: hole.bottom,
              right: 0,
              bottom: 0,
              child: _DimBlock(),
            ),
            Positioned(
              left: 0,
              top: hole.top,
              width: hole.left,
              height: hole.height,
              child: _DimBlock(),
            ),
            Positioned(
              left: hole.right,
              top: hole.top,
              right: 0,
              height: hole.height,
              child: _DimBlock(),
            ),
            Positioned(
              left: hole.left,
              top: hole.top,
              width: hole.width,
              height: hole.height,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primary88,
                      width: 3,
                    ),
                  ),
                ),
              ),
            ),
          ],
          _positionedCard(card, hole, screen),
        ],
      ),
    );
  }

  Widget _positionedCard(Widget card, Rect? hole, Size screen) {
    const margin = 16.0;
    const estimatedHeight = 260.0;
    if (hole == null) {
      return Positioned(
        left: margin,
        right: margin,
        top: 0,
        bottom: 0,
        child: Center(child: card),
      );
    }
    final spaceBelow = screen.height - hole.bottom - margin;
    final spaceAbove = hole.top - margin;
    if (spaceBelow >= estimatedHeight) {
      return Positioned(
        left: margin,
        right: margin,
        top: (hole.bottom + 14).clamp(0.0, screen.height - 120),
        child: card,
      );
    }
    if (spaceAbove >= estimatedHeight) {
      return Positioned(
        left: margin,
        right: margin,
        bottom: (screen.height - hole.top + 14).clamp(
          0.0,
          screen.height - 120,
        ),
        child: card,
      );
    }
    // The highlighted section can be tall on small screens. In that case keep
    // the card centered and scrollable so its buttons never go off-screen.
    return Positioned.fill(
      child: Padding(
        padding: const EdgeInsets.all(margin),
        child: Center(
          child: SingleChildScrollView(child: card),
        ),
      ),
    );
  }
}

class _DimBlock extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: const ColoredBox(color: Color(0x99000000)),
    );
  }
}

class _TourCard extends StatelessWidget {
  const _TourCard({
    required this.controller,
    required this.step,
    required this.index,
    required this.total,
  });

  final GuidedTourController controller;
  final GuidedTourStep step;
  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    final isIntro = index == 0;
    final isLast = index == total - 1;
    final canGoPrevious = index > 0 && index < 8;
    final nextEnabled = !step.requiresAction;

    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.primary20,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isIntro
                      ? Icons.waving_hand_rounded
                      : isLast
                      ? Icons.celebration_rounded
                      : Icons.lightbulb_rounded,
                  color: AppColors.primaryDark,
                  size: 18,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  step.title,
                  style: AppTypography.sectionInnerTitle.copyWith(
                    color: AppColors.textPurple,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              Text(
                '${index + 1}/$total',
                style: AppTypography.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            step.description,
            style: AppTypography.small.copyWith(
              color: AppColors.textPrimary,
              height: 1.45,
            ),
          ),
          if (step.actionHint != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.primary20,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                step.actionHint!,
                style: AppTypography.small.copyWith(
                  color: AppColors.textPurple,
                  fontSize: 11,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              TextButton(
                key: const Key('tour-skip'),
                onPressed: controller.skip,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  isIntro || isLast ? 'Skip' : 'Skip Tour',
                  style: AppTypography.smallSemibold.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (canGoPrevious)
                OutlinedButton(
                  key: const Key('tour-previous'),
                  onPressed: controller.previous,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    side: const BorderSide(color: AppColors.primary88),
                  ),
                  child: Text(
                    'Previous',
                    style: AppTypography.smallSemibold.copyWith(
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ElevatedButton(
                key: const Key('tour-next'),
                onPressed: nextEnabled
                    ? (isLast ? controller.finish : controller.next)
                    : null,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  backgroundColor: AppColors.primaryDark,
                ),
                child: Text(
                  isIntro
                      ? 'Start'
                      : isLast
                      ? 'Finish'
                      : step.requiresAction
                      ? 'Waiting'
                      : 'Next',
                  style: AppTypography.smallSemibold.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
