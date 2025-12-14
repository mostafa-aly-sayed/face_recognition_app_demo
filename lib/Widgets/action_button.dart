import 'package:flutter/material.dart';

class ActionButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback? onPressed;

  const ActionButton({
    Key? key,
    required this.text,
    required this.icon,
    this.onPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = onPressed == null;

    final Color bg = isDisabled ? Colors.grey.shade300 : Colors.black;
    final Color fg = isDisabled ? Colors.grey.shade500 : Colors.white;
    final Color border = isDisabled ? Colors.grey.shade300 : Colors.black;

    return SizedBox(
      width: 280,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 22, color: fg),
        label: Text(
          text,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
            color: fg,
          ),
        ),
        style: ElevatedButton.styleFrom(
          elevation: isDisabled ? 0 : 5,
          shadowColor: Colors.black.withOpacity(0.18),
          backgroundColor: bg,
          foregroundColor: fg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: border, width: 1),
          ),
        ),
      ),
    );
  }
}
