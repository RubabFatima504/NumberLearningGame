import 'dart:math';
import 'package:flutter/material.dart';
import '../../shared/audio_manager.dart';
import '../../shared/tts_manager.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/pause_overlay.dart';
import '../widgets/win_overlay.dart';
import '../widgets/progress_stars.dart';

const _numberWords = [
  'One', 'Two', 'Three', 'Four', 'Five',
  'Six', 'Seven', 'Eight', 'Nine', 'Ten'
];

enum _Phase { loading, showWord, showChoices, correct, complete }

class MatchNumbersScreen extends StatefulWidget {
  const MatchNumbersScreen({super.key});

  @override
  State<MatchNumbersScreen> createState() => _MatchNumbersScreenState();
}

class _MatchNumbersScreenState extends State<MatchNumbersScreen>
    with TickerProviderStateMixin {
  final _audio = AudioManager();
  final _tts = TtsManager();
  final _rng = Random();

  _Phase _phase = _Phase.loading;
  double _loadProgress = 0;
  int _questionIndex = 0;
  int _correctNumber = 1;
  List<int> _choices = [];
  bool _isPaused = false;
  bool _showConfetti = false;
  bool _showHand = true;
  bool _isDragging = false;

  // Keys for each choice to get their positions for the win animation
  final List<GlobalKey> _choiceKeys = List.generate(3, (_) => GlobalKey());

  late AnimationController _loadCtrl;
  late AnimationController _celebrateCtrl;
  late Animation<double> _celebrateScale;
  late AnimationController _handCtrl;
  late Animation<Offset> _handSlide;

  final List<int> _order = List.generate(10, (i) => i + 1)..shuffle();

  @override
  void initState() {
    super.initState();

    _celebrateCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _celebrateScale = Tween(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _celebrateCtrl, curve: Curves.elasticOut));

    // Hand slides from left-center toward right to hint dragging
    _handCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _handSlide = Tween(begin: Offset.zero, end: const Offset(40, 0)).animate(
        CurvedAnimation(parent: _handCtrl, curve: Curves.easeInOut));

    _loadCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
      ..addListener(() => setState(() => _loadProgress = _loadCtrl.value))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _startQuestion();
      });

    _loadCtrl.forward();
  }

  @override
  void dispose() {
    _loadCtrl.dispose();
    _celebrateCtrl.dispose();
    _handCtrl.dispose();
    super.dispose();
  }

  void _startQuestion() {
    if (_questionIndex >= 10) {
      setState(() => _phase = _Phase.complete);
      return;
    }
    _correctNumber = _order[_questionIndex];
    _buildChoices();
    setState(() {
      _phase = _Phase.showWord;
      _showConfetti = false;
      _showHand = true;
      _isDragging = false;
    });
    _tts.speak(_numberWords[_correctNumber - 1]);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (!mounted || _phase != _Phase.showWord) return;
      setState(() => _phase = _Phase.showChoices);
    });
  }

  void _buildChoices() {
    final wrong = List.generate(10, (i) => i + 1)
        .where((n) => n != _correctNumber)
        .toList()
      ..shuffle(_rng);
    _choices = [_correctNumber, wrong[0], wrong[1]]..shuffle(_rng);
  }

  Future<void> _onCorrectDrop() async {
    if (_phase != _Phase.showChoices) return;
    setState(() {
      _phase = _Phase.correct;
      _showHand = false;
    });
    _celebrateCtrl.reset();
    _celebrateCtrl.forward();
    await _audio.playClap();
    setState(() => _showConfetti = true);
    await Future.delayed(const Duration(milliseconds: 600));
    await _tts.speak(_numberWords[_correctNumber - 1]);
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    setState(() => _showConfetti = false);
    _questionIndex++;
    _startQuestion();
  }

  void _togglePause() => setState(() => _isPaused = !_isPaused);

  void _replay() {
    _order.shuffle(_rng);
    setState(() {
      _questionIndex = 0;
      _phase = _Phase.loading;
      _loadProgress = 0;
      _showConfetti = false;
    });
    _loadCtrl.reset();
    _loadCtrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: const Color(0xFFFFB3C6),
      body: Stack(
        children: [
          if (_phase == _Phase.loading) _buildLoading(size),
          if (_phase != _Phase.loading && _phase != _Phase.complete) _buildGame(size),
          if (_showConfetti) const ConfettiOverlay(),
          if (_phase == _Phase.correct) _buildCelebration(size),
          if (_phase == _Phase.complete)
            WinOverlay(onReplay: _replay, onHome: () => Navigator.pop(context)),
          if (_isPaused)
            PauseOverlay(
              onResume: _togglePause,
              onHome: () => Navigator.pop(context),
            ),
        ],
      ),
    );
  }

  Widget _buildLoading(Size size) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size.width * 0.38,
            height: size.height * 0.7,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 16)],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset('assets/images/match_numbers.png', fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: size.width * 0.38,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: _loadProgress,
                minHeight: 14,
                backgroundColor: Colors.white.withValues(alpha: 0.4),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFFF8FAB)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGame(Size size) {
    final wordIdx = _correctNumber - 1;
    final halfW = size.width / 2;
    final numSize = size.height * 0.36;

    return Stack(
      children: [
        // Dashed vertical divider
        Positioned(
          top: 0, bottom: 0, left: halfW - 1,
          child: CustomPaint(
            size: Size(2, size.height),
            painter: _DashedLinePainter(),
          ),
        ),

        // Left side: draggable number in dashed circle
        Positioned(
          left: 0, top: 0, bottom: 0, width: halfW,
          child: Center(
            child: Draggable<int>(
              data: _correctNumber,
              onDragStarted: () => setState(() { _isDragging = true; _showHand = false; }),
              onDragEnd: (_) => setState(() => _isDragging = false),
              feedback: Material(
                color: Colors.transparent,
                child: _NumberDisplay(number: _correctNumber, size: numSize * 0.9, opacity: 0.85),
              ),
              childWhenDragging: Opacity(
                opacity: 0.3,
                child: _DashedCircleNumber(number: _correctNumber, size: numSize),
              ),
              child: _DashedCircleNumber(number: _correctNumber, size: numSize),
            ),
          ),
        ),

        // Right side: number word label
        Positioned(
          top: 16, right: 24,
          child: Text(
            _numberWords[wordIdx],
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: Color(0xFF9C27B0),
              shadows: [Shadow(color: Colors.white, blurRadius: 4, offset: Offset(1, 1))],
            ),
          ),
        ),

        // Right side: drag targets (choices stacked)
        Positioned(
          right: 0, top: 0, bottom: 0, width: halfW,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _choices.asMap().entries.map((entry) {
                final idx = entry.key;
                final n = entry.value;
                final isCorrect = n == _correctNumber;
                return Padding(
                  key: _choiceKeys[idx],
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: DragTarget<int>(
                    onWillAcceptWithDetails: (_) => true,
                    onAcceptWithDetails: (details) {
                      if (details.data == n && isCorrect) {
                        _onCorrectDrop();
                      }
                      // wrong drop: do nothing, draggable snaps back
                    },
                    builder: (context, candidateData, _) {
                      final isHovered = candidateData.isNotEmpty;
                      return AnimatedScale(
                        scale: isHovered ? 1.15 : 1.0,
                        duration: const Duration(milliseconds: 150),
                        child: _NumberDisplay(number: n, size: size.height * 0.17),
                      );
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        // Hand drag hint
        if (_showHand && _phase == _Phase.showChoices && !_isDragging)
          AnimatedBuilder(
            animation: _handSlide,
            builder: (_, __) => Positioned(
              left: halfW * 0.35 + _handSlide.value.dx,
              top: size.height * 0.38,
              child: const Icon(Icons.pan_tool, size: 44, color: Colors.white70),
            ),
          ),

        // Pause button
        Positioned(
          top: 12, left: 12,
          child: GestureDetector(
            onTap: _togglePause,
            child: Container(
              width: 48, height: 48,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF9C27B0)),
              child: const Icon(Icons.pause, color: Colors.white, size: 26),
            ),
          ),
        ),

        // Progress stars
        Positioned(
          bottom: 12, left: 12,
          child: ProgressStars(total: 10, filled: _questionIndex),
        ),
      ],
    );
  }

  // Celebration: both numbers come forward in center
  Widget _buildCelebration(Size size) {
    return ScaleTransition(
      scale: _celebrateScale,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _NumberDisplay(number: _correctNumber, size: size.height * 0.45),
            const SizedBox(width: 32),
            _NumberDisplay(number: _correctNumber, size: size.height * 0.45),
          ],
        ),
      ),
    );
  }
}

