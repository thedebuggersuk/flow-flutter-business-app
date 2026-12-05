import 'dart:async';

import 'package:flutter/widgets.dart';

import '../motion/motion.dart';

typedef DiffItemBuilder<T> = Widget Function(
  BuildContext context,
  T item,
  Animation<double> animation,
  bool removing,
);

/// A column that animates the difference between successive item lists.
///
/// Unlike [AnimatedList], callers never issue insert/remove commands: they
/// simply rebuild with a new list. Items whose keys disappear collapse out of
/// place; new keys grow in. When both happen together (a booking replaced by
/// an open slot) insertions wait for the collapse to get underway, which
/// makes the change read as one continuous motion.
class AnimatedDiffColumn<T> extends StatefulWidget {
  const AnimatedDiffColumn({
    super.key,
    required this.items,
    required this.keyOf,
    required this.itemBuilder,
    this.insertDuration = Motion.slow,
    this.removeDuration = const Duration(milliseconds: 460),
    this.staggerInsertAfterRemove = const Duration(milliseconds: 260),
  });

  final List<T> items;
  final Object Function(T item) keyOf;
  final DiffItemBuilder<T> itemBuilder;
  final Duration insertDuration;
  final Duration removeDuration;
  final Duration staggerInsertAfterRemove;

  @override
  State<AnimatedDiffColumn<T>> createState() => _AnimatedDiffColumnState<T>();
}

class _Entry<T> {
  _Entry(this.key, this.item, this.controller);
  final Object key;
  T item;
  final AnimationController controller;
  bool removing = false;
  Timer? delay;
}

class _AnimatedDiffColumnState<T> extends State<AnimatedDiffColumn<T>>
    with TickerProviderStateMixin {
  final List<_Entry<T>> _entries = [];

  @override
  void initState() {
    super.initState();
    for (final item in widget.items) {
      _entries.add(_make(item)..controller.value = 1);
    }
  }

  _Entry<T> _make(T item) => _Entry(
    widget.keyOf(item),
    item,
    AnimationController(
      vsync: this,
      duration: widget.insertDuration,
      reverseDuration: widget.removeDuration,
    ),
  );

  @override
  void didUpdateWidget(AnimatedDiffColumn<T> old) {
    super.didUpdateWidget(old);
    final incoming = {for (final i in widget.items) widget.keyOf(i): i};
    final existing = {for (final e in _entries) e.key: e};

    // 1. Start collapsing anything that is no longer present.
    var anyRemoval = false;
    for (final e in _entries) {
      if (!incoming.containsKey(e.key) && !e.removing) {
        e.removing = true;
        anyRemoval = true;
        e.delay?.cancel();
        e.controller.reverse().whenComplete(() {
          if (!mounted || !e.removing) return;
          setState(() => _entries.remove(e));
          e.controller.dispose();
        });
      }
    }

    // 2. Build the new order, reusing live entries and creating new ones.
    final next = <_Entry<T>>[];
    for (final item in widget.items) {
      final key = widget.keyOf(item);
      final entry = existing[key];
      if (entry != null) {
        entry.item = item;
        if (entry.removing) {
          entry.removing = false;
          entry.controller.forward();
        }
        next.add(entry);
      } else {
        final fresh = _make(item);
        final wait = anyRemoval
            ? widget.staggerInsertAfterRemove
            : Duration.zero;
        if (wait == Duration.zero) {
          fresh.controller.forward();
        } else {
          fresh.delay = Timer(wait, () {
            if (mounted) fresh.controller.forward();
          });
        }
        next.add(fresh);
      }
    }

    // 3. Keep collapsing entries next to the neighbour they followed.
    for (var i = 0; i < _entries.length; i++) {
      final e = _entries[i];
      if (!e.removing) continue;
      var insertAt = 0;
      for (var j = i - 1; j >= 0; j--) {
        final idx = next.indexOf(_entries[j]);
        if (idx >= 0) {
          insertAt = idx + 1;
          break;
        }
      }
      next.insert(insertAt, e);
    }

    _entries
      ..clear()
      ..addAll(next);
  }

  @override
  void dispose() {
    for (final e in _entries) {
      e.delay?.cancel();
      e.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in _entries)
          KeyedSubtree(
            key: ValueKey(e.key),
            child: _AnimatedEntry(
              animation: e.controller,
              child: widget.itemBuilder(
                context,
                e.item,
                e.controller,
                e.removing,
              ),
            ),
          ),
      ],
    );
  }
}

class _AnimatedEntry extends StatelessWidget {
  const _AnimatedEntry({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = CurvedAnimation(
      parent: animation,
      curve: Motion.emphasised,
      reverseCurve: Curves.easeInOutCubic,
    );
    final fade = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.35, 1, curve: Curves.easeOut),
      reverseCurve: const Interval(0.4, 1, curve: Curves.easeIn),
    );
    return SizeTransition(
      sizeFactor: size,
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: fade,
        child: ScaleTransition(
          scale: Tween(begin: 0.94, end: 1.0).animate(size),
          child: child,
        ),
      ),
    );
  }
}
