import 'package:flutter/widgets.dart';

/// Registry for the real UI elements highlighted by the guided tour.
///
/// A page can appear more than once in the navigation stack (for example an
/// old Dashboard below a new one). A GlobalKey would fail in that case, so the
/// overlay looks up the most recently mounted target instead.
class GuidedTourTargetRegistry {
  GuidedTourTargetRegistry._();

  static final Map<String, Set<BuildContext>> _contexts = {};
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static final ValueNotifier<int> scrollRevision = ValueNotifier<int>(0);

  static void register(String id, BuildContext context) {
    final set = _contexts.putIfAbsent(id, () => <BuildContext>{});
    if (set.add(context)) revision.value++;
  }

  /// Ask the overlay to measure again, for example when a target grows after
  /// its options or criteria finish loading.
  static void notifyLayoutChanged() {
    revision.value++;
  }

  /// Ask the overlay to update the highlight while the page scrolls.
  static void notifyScroll() {
    scrollRevision.value++;
  }

  static void unregister(String id, BuildContext context) {
    final set = _contexts[id];
    if (set != null && set.remove(context)) revision.value++;
  }

  /// Returns the newest mounted context for [id], or null when the target is
  /// not on screen.
  static BuildContext? contextFor(String id) {
    final set = _contexts[id];
    if (set == null || set.isEmpty) return null;
    BuildContext? result;
    for (final context in set) {
      if (context.mounted) result = context;
    }
    return result;
  }
}

/// Marks a widget as a guided tour target. The widget itself is unchanged.
class GuidedTourTarget extends StatefulWidget {
  const GuidedTourTarget({super.key, required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  State<GuidedTourTarget> createState() => _GuidedTourTargetState();
}

class _GuidedTourTargetState extends State<GuidedTourTarget> {
  @override
  void initState() {
    super.initState();
    GuidedTourTargetRegistry.register(widget.id, context);
  }

  @override
  void didUpdateWidget(covariant GuidedTourTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      GuidedTourTargetRegistry.unregister(oldWidget.id, context);
      GuidedTourTargetRegistry.register(widget.id, context);
    }
  }

  @override
  void dispose() {
    GuidedTourTargetRegistry.unregister(widget.id, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<SizeChangedLayoutNotification>(
      onNotification: (_) {
        GuidedTourTargetRegistry.notifyLayoutChanged();
        return true;
      },
      child: SizeChangedLayoutNotifier(child: widget.child),
    );
  }
}
