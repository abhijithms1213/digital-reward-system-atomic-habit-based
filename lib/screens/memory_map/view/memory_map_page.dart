import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/storage/habit_store.dart';
import '../viewmodel/memory_controller.dart';
import 'memory_dialog.dart';

const _bg = Color(0xFFF6FAF9);
const _primary = Color(0xFF00C78B);
const _ink = Color(0xFF17302A);

class _Node {
  _Node(this.label, this.pos, {this.habitId, this.note});
  final Memory? note;
  final String label;
  final int? habitId;
  bool get isCenter => habitId != null;
  Offset pos; // relative to the middle of the canvas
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
  static const _canvas = Size(6000, 6000);

  final List<_Node> _nodes = [];
  final List<(int, int)> _links = [];
  final _frame = ValueNotifier(0);
  final _camera = TransformationController();
  late final controller = MemoryController(widget.store);
  late final Ticker _ticker;
  Size _viewport = Size.zero;
  _Node? _dragged;
  String _filter = 'all';
  bool _separate = false;
  bool loading = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) => _step());
    _load();
  }

  Future<void> _load() async {
    try {
      await controller.load();
      if (!mounted) return;
      _nodes.clear();
      _links.clear();
      final habits = controller.habits;
      var i = 0;
      for (final entry in habits.entries) {
        final center = habits.length == 1
            ? Offset.zero
            : Offset.fromDirection(i * 2.4, 80 * sqrt(++i));
        final hub = _Node(entry.value, center, habitId: entry.key);
        _nodes.add(hub);
        for (final memory in controller.memories(entry.key)) {
          _insert(memory, hub);
        }
      }
      for (final memory in controller.memories(null)) {
        _insert(memory, null);
      }
      setState(() => loading = false);
      _ticker.start();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void _insert(Memory memory, _Node? hub) {
    if (hub != null) _links.add((_nodes.indexOf(hub), _nodes.length));
    final origin = hub?.pos ?? Offset.zero;
    final radius = hub != null ? 90.0 : 120.0;
    _nodes.add(
      _Node(
        memory.label,
        origin + Offset.fromDirection(_nodes.length * 2.4, radius),
        note: memory,
      ),
    );
  }

  bool _isLinked(_Node node) {
    final index = _nodes.indexOf(node);
    return _links.any((l) => l.$1 == index || l.$2 == index);
  }

  List<_Node> get _visibleNodes {
    if (_filter == 'independent') {
      return _nodes.where((n) => !n.isCenter && !_isLinked(n)).toList();
    }
    if (_filter == 'empty') {
      return _nodes.where((n) => n.isCenter && !_isLinked(n)).toList();
    }
    if (_filter == 'habits') {
      return _nodes.where(_isLinked).toList();
    }
    return _nodes;
  }

  List<(int, int)> _visibleLinks(List<_Node> visible) {
    return [
      for (final (i, j) in _links)
        if (visible.contains(_nodes[i]) && visible.contains(_nodes[j]))
          (visible.indexOf(_nodes[i]), visible.indexOf(_nodes[j])),
    ];
  }

  // Separate block per habit, independent memories together in a grid.
  void _arrange() {
    const gap = 420.0;
    final visible = _visibleNodes;
    final hubs = visible.where((n) => n.isCenter).toList();
    final loose = visible.where((n) => !n.isCenter && !_isLinked(n)).toList();
    final columns = hubs.length > 2 ? 2 : 1;
    final rows = (hubs.length / columns).ceil();

    for (var h = 0; h < hubs.length; h++) {
      final hub = hubs[h];
      hub.pos = Offset((h % columns) * gap, (h ~/ columns) * gap);
      hub.vel = Offset.zero;
      final index = _nodes.indexOf(hub);
      final children = [
        for (final (i, j) in _links)
          if (i == index) _nodes[j],
      ];
      for (var c = 0; c < children.length; c++) {
        final angle = 2 * pi * c / children.length - pi / 2;
        children[c].pos = hub.pos + Offset.fromDirection(angle, 130);
        children[c].vel = Offset.zero;
      }
    }

    final left = (columns - 1) * gap / 2 - 130;
    for (var k = 0; k < loose.length; k++) {
      loose[k].pos = Offset(left + (k % 3) * 130, rows * gap + (k ~/ 3) * 120);
      loose[k].vel = Offset.zero;
    }
  }

  // Same positions and camera as when the page first opens.
  void _resetLayout() {
    final hubCount = _nodes.where((n) => n.isCenter).length;
    var h = 0;
    for (var i = 0; i < _nodes.length; i++) {
      final node = _nodes[i];
      node.vel = Offset.zero;
      if (node.isCenter) {
        node.pos = hubCount == 1
            ? Offset.zero
            : Offset.fromDirection(h * 2.4, 80 * sqrt(h + 1));
        h++;
        continue;
      }
      final parents = _links.where((l) => l.$2 == i);
      node.pos = parents.isEmpty
          ? Offset.fromDirection(i * 2.4, 120)
          : _nodes[parents.first.$1].pos + Offset.fromDirection(i * 2.4, 90);
    }
    _homeCamera();
  }

  void _homeCamera() {
    final start = _viewport.center(Offset.zero) - _canvas.center(Offset.zero);
    _camera.value = Matrix4.translationValues(start.dx, start.dy, 0);
  }

  void _fitAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
  }

  // Zoom and pan so every visible node is on screen.
  void _fit() {
    if (!mounted) return;
    final visible = _visibleNodes;
    if (visible.isEmpty || _viewport.isEmpty) return;
    var bounds = Rect.fromCircle(center: visible.first.pos, radius: 70);
    for (final node in visible) {
      bounds = bounds.expandToInclude(
        Rect.fromCircle(center: node.pos, radius: 70),
      );
    }
    final scale = min(
      _viewport.width / bounds.width,
      _viewport.height / bounds.height,
    ).clamp(0.2, 1.0).toDouble();
    final target = _canvas.center(Offset.zero) + bounds.center;
    final shift = _viewport.center(Offset.zero) - target * scale;
    _camera.value = Matrix4(
      scale,
      0,
      0,
      0, //
      0,
      scale,
      0,
      0,
      0,
      0,
      scale,
      0,
      shift.dx,
      shift.dy,
      0,
      1,
    );
  }

  Future<void> _showFilterSheet() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text('Show in memory map'),
                subtitle: Text('Choose which nodes are visible'),
              ),
              for (final option in const [
                ('all', 'All memories and habits', Icons.hub_outlined),
                (
                  'habits',
                  'Habits with memories',
                  Icons.track_changes_outlined,
                ),
                (
                  'empty',
                  'Habits without memories',
                  Icons.radio_button_unchecked_rounded,
                ),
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
              const Divider(),
              StatefulBuilder(
                builder: (context, setSheet) => CheckboxListTile(
                  value: _separate,
                  title: const Text('Separate each habit'),
                  secondary: const Icon(Icons.grid_view_rounded),
                  onChanged: (value) {
                    _apply(_filter, value ?? false);
                    setSheet(() {});
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    _apply(selected, _separate);
  }

  void _apply(String filter, bool separate) {
    final wasSeparate = _separate;
    setState(() {
      _filter = filter;
      _separate = separate;
      if (separate) {
        _arrange();
      } else if (wasSeparate) {
        _resetLayout();
      }
    });
    if (separate) _fitAfterFrame();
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
    if (!mounted || note == null) return;
    setState(() {
      _insert(note, hub);
      if (_separate) _arrange();
    });
    if (_separate) _fitAfterFrame();
  }

  // Simple force simulation: close nodes repel, links act as springs.
  void _step() {
    // The separated layout stays still, apart from what you drag.
    if (_separate) {
      _frame.value++;
      return;
    }
    final nodes = _visibleNodes;
    if (nodes.length < 2 && _dragged == null) return;
    for (final a in nodes) {
      var force = Offset.zero; // no pull to the middle
      for (final b in nodes) {
        if (a == b) continue;
        final d = a.pos - b.pos;
        if (d.distance > 110) continue;
        final dist = max(d.distance, 20.0);
        force += d / dist * (2000 / (dist * dist));
      }
      a.vel = (a.vel + force) * 0.72;
    }
    for (final (i, j) in _visibleLinks(nodes)) {
      final a = nodes[i], b = nodes[j];
      final d = b.pos - a.pos;
      if (d.distance == 0) continue;
      final pull = d / d.distance * ((d.distance - 130) * 0.008);
      a.vel += pull;
      b.vel -= pull;
    }
    for (final node in nodes) {
      if (node == _dragged) {
        node.vel = Offset.zero; // no stored energy on release
        continue;
      }
      final speed = node.vel.distance;
      if (speed > 12) node.vel *= 12 / speed;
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
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (failed) {
      return Center(
        child: TextButton(
          onPressed: () {
            setState(() => failed = false);
            _load();
          },
          child: const Text('Could not load memories. Retry'),
        ),
      );
    }
    if (loading) return const Center(child: CircularProgressIndicator());
    final visible = _visibleNodes;
    if (visible.isEmpty) {
      return const Center(child: Text('No memories match this filter.'));
    }
    return LayoutBuilder(
      builder: (context, box) {
        final middle = _canvas.center(Offset.zero);
        final first = _viewport.isEmpty;
        _viewport = box.biggest;
        if (first) _homeCamera(); // start at the middle of the canvas
        return InteractiveViewer(
          transformationController: _camera,
          constrained: false,
          minScale: 0.2,
          maxScale: 3,
          boundaryMargin: const EdgeInsets.all(300),
          child: SizedBox.fromSize(
            size: _canvas,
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
                        ? const [
                            BoxShadow(color: Color(0x6600C78B), blurRadius: 18),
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
