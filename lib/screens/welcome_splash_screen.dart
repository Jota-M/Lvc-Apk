import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../widgets/gradient_text.dart';
import 'login_screen.dart';

class WelcomeSplashScreen extends StatefulWidget {
  const WelcomeSplashScreen({
    super.key,
    required this.isCheckingAuth,
    required this.isAuthenticated,
    this.skipIntroDelay = false,
    this.onSplashFinished,
  });

  final bool isCheckingAuth;
  final bool isAuthenticated;
  final bool skipIntroDelay;
  final VoidCallback? onSplashFinished;

  @override
  State<WelcomeSplashScreen> createState() => _WelcomeSplashScreenState();
}

class _WelcomeSplashScreenState extends State<WelcomeSplashScreen>
    with TickerProviderStateMixin {
  static const _fondoAsset = 'assets/images/fondo.png';
  static const _logoAsset = 'assets/images/logo.png';
  static const _goldGradient = [
    Color(0xFFFFF3B0),
    Color(0xFFFACC15),
    Color(0xFFF59E0B),
  ];

  late final AnimationController _introController;
  late final AnimationController _kenBurnsController;
  late final AnimationController _pulseController;
  late final AnimationController _sheenController;

  late final Animation<double> _shieldScale;
  late final Animation<double> _shieldFade;
  late final Animation<double> _subtitleFade;
  late final Animation<Offset> _subtitleSlide;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _dividerProgress;
  late final Animation<double> _taglineFade;

  bool _introDone = false;
  bool _showingLogin = false;
  bool _imagesPrecached = false;

  bool get _shouldShowWelcome =>
      _introDone && !widget.isCheckingAuth && !widget.isAuthenticated;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _kenBurnsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat(reverse: true);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _sheenController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();

    _shieldScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
      ),
    );
    _shieldFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );
    _subtitleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.28, 0.62, curve: Curves.easeOut),
      ),
    );
    _subtitleSlide =
        Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _introController,
            curve: const Interval(0.28, 0.62, curve: Curves.easeOutCubic),
          ),
        );
    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.42, 0.78, curve: Curves.easeOut),
      ),
    );
    _titleSlide =
        Tween<Offset>(begin: const Offset(0, 0.22), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _introController,
            curve: const Interval(0.42, 0.78, curve: Curves.easeOutCubic),
          ),
        );
    _dividerProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.58, 0.88, curve: Curves.easeOutCubic),
      ),
    );
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.7, 1.0, curve: Curves.easeOut),
      ),
    );

    _introController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        if (!_introDone) {
          setState(() => _introDone = true);
        }
        widget.onSplashFinished?.call();
      }
    });

    if (widget.skipIntroDelay) {
      _introController.value = 1.0;
      _introDone = true;
    } else {
      _introController.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_imagesPrecached) {
      _imagesPrecached = true;
      precacheImage(const AssetImage(_fondoAsset), context);
      precacheImage(const AssetImage(_logoAsset), context);
    }
  }

  @override
  void didUpdateWidget(covariant WelcomeSplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.skipIntroDelay && !_introDone) {
      _introController.value = 1.0;
      _introDone = true;
    }
  }

  void _openLogin() {
    setState(() => _showingLogin = true);
  }

  void _closeLogin() {
    FocusScope.of(context).unfocus();
    setState(() => _showingLogin = false);
  }

  @override
  void dispose() {
    _introController.dispose();
    _kenBurnsController.dispose();
    _pulseController.dispose();
    _sheenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showWelcome = _shouldShowWelcome;
    final showLogin = showWelcome && _showingLogin;
    final shieldSize = showLogin
        ? 84.0
        : (showWelcome ? 106.0 : 144.0);

    final bottomKey = showLogin
        ? const ValueKey('login_card')
        : (showWelcome
            ? const ValueKey('welcome_card')
            : const ValueKey('splash_loader'));

    return PopScope(
      canPop: !showLogin,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && showLogin) {
          _closeLogin();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          backgroundColor: const Color(0xFF040B16),
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Layer 1: Ken Burns school building photo (shared uninterrupted
              // across splash, welcome, and login)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _kenBurnsController,
                  builder: (context, child) {
                    final t = Curves.easeInOutSine.transform(
                      _kenBurnsController.value,
                    );
                    final scale = lerpDouble(1.04, 1.14, t)!;
                    final alignX = lerpDouble(-0.15, 0.15, t)!;
                    return Transform.scale(
                      scale: scale,
                      alignment: Alignment(alignX, -0.1),
                      child: child,
                    );
                  },
                  child: Image.asset(
                    _fondoAsset,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),

              // Layer 2: Cinematic twilight navy + warm depth gradient
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.34, 0.68, 1.0],
                      colors: [
                        Color(0xD9051224),
                        Color(0x78091E3A),
                        Color(0xCC07162B),
                        Color(0xFA040B16),
                      ],
                    ),
                  ),
                ),
              ),

              // Subtle warm radial glow behind the center hero band
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, -0.35),
                        radius: 0.9,
                        colors: [
                          AppColors.darkPrimary.withValues(alpha: 0.10),
                          AppColors.lightPrimary.withValues(alpha: 0.08),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
              ),

              // Layer 3: Foreground content (keyboard-aware padding so
              // fondo.png never squishes or jumps)
              SafeArea(
                child: AnimatedPadding(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final topPadding = showLogin
                          ? math.max(8.0, constraints.maxHeight * 0.015)
                          : (showWelcome
                              ? math.max(12.0, constraints.maxHeight * 0.03)
                              : math.max(24.0, constraints.maxHeight * 0.14));

                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 20,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Top / Center Hero block
                                AnimatedPadding(
                                  duration: const Duration(milliseconds: 500),
                                  curve: Curves.easeOutCubic,
                                  padding: EdgeInsets.only(top: topPadding),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _buildAnimatedShield(shieldSize),
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 500),
                                        curve: Curves.easeOutCubic,
                                        height: showLogin
                                            ? 10
                                            : (showWelcome ? 16 : 24),
                                      ),
                                      FadeTransition(
                                        opacity: _subtitleFade,
                                        child: SlideTransition(
                                          position: _subtitleSlide,
                                          child: Text(
                                            'UNIDAD EDUCATIVA PARTICULAR',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: showLogin ? 10.5 : 11.5,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 2.2,
                                              color: Colors.white.withValues(
                                                alpha: 0.78,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      FadeTransition(
                                        opacity: _titleFade,
                                        child: SlideTransition(
                                          position: _titleSlide,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: GradientText(
                                              'LA VOZ DE CRISTO',
                                              colors: _goldGradient,
                                              style: TextStyle(
                                                fontSize: showLogin ? 22 : 25,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 1.2,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      AnimatedSize(
                                        duration:
                                            const Duration(milliseconds: 350),
                                        curve: Curves.easeOutCubic,
                                        child: showLogin
                                            ? const SizedBox.shrink()
                                            : Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const SizedBox(height: 10),
                                                  AnimatedBuilder(
                                                    animation: _dividerProgress,
                                                    builder: (context, child) {
                                                      return Container(
                                                        width: 110 *
                                                            _dividerProgress
                                                                .value,
                                                        height: 2,
                                                        decoration:
                                                            BoxDecoration(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(2),
                                                          gradient:
                                                              const LinearGradient(
                                                            colors: [
                                                              Colors
                                                                  .transparent,
                                                              AppColors
                                                                  .darkPrimary,
                                                              AppColors
                                                                  .lightPrimary,
                                                              Colors
                                                                  .transparent,
                                                            ],
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                  const SizedBox(height: 10),
                                                  FadeTransition(
                                                    opacity: _taglineFade,
                                                    child: Text(
                                                      'LVC · HIGH SCHOOL',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        letterSpacing: 3.0,
                                                        color: Colors.white
                                                            .withValues(
                                                          alpha: 0.65,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 20),

                                // Bottom section: splash loader OR welcome card
                                // OR rising login glass card
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 480),
                                  reverseDuration:
                                      const Duration(milliseconds: 340),
                                  layoutBuilder: (currentChild, previous) {
                                    return Stack(
                                      alignment: Alignment.bottomCenter,
                                      children: [
                                        ...previous,
                                        if (currentChild != null) currentChild,
                                      ],
                                    );
                                  },
                                  transitionBuilder: (child, animation) {
                                    final isIncoming = child.key == bottomKey;
                                    if (isIncoming) {
                                      final slide = Tween<Offset>(
                                        begin: const Offset(0, 0.24),
                                        end: Offset.zero,
                                      ).animate(
                                        CurvedAnimation(
                                          parent: animation,
                                          curve: Curves.easeOutCubic,
                                        ),
                                      );
                                      final fade = CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeOut,
                                      );
                                      return FadeTransition(
                                        opacity: fade,
                                        child: SlideTransition(
                                          position: slide,
                                          child: child,
                                        ),
                                      );
                                    }
                                    return FadeTransition(
                                      opacity: CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeIn,
                                      ),
                                      child: child,
                                    );
                                  },
                                  child: showLogin
                                      ? _buildLoginSection()
                                      : (showWelcome
                                          ? _buildWelcomeSection()
                                          : _buildSplashLoader()),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Layer 4: Floating frosted back button visible in Login state
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, left: 12),
                    child: IgnorePointer(
                      ignoring: !showLogin,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOut,
                        opacity: showLogin ? 1.0 : 0.0,
                        child: ClipOval(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0x8007162A),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.16),
                                ),
                              ),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                tooltip: 'Volver',
                                onPressed: _closeLogin,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedShield(double shieldSize) {
    return FadeTransition(
      opacity: _shieldFade,
      child: ScaleTransition(
        scale: _shieldScale,
        child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final pulse = Curves.easeInOut.transform(_pulseController.value);
            final outerRingSize = shieldSize + 40 + pulse * 10;
            final innerRingSize = shieldSize + 16 + pulse * 5;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              width: shieldSize + 54,
              height: shieldSize + 54,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Soft aura behind the shield
                  Container(
                    width: outerRingSize,
                    height: outerRingSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.darkPrimary.withValues(
                            alpha: 0.22 + pulse * 0.08,
                          ),
                          AppColors.lightPrimary.withValues(alpha: 0.14),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                  // Outer concentric ring
                  Container(
                    width: outerRingSize,
                    height: outerRingSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.darkPrimary.withValues(
                          alpha: 0.14 + pulse * 0.08,
                        ),
                        width: 1,
                      ),
                    ),
                  ),
                  // Inner concentric ring
                  Container(
                    width: innerRingSize,
                    height: innerRingSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.05),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                        width: 1.2,
                      ),
                    ),
                  ),
                  child!,
                ],
              ),
            );
          },
          child: Hero(
            tag: 'lvc-shield-logo',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              width: shieldSize,
              height: shieldSize,
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: AppColors.darkPrimary.withValues(alpha: 0.25),
                    blurRadius: 24,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: AnimatedBuilder(
                animation: _sheenController,
                builder: (context, child) {
                  final raw = _sheenController.value;
                  // Active sheen during first 30% of each cycle
                  if (raw > 0.30) return child!;
                  final progress = raw / 0.30;
                  final center = lerpDouble(-0.8, 1.8, progress)!;

                  return ShaderMask(
                    blendMode: BlendMode.srcATop,
                    shaderCallback: (bounds) {
                      return LinearGradient(
                        begin: Alignment(center - 0.55, -1.0),
                        end: Alignment(center + 0.55, 1.0),
                        colors: [
                          Colors.transparent,
                          Colors.white.withValues(alpha: 0.05),
                          const Color(0xFFFFF8DC).withValues(alpha: 0.55),
                          Colors.white.withValues(alpha: 0.05),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
                      ).createShader(bounds);
                    },
                    child: child,
                  );
                },
                child: Image.asset(_logoAsset, fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSplashLoader() {
    return Padding(
      key: const ValueKey('splash_loader'),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 150,
            height: 3.5,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(4),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, _) {
                  final dx = lerpDouble(
                    -1.0,
                    1.0,
                    Curves.easeInOut.transform(_pulseController.value),
                  )!;
                  return Align(
                    alignment: Alignment(dx, 0),
                    child: Container(
                      width: 58,
                      height: 3.5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.lightPrimary,
                            AppColors.darkPrimary,
                            Color(0xFFFFF3B0),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.darkPrimary.withValues(alpha: 0.5),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Iniciando plataforma...',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.4,
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return Padding(
      key: const ValueKey('welcome_card'),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Badge pill
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppColors.darkPrimary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: AppColors.darkPrimary.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.darkPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    'PLATAFORMA ESCOLAR DIGITAL',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: Color(0xFFFFF3B0),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Headline
          const Text(
            'Todo tu colegio,\nen un solo lugar',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.16,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 10),

          // Subtitle
          Text(
            'Conectamos a toda nuestra comunidad educativa de forma simple, rápida y segura.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 28),

          // Primary CTA button
          SizedBox(
            width: double.infinity,
            height: 54,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [
                    AppColors.darkPrimary,
                    AppColors.darkPrimaryVariant,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.darkPrimary.withValues(alpha: 0.32),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _openLogin,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'INICIAR SESIÓN',
                        style: TextStyle(
                          color: Color(0xFF07162A),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: Color(0xFF07162A),
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Padres  ·  Estudiantes  ·  Docentes',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.6,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginSection() {
    return Column(
      key: const ValueKey('login_card'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const LoginFormCard(),
        const SizedBox(height: 14),
        Text(
          'Padres  ·  Estudiantes  ·  Docentes',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.6,
            color: Colors.white.withValues(alpha: 0.55),
          ),
        ),
      ],
    );
  }
}
