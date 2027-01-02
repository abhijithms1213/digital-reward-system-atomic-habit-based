import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../../lottie/model/habit_models.dart';

class RewardChoice extends StatefulWidget {
  const RewardChoice({
    super.key,
    required this.category,
    required this.selected,
    required this.onSelected,
  });
  final Categories category;
  final bool selected;
  final VoidCallback onSelected;
  @override
  State<RewardChoice> createState() => _RewardChoiceState();
}

class _RewardChoiceState extends State<RewardChoice>
    with SingleTickerProviderStateMixin {
  late final animation = AnimationController(vsync: this);
  bool holding = false;
  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  void stop() {
    if (!holding) return;
    setState(() => holding = false);
    animation.stop();
    animation.value = 0;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Reward ${widget.category.modeName}',
    selected: widget.selected,
    button: true,
    child: Listener(
      onPointerUp: (_) => stop(),
      onPointerCancel: (_) => stop(),
      child: GestureDetector(
        onTap: widget.onSelected,
        onLongPressStart: (_) {
          setState(() => holding = true);
          if (animation.duration != null) animation.repeat();
        },
        onLongPressEnd: (_) => stop(),
        onLongPressCancel: stop,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: widget.selected ? const Color(0xffecf9f1) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.selected
                  ? const Color(0xff00b96b)
                  : const Color(0xffdfe7e2),
              width: widget.selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Lottie.asset(
                  widget.category.lottieResource,
                  controller: animation,
                  onLoaded: (composition) {
                    animation.duration = composition.duration;
                    if (holding) animation.repeat();
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                holding ? 'Previewing…' : widget.category.label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Icon(
                widget.selected
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                size: 18,
                color: widget.selected
                    ? const Color(0xff00b96b)
                    : Colors.black26,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
