import 'dart:math';
import 'memory_dialog.dart';
import '../../../core/storage/habit_store.dart';
import '../viewmodel/memory_controller.dart';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

const _bg = Color(0xFFF6FAF9);
const _primary = Color(0xFF00C78B);
const _ink = Color(0xFF17302A);

class _Node {
  _Node(this.label, this.pos, {this.habitId, this.note});
  final Memory? note;
  final String label;
  final int? habitId;
  bool get isCenter => habitId != null;
  Offset pos; // relative to the middle of the screen
  Offset vel = Offset.zero;
}

class HabitGraphPage extends StatefulWidget {
  const HabitGraphPage({super.key, required this.store});
  final HabitStore store;

  @override
  State<HabitGraphPage> createState() => _HabitGraphPageState();
}

class _HabitGraphPageState extends State<HabitGraphPage>
    with SingleTickerProviderStateMixin {
  final List<_Node> _nodes = [];
  final List<(int, int)> _links = [];
  final _frame = ValueNotifier(0);
  final _camera = TransformationController(
    Matrix4.translationValues(-600, -600, 0),
  );
  late final Ticker _ticker;
  _Node? _dragged;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) => _step());
    _load();
  }

  late final controller = MemoryController(widget.store);
  bool loading = true;
  bool failed = false;

  Future<void> _load() async {
    try {
      await controller.load();
      if (!mounted) return;
      final habits = controller.habits;
      var i = 0;
      for (final entry in habits.entries) {
        final center = habits.length == 1
            ? Offset.zero
            : Offset.fromDirection(i * 2.4, 80 * sqrt(++i));
        final hub = _Node(entry.value, center, habitId: entry.key);
        _nodes.add(hub);
        for (final text in controller.memories(entry.key)) {
          _insert(text, hub);
        }
      }
      for (final text in controller.memories(null)) {
        _insert(text, null);
      }
      setState(() => loading = false);
      _ticker.start();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void _insert(Memory text, _Node? hub) {
    if (hub != null) _links.add((_nodes.indexOf(hub), _nodes.length));
    final origin = hub?.pos ?? Offset.zero;
    final radius = hub != null ? 90.0 : (_nodes.isEmpty ? 0.0 : 120.0);
    _nodes.add(
      _Node(
        text.label,
        origin + Offset.fromDirection(_nodes.length * 2.4, radius),
        note: text,
      ),
    );
  }

  List<_Node> get _visibleNodes {
    if (_filter == 'independent') {
      return _nodes.where((node) => !node.isCenter).toList();
    }
    if (_filter == 'habits') {
      final linkedNodes = <int>{
        for (final (i, j) in _links)
          if (j < _nodes.length && i < _nodes.length) ...[i, j],
      };
      return _nodes
          .where((node) => linkedNodes.contains(_nodes.indexOf(node)))
          .toList();
    }
    return _nodes;
  }

  List<(int, int)> _visibleLinks(List<_Node> visible) {
    return [
      for (final (i, j) in _links)
        if (i < _nodes.length &&
            j < _nodes.length &&
            visible.contains(_nodes[i]) &&
            visible.contains(_nodes[j]))
          (visible.indexOf(_nodes[i]), visible.indexOf(_nodes[j])),
    ];
  }

  Future<void> _showFilterSheet() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Show in memory map'),
              subtitle: Text('Choose which nodes are visible'),
            ),
            for (final option in const [
              ('all', 'All memories and habits', Icons.hub_outlined),
              ('habits', 'Habits with memories', Icons.track_changes_outlined),
              (
                'independent',
                'Independent memories only',
                Icons.circle_outlined,
              ),
            ])
              RadioListTile<String>(
                value: option.$1,
                groupValue: _filter,
                title: Text(option.$2),
                secondary: Icon(option.$3),
                onChanged: (value) => Navigator.pop(context, value),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected != null && mounted) setState(() => _filter = selected);
  }

  Future<void> _add([_Node? hub]) async {
    final note = await showDialog<Memory>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MemoryDialog(
        title: hub == null
            ? 'Add reflective memory'
            : 'Add a memory about ${hub.label}',
        save: (note) => controller.add(note, hub?.habitId),
      ),
    );
    if (mounted && note != null) setState(() => _insert(note, hub));
  }

  // Simple force simulation: nodes repel, links act as springs.
  void _step() {
    if (_nodes.length < 2 && _dragged == null) return;
    for (final a in _nodes) {
      var force = Offset.zero; // no pull to the middle
      for (final b in _nodes) {
        if (a == b) continue;
        final d = a.pos - b.pos;
        if (d.distance > 110) continue; // only push apart when close
        final dist = max(d.distance, 20.0);
        force += d / dist * (2000 / (dist * dist));
      }
      a.vel = (a.vel + force) * 0.72;
    }
    for (final (i, j) in _links) {
      final a = _nodes[i], b = _nodes[j];
      final d = b.pos - a.pos;
      if (d.distance == 0) continue;
      final pull = d / d.distance * ((d.distance - 130) * 0.008);
      a.vel += pull;
      b.vel -= pull;
    }
    for (final node in _nodes) {
      if (node == _dragged) {
        node.vel = Offset.zero; // no stored energy on release
        continue;
      }
      final speed = node.vel.distance;
      if (speed > 12) node.vel *= 12 / speed; // cap sudden jumps
      node.pos += node.vel;
    }
    _frame.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _camera.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Memory map'),
        backgroundColor: _bg,
        actions: [
          IconButton(
            tooltip: 'Filter memory map',
            onPressed: loading ? null : _showFilterSheet,
            icon: const Icon(Icons.filter_list_rounded),
          ),
        ],
      ),
      floatingActionButton: loading
          ? null
          : FloatingActionButton(
              tooltip: 'Add reflective memory',
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              onPressed: () => _add(),
              child: const Icon(Icons.add),
            ),
      body: failed
          ? Center(
              child: TextButton(
                onPressed: () {
                  setState(() => failed = false);
                  _load();
                },
                child: const Text('Could not load memories. Retry'),
              ),
            )
          : loading
          ? const Center(child: CircularProgressIndicator())
          : _visibleNodes.isEmpty
          ? const Center(child: Text('No memories match this filter.'))
          : LayoutBuilder(
              builder: (context, box) {
                final canvasSize = box.biggest + const Offset(1200, 1200);
                final middle = canvasSize.center(Offset.zero);
                final visible = _visibleNodes;
                return InteractiveViewer(
                  transformationController: _camera,
                  constrained: false,
                  minScale: 0.5,
                  maxScale: 3,
                  boundaryMargin: const EdgeInsets.all(300),
                  child: SizedBox.fromSize(
                    size: canvasSize,
                    child: ValueListenableBuilder(
                      valueListenable: _frame,
                      builder: (context, _, __) => Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _LinkPainter(
                                visible,
                                _visibleLinks(visible),
                                middle,
                              ),
                            ),
                          ),
                          for (final node in visible) _buildNode(node, middle),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildNode(_Node node, Offset middle) {
    final size = node.isCenter ? 34.0 : 16.0;
    final p = middle + node.pos;
    return Positioned(
      left: p.dx - 60,
      top: p.dy - 24,
      width: 120,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => node.isCenter
            ? _add(node)
            : showDialog<void>(
                context: context,
                builder: (_) =>
                    MemoryDialog(title: node.label, note: node.note),
              ),
        onPanStart: (_) => _dragged = node,
        onPanUpdate: (d) => node.pos += d.delta,
        onPanEnd: (_) => _dragged = null,
        onPanCancel: () => _dragged = null,
        child: Column(
          children: [
            SizedBox(
              height: 48, // comfortable touch target
              child: Center(
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: node.isCenter ? _primary : const Color(0xFF9BB0AA),
                    boxShadow: node.isCenter
                        ? [
                            const BoxShadow(
                              color: Color(0x6600C78B),
                              blurRadius: 18,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (node.note?.voice != null)
                  const Icon(Icons.mic, size: 16, color: _ink),
                Flexible(
                  child: Text(
                    node.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _ink,
                      fontSize: node.isCenter ? 16 : 12,
                      fontWeight: node.isCenter
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkPainter extends CustomPainter {
  _LinkPainter(this.nodes, this.links, this.middle);
  final List<_Node> nodes;
  final List<(int, int)> links;
  final Offset middle;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _ink.withAlpha(40)
      ..strokeWidth = 1.2;
    for (final (i, j) in links) {
      canvas.drawLine(middle + nodes[i].pos, middle + nodes[j].pos, paint);
    }
  }

  @override
  bool shouldRepaint(_LinkPainter oldDelegate) => true;
}
