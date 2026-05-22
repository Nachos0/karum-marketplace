import 'package:flutter/material.dart';
import '../theme.dart';

enum StepperSize { sm, md, lg }

class QtyStepper extends StatelessWidget {
  final int qty;
  final ValueChanged<int> onChange;
  final StepperSize size;

  const QtyStepper({
    super.key,
    required this.qty,
    required this.onChange,
    this.size = StepperSize.sm,
  });

  @override
  Widget build(BuildContext context) {
    final h = size == StepperSize.sm ? 30.0
        : size == StepperSize.md ? 40.0 : 46.0;
    final btn = size == StepperSize.sm ? 26.0
        : size == StepperSize.md ? 34.0 : 40.0;
    final fs = size == StepperSize.sm ? 13.0
        : size == StepperSize.md ? 15.0 : 17.0;
    final w = size == StepperSize.sm ? 90.0
        : size == StepperSize.md ? 118.0 : 138.0;

    return Container(
      height: h,
      width: w,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppTheme.brand,
        borderRadius: BorderRadius.circular(h / 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _StepBtn(
            icon: Icons.remove,
            size: btn,
            onTap: () => onChange((qty - 1).clamp(0, 999)),
          ),
          Text(
            arnFormat(qty),
            style: AppTheme.mono(
              fontSize: fs,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          _StepBtn(
            icon: Icons.add,
            size: btn,
            onTap: () => onChange(qty + 1),
          ),
        ],
      ),
    );
  }
}

class _StepBtn extends StatefulWidget {
  final IconData icon;
  final double size;
  final VoidCallback onTap;

  const _StepBtn({required this.icon, required this.size, required this.onTap});

  @override
  State<_StepBtn> createState() => _StepBtnState();
}

class _StepBtnState extends State<_StepBtn> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedOpacity(
        opacity: _pressed ? 0.7 : 1.0,
        duration: const Duration(milliseconds: 80),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(_pressed ? 0.28 : 0.18),
            shape: BoxShape.circle,
          ),
          child: Icon(widget.icon, color: Colors.white, size: 14),
        ),
      ),
    );
  }
}
