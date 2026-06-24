import 'package:flutter/material.dart';

class WinOverlay extends StatelessWidget {
  final VoidCallback onReplay;
  final VoidCallback onHome;

  const WinOverlay({super.key, required this.onReplay, required this.onHome});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.6),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 36),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 20)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('You Won!', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Color(0xFF9C6FD6))),
              const SizedBox(height: 8),
              Row(mainAxisSize: MainAxisSize.min, children: List.generate(5, (_) => const Icon(Icons.star, color: Color(0xFFFFD740), size: 32))),
              const SizedBox(height: 28),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _WinBtn(label: 'Replay', icon: Icons.replay, color: const Color(0xFF9C6FD6), onTap: onReplay),
                  const SizedBox(width: 20),
                  _WinBtn(label: 'Home', icon: Icons.home, color: const Color(0xFF4CAF50), onTap: onHome),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WinBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _WinBtn({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