// ─── Shared widgets ────────────────────────────────────────────────────────────

class _NumberDisplay extends StatelessWidget {
  final int number;
  final double size;
  final double opacity;

  const _NumberDisplay({required this.number, required this.size, this.opacity = 1.0});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: size * 0.85,
          fontWeight: FontWeight.w900,
          color: const Color(0xFF9C27B0),
          shadows: const [
            Shadow(color: Colors.white, blurRadius: 8, offset: Offset(2, 2)),
          ],
        ),
      ),
    );
  }
}

class _DashedCircleNumber extends StatelessWidget {
  final int number;
  final double size;

  const _DashedCircleNumber({required this.number, required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _DashedCirclePainter(),
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            '$number',
            style: TextStyle(
              fontSize: size * 0.5,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF9C27B0),
              shadows: const [Shadow(color: Colors.white, blurRadius: 6, offset: Offset(2, 2))],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    const dashCount = 20;
    for (int i = 0; i < dashCount; i++) {
      if (i.isOdd) continue;
      final startAngle = (i / dashCount) * 2 * 3.14159;
      final sweepAngle = (1 / dashCount) * 2 * 3.14159;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle, sweepAngle, false, paint,
      );
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = 2;
    double y = 0;
    const dash = 10.0;
    const gap = 8.0;
    while (y < size.height) {
      canvas.drawLine(Offset(0, y), Offset(0, y + dash), paint);
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
