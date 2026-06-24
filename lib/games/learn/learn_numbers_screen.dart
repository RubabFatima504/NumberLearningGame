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

const _numberColors = [
  Color(0xFF4CAF50), Color(0xFF9C27B0), Color(0xFF2196F3),
  Color(0xFFFF5722), Color(0xFFE91E63), Color(0xFF009688),
  Color(0xFF673AB7), Color(0xFF3F51B5), Color(0xFFFF9800), Color(0xFFF44336),
];

enum _Phase { loading, showWord, showChoices, correct, wrong, complete }

class LearnNumbersScreen extends StatefulWidget {
  const LearnNumbersScreen({super.key});
  @override
  State<LearnNumbersScreen> createState() => _LearnNumbersScreenState();
}

class _LearnNumbersScreenState extends State<LearnNumbersScreen>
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
  int _wrongHighlight = -1;

  late AnimationController _wordMoveCtrl;
  late Animation<double> _wordTopFraction;
  late AnimationController _wordFadeCtrl;
  late AnimationController _correctScaleCtrl;
  late Animation<double> _correctScale;
  late AnimationController _jigglerCtrl;
  late Animation<double> _jiggle;
  late AnimationController _loadCtrl;

  final List<int> _order = List.generate(10, (i) => i + 1)..shuffle();

  @override
  void initState() {
    super.initState();
    _wordMoveCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _wordTopFraction = Tween(begin: 0.35, end: 0.05).animate(
        CurvedAnimation(parent: _wordMoveCtrl, curve: Curves.easeInOut));

    _wordFadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));

    _correctScaleCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _correctScale = Tween(begin: 1.0, end: 2.2).animate(
        CurvedAnimation(parent: _correctScaleCtrl, curve: Curves.elasticOut));

    _jigglerCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _jiggle = Tween(begin: -8.0, end: 8.0).animate(
        CurvedAnimation(parent: _jigglerCtrl, curve: Curves.elasticInOut));

    _loadCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
      ..addListener(() => setState(() => _loadProgress = _loadCtrl.value))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _startQuestion();
      });

    _loadCtrl.forward();
  }

  @override
  void dispose() {
    _wordMoveCtrl.dispose();
    _wordFadeCtrl.dispose();
    _correctScaleCtrl.dispose();
    _jigglerCtrl.dispose();
    _loadCtrl.dispose();
    super.dispose();
  }

  void _startQuestion() {
    if (_questionIndex >= 10) {
      setState(() => _phase = _Phase.complete);
      return;
    }
    _correctNumber = _order[_questionIndex];
    _wordMoveCtrl.reset();
    _wordFadeCtrl.reset();
    _wordFadeCtrl.forward();
    setState(() {
      _phase = _Phase.showWord;
      _showConfetti = false;
      _wrongHighlight = -1;
    });
    _tts.speak(_numberWords[_correctNumber - 1]);
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted || _phase != _Phase.showWord) return;
      _wordMoveCtrl.forward().then((_) {
        if (!mounted) return;
        _buildChoices();
        setState(() => _phase = _Phase.showChoices);
      });
    });
  }

  void _buildChoices() {
    final wrong = List.generate(10, (i) => i + 1)
        .where((n) => n != _correctNumber)
        .toList()
      ..shuffle(_rng);
    _choices = [_correctNumber, wrong[0], wrong[1]]..shuffle(_rng);
  }

  Future<void> _onChoiceTap(int number) async {
    if (_phase != _Phase.showChoices) return;
    if (number == _correctNumber) {
      setState(() => _phase = _Phase.correct);
      _correctScaleCtrl.reset();
      _correctScaleCtrl.forward();
      await _audio.playClap();
      setState(() => _showConfetti = true);
      await Future.delayed(const Duration(milliseconds: 500));
      await _tts.speak(_numberWords[_correctNumber - 1]);
      await Future.delayed(const Duration(milliseconds: 1200));
      if (!mounted) return;
      setState(() => _showConfetti = false);
      _questionIndex++;
      _startQuestion();
    } else {
      setState(() {
        _phase = _Phase.wrong;
        _wrongHighlight = _correctNumber;
      });
      _jigglerCtrl.reset();
      _jigglerCtrl.repeat(reverse: true);
      await Future.delayed(const Duration(milliseconds: 500));
      _jigglerCtrl.stop();
      _jigglerCtrl.reset();
      if (mounted) setState(() { _phase = _Phase.showChoices; _wrongHighlight = -1; });
    }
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
      backgroundColor: const Color(0xFFE8D5F5),
      body: Stack(
        children: [
          if (_phase == _Phase.loading) _buildLoading(size),
          if (_phase != _Phase.loading) _buildGame(size),
          if (_showConfetti) const ConfettiOverlay(),
          if (_phase == _Phase.complete)
            WinOverlay(
              onReplay: _replay,
              onHome: () => Navigator.pop(context),
            ),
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
              child: Image.asset('assets/images/learn_numbers.png', fit: BoxFit.contain),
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
                valueColor: const AlwaysStoppedAnimation(Color(0xFF9C6FD6)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGame(Size size) {
    final wordIdx = _correctNumber - 1;
    final color = _numberColors[wordIdx];

    return Stack(
      children: [
        // Pause button
        Positioned(
          top: 12, left: 12,
          child: GestureDetector(
            onTap: _togglePause,
            child: Container(
              width: 48, height: 48,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF9C6FD6)),
              child: const Icon(Icons.pause, color: Colors.white, size: 26),
            ),
          ),
        ),

        // Progress stars (bottom left)
        Positioned(
          bottom: 12, left: 12,
          child: ProgressStars(total: 10, filled: _questionIndex),
        ),

        // Word text
        if (_phase == _Phase.showWord || _phase == _Phase.showChoices ||
            _phase == _Phase.correct || _phase == _Phase.wrong)
          AnimatedBuilder(
            animation: Listenable.merge([_wordMoveCtrl, _wordFadeCtrl]),
            builder: (_, __) {
              final topFrac = _phase == _Phase.showWord && !_wordMoveCtrl.isAnimating
                  ? 0.35
                  : _wordTopFraction.value;
              return Positioned(
                top: size.height * topFrac,
                left: 0, right: 0,
                child: Opacity(
                  opacity: _wordFadeCtrl.value,
                  child: Center(
                    child: Text(
                      _numberWords[wordIdx],
                      style: TextStyle(
                        fontSize: _phase == _Phase.showWord ? 72 : 36,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF333333),
                        shadows: const [Shadow(color: Colors.white, blurRadius: 8, offset: Offset(2, 2))],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

        // Choices
        if (_phase == _Phase.showChoices || _phase == _Phase.correct || _phase == _Phase.wrong)
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: _choices.map((n) => _buildChoiceItem(n, color, size)).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildChoiceItem(int number, Color correctColor, Size size) {
    final isCorrect = number == _correctNumber;
    final isHighlighted = number == _wrongHighlight;
    final color = isCorrect ? correctColor : const Color(0xFF9C6FD6);

    Widget numWidget = _NumberCard(
      number: number,
      color: color,
      size: size.height * 0.28,
    );

    if (_phase == _Phase.correct && isCorrect) {
      numWidget = ScaleTransition(scale: _correctScale, child: numWidget);
    } else if (isHighlighted) {
      numWidget = AnimatedBuilder(
        animation: _jiggle,
        builder: (_, child) => Transform.translate(
          offset: Offset(_jiggle.value, 0), child: child,
        ),
        child: numWidget,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: () => _onChoiceTap(number),
        child: numWidget,
      ),
    );
  }
}

class _NumberCard extends StatelessWidget {
  final int number;
  final Color color;
  final double size;

  const _NumberCard({required this.number, required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Center(
        child: Text(
          '$number',
          style: TextStyle(
            fontSize: size * 0.5,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
