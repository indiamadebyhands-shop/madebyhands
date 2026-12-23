import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:madebyhands/core/constants/feature_flags.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_privacy_policy_page.dart';
import 'package:madebyhands/features/guide/presentation/user_guide_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_terms_and_conditions_page.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_public_pages.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const cream = Color(0xFFFCF0DE);
  static const creamDeep = Color(0xFFF7E4C8);
  static const brown = Color(0xFF442C14);
  static const brownSoft = Color(0xFF6B5138);
  static const orange = Color(0xFFF16C03);
  static const pink = Color(0xFFF4A9B8);
  static const pinkDeep = Color(0xFFE75A7C);
  static const gold = Color(0xFFB98C46);

  static const categories = <_LandingCategory>[
    _LandingCategory(
      title: 'Paintings & Fine Art',
      subtitle: 'Colour with a pulse',
      asset: 'assets/main_page_elements/painting_main.png',
    ),
    _LandingCategory(
      title: 'Pottery & Ceramics',
      subtitle: 'Clay, wheel and fire',
      asset: 'assets/main_page_elements/pottery_main.png',
    ),
    _LandingCategory(
      title: 'Textiles & Weaves',
      subtitle: 'Woven, dyed, stitched',
      asset: 'assets/main_page_elements/textile_main.png',
    ),
    _LandingCategory(
      title: 'Jewellery',
      subtitle: 'Small pieces, big stories',
      asset: 'assets/main_page_elements/jewelry_main.png',
    ),
    _LandingCategory(
      title: 'Paper & Stationery',
      subtitle: 'Folded and cut by hand',
      asset: 'assets/main_page_elements/paper_main.png',
    ),
    _LandingCategory(
      title: 'Home & Living',
      subtitle: 'Rooms that feel lived in',
      asset: 'assets/main_page_elements/homedec_main.png',
    ),
    _LandingCategory(
      title: 'Resin Art',
      subtitle: 'Poured, swirled, set',
      asset: 'assets/main_page_elements/resin_main.png',
    ),
    _LandingCategory(
      title: 'Handicrafts',
      subtitle: 'Made the slow way',
      asset: 'assets/main_page_elements/handicraft_main.png',
    ),
    _LandingCategory(
      title: 'Digital & Creative Works',
      subtitle: 'New craft, old soul',
      asset: 'assets/main_page_elements/digital_main.png',
    ),
  ];

  void _signIn(BuildContext context, {required bool isLoading}) {
    if (isLoading) return;
    if (!kGoogleSignInEnabled) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Sign-in is temporarily unavailable.')),
        );
      return;
    }
    context.read<AuthBloc>().add(AuthGoogleSignInRequested());
  }

  @override
  Widget build(BuildContext context) {
    if (useWebDesign(context)) return const WebLandingShell();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: cream,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: cream,
        body: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthFailure) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: Colors.redAccent,
                  ),
                );
            }
          },
          builder: (context, state) {
            final isLoading = state is AuthLoading;
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return Container(
                  decoration: const BoxDecoration(
                    color: cream,
                    image: DecorationImage(
                      image: AssetImage('assets/main_page_elements/mbh_bg.png'),
                      fit: BoxFit.cover,
                      opacity: 0.34,
                    ),
                  ),
                  child: SafeArea(
                    child: SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Column(
                          children: [
                            _Header(
                              wide: wide,
                              isLoading: isLoading,
                              onSignIn: () =>
                                  _signIn(context, isLoading: isLoading),
                            ),
                            _LandingBody(
                              wide: wide,
                              viewportWidth: constraints.maxWidth,
                              viewportHeight: constraints.maxHeight,
                              isLoading: isLoading,
                              categories: categories,
                              onSignIn: () =>
                                  _signIn(context, isLoading: isLoading),
                              onGuide: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const UserGuidePage(),
                                ),
                              ),
                              onTerms: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const BuyerTermsAndConditionsPage(),
                                ),
                              ),
                              onPrivacy: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const BuyerPrivacyPolicyPage(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final bool wide;
  final bool isLoading;
  final VoidCallback onSignIn;

  const _Header({
    required this.wide,
    required this.isLoading,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFFFFFAF2).withValues(alpha: 0.88),
      border: const Border(bottom: BorderSide(color: Color(0x29442C14))),
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: wide ? 30 : 14,
            vertical: wide ? 10 : 7,
          ),
          child: Row(
            children: [
              _Brand(compact: !wide),
              const Spacer(),
              if (wide) ...[
                _HeaderLink(label: 'Shop', onTap: onSignIn),
                const SizedBox(width: 26),
                _HeaderLink(label: 'Sell', onTap: onSignIn),
                const SizedBox(width: 28),
              ],
              OutlinedButton.icon(
                onPressed: isLoading ? null : onSignIn,
                icon: isLoading
                    ? const SizedBox.square(
                        dimension: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Image.asset(
                        'assets/images/icon_google.png',
                        width: 17,
                        height: 17,
                      ),
                label: const Text('Sign in'),
                style: OutlinedButton.styleFrom(
                  minimumSize: Size(0, wide ? 44 : 40),
                  foregroundColor: WelcomeScreen.brown,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0x30442C14)),
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 18 : 11,
                    vertical: wide ? 12 : 7,
                  ),
                  shape: const StadiumBorder(),
                  textStyle: TextStyle(fontSize: wide ? 14 : 13),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _HeaderLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _HeaderLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: WelcomeScreen.brown,
      textStyle: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.7,
      ),
    ),
    child: Text(label),
  );
}

class _LandingBody extends StatelessWidget {
  final bool wide;
  final double viewportWidth;
  final double viewportHeight;
  final bool isLoading;
  final List<_LandingCategory> categories;
  final VoidCallback onSignIn;
  final VoidCallback onGuide;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  const _LandingBody({
    required this.wide,
    required this.viewportWidth,
    required this.viewportHeight,
    required this.isLoading,
    required this.categories,
    required this.onSignIn,
    required this.onGuide,
    required this.onTerms,
    required this.onPrivacy,
  });

  @override
  Widget build(BuildContext context) {
    // The HTML page runs below a mobile browser toolbar, while the native app
    // receives the full screen height. Sizing the phone hero from viewport
    // height therefore stretches it in the app. Preserve the HTML card's
    // actual 1.1:1 visual aspect ratio instead.
    final heroHeight = wide
        ? 420.0
        : ((viewportWidth - 24) * 1.11).clamp(342.0, 409.0);
    final railHeight = wide
        ? 190.0
        : (viewportHeight * 0.19).clamp(120.0, 148.0);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            wide ? 30 : 12,
            wide ? 14 : 10,
            wide ? 30 : 12,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Hero(
                wide: wide,
                height: heroHeight,
                isLoading: isLoading,
                onSignIn: onSignIn,
              ),
              SizedBox(height: wide ? 18 : 9),
              if (wide) ...[
                const Text(
                  'BROWSE BY FEELING',
                  style: TextStyle(
                    color: WelcomeScreen.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 5),
              ],
              Text(
                'Every craft has a home.',
                style: GoogleFonts.playfairDisplay(
                  color: WelcomeScreen.brown,
                  fontSize: wide ? 28 : 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: wide ? 10 : 7),
              SizedBox(
                height: railHeight,
                child: wide
                    ? _CategoryRail(
                        categories: categories,
                        cardWidth: 172,
                        gap: 18,
                        isLoading: isLoading,
                        onSignIn: onSignIn,
                      )
                    : OverflowBox(
                        minWidth: viewportWidth,
                        maxWidth: viewportWidth,
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: viewportWidth,
                          height: railHeight,
                          child: _CategoryRail(
                            categories: categories,
                            cardWidth: 135,
                            gap: 18,
                            isLoading: isLoading,
                            onSignIn: onSignIn,
                          ),
                        ),
                      ),
              ),
              SizedBox(height: wide ? 16 : 19),
              _Footer(
                wide: wide,
                onGuide: onGuide,
                onTerms: onTerms,
                onPrivacy: onPrivacy,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final bool wide;
  final double height;
  final bool isLoading;
  final VoidCallback onSignIn;

  const _Hero({
    required this.wide,
    required this.height,
    required this.isLoading,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: WelcomeScreen.pink,
        borderRadius: BorderRadius.circular(wide ? 30 : 22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x25442C14),
            blurRadius: 30,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: -20,
            top: -14,
            width: wide ? 170 : 115,
            child: Image.asset('assets/main_page_elements/flower_left.png'),
          ),
          Positioned(
            right: -22,
            bottom: -18,
            width: wide ? 180 : 120,
            child: Image.asset('assets/main_page_elements/flower_right.png'),
          ),
          if (wide) ...[
            const Positioned(
              left: 48,
              bottom: 42,
              child: _Polaroid(
                asset: 'assets/main_page_elements/painting_main.png',
                angle: -0.10,
                width: 130,
              ),
            ),
            const Positioned(
              left: 176,
              top: 35,
              child: _Polaroid(
                asset: 'assets/main_page_elements/textile_main.png',
                angle: 0.08,
                width: 98,
              ),
            ),
          ],
          Align(
            alignment: Alignment.bottomCenter,
            child: _HeroArch(
              wide: wide,
              heroHeight: height,
              isLoading: isLoading,
              onSignIn: onSignIn,
            ),
          ),
          if (wide)
            Positioned(
              right: 20,
              bottom: 0,
              width: 250,
              child: _StoryCard(onTap: onSignIn),
            ),
          if (!wide) ...[
            const Positioned(
              left: 16,
              top: 24,
              child: _Polaroid(
                asset: 'assets/main_page_elements/painting_main.png',
                angle: -0.10,
                width: 84,
              ),
            ),
            const Positioned(
              right: 22,
              top: 58,
              child: _Polaroid(
                asset: 'assets/main_page_elements/textile_main.png',
                angle: 0.09,
                width: 84,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroArch extends StatelessWidget {
  final bool wide;
  final double heroHeight;
  final bool isLoading;
  final VoidCallback onSignIn;

  const _HeroArch({
    required this.wide,
    required this.heroHeight,
    required this.isLoading,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: wide ? 570 : double.infinity,
    height: wide ? 400 : heroHeight - 76,
    margin: EdgeInsets.symmetric(horizontal: wide ? 0 : 10),
    padding: EdgeInsets.fromLTRB(
      wide ? 44 : 18,
      wide ? 26 : 18,
      wide ? 44 : 18,
      wide ? 24 : 12,
    ),
    decoration: BoxDecoration(
      color: WelcomeScreen.cream,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(wide ? 190 : 90),
      ),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: SizedBox(
          width: constraints.maxWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/logo_mark_transparent.png',
                width: wide ? 70 : 60,
                height: wide ? 70 : 60,
              ),
              SizedBox(height: wide ? 12 : 22),
              _CroppedWordmark(width: wide ? 175 : 145),
              SizedBox(height: wide ? 16 : 24),
              _HeroTitle(wide: wide),
              SizedBox(height: wide ? 12 : 8),
              Text(
                'A marketplace for the made-with-care. Every piece carries the spirit of the artist who made it.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: WelcomeScreen.brownSoft,
                  fontSize: wide ? 15 : 13.5,
                  height: wide ? 1.5 : 1.45,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: wide ? 16 : 12),
              FilledButton.icon(
                onPressed: isLoading ? null : onSignIn,
                icon: isLoading
                    ? const SizedBox.square(
                        dimension: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Image.asset(
                        'assets/images/icon_google.png',
                        width: 18,
                        height: 18,
                      ),
                label: Text(
                  isLoading ? 'Signing in...' : 'Sign in with Google',
                ),
                style: FilledButton.styleFrom(
                  minimumSize: Size(0, wide ? 50 : 44),
                  backgroundColor: WelcomeScreen.pinkDeep,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 25 : 24,
                    vertical: wide ? 15 : 12,
                  ),
                  shape: const StadiumBorder(),
                  textStyle: TextStyle(
                    fontSize: wide ? 15 : 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              SizedBox(height: wide ? 8 : 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  const TextSpan(
                    children: [
                      TextSpan(text: 'Opens the live app. Sign in to '),
                      TextSpan(
                        text: 'buy, sell and explore.',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: WelcomeScreen.brownSoft,
                    fontSize: wide ? 11.5 : 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _StoryCard extends StatelessWidget {
  final VoidCallback onTap;

  const _StoryCard({required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: WelcomeScreen.brown,
    borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            'assets/main_page_elements/painting_main.png',
            height: 120,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 13, 16, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INTERESTING FACTS & STORIES',
                  style: TextStyle(
                    color: WelcomeScreen.pink,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Art that remembers where it came from.',
                  style: TextStyle(
                    color: WelcomeScreen.cream,
                    fontSize: 16,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Madhubani began on the walls of Mithila, painted for weddings and festivals.',
                  style: TextStyle(
                    color: Color(0xFFEAD9C2),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _HeroTitle extends StatelessWidget {
  final bool wide;

  const _HeroTitle({required this.wide});

  @override
  Widget build(BuildContext context) {
    final baseStyle = GoogleFonts.playfairDisplay(
      color: WelcomeScreen.brown,
      fontSize: wide ? 39 : 34,
      height: 1.08,
      fontWeight: FontWeight.w600,
    );
    return Semantics(
      label: 'Crafted with Soul.',
      header: true,
      child: ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('Crafted with ', style: baseStyle),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'Soul.',
                      style: baseStyle.copyWith(
                        color: const Color(0xFFF16C03),
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 1,
                    right: 0,
                    bottom: -3,
                    child: SizedBox(
                      height: 12,
                      child: CustomPaint(painter: _SoulUnderlinePainter()),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CroppedWordmark extends StatelessWidget {
  final double width;

  const _CroppedWordmark({required this.width});

  @override
  Widget build(BuildContext context) {
    // The source is 766×246, but the visible lettering only occupies
    // x=136..668 and y=91..147. Crop the transparent canvas so `width`
    // controls the actual MADEBYHANDS lettering.
    const visibleWidthFactor = 533 / 766;
    const visibleHeightFactor = 57 / 246;
    return ClipRect(
      child: Align(
        widthFactor: visibleWidthFactor,
        heightFactor: visibleHeightFactor,
        alignment: const Alignment(0.1674, -0.0370),
        child: Image.asset(
          'assets/main_page_elements/madebyhands_text.png',
          width: width / visibleWidthFactor,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

class _SoulUnderlinePainter extends CustomPainter {
  const _SoulUnderlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.025, size.height * 0.67)
      ..quadraticBezierTo(
        size.width * 0.13,
        size.height * 0.25,
        size.width * 0.26,
        size.height * 0.58,
      )
      ..quadraticBezierTo(
        size.width * 0.38,
        size.height * 0.9,
        size.width * 0.5,
        size.height * 0.58,
      )
      ..quadraticBezierTo(
        size.width * 0.63,
        size.height * 0.27,
        size.width * 0.75,
        size.height * 0.54,
      )
      ..quadraticBezierTo(
        size.width * 0.87,
        size.height * 0.82,
        size.width * 0.975,
        size.height * 0.58,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = WelcomeScreen.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SoulUnderlinePainter oldDelegate) => false;
}

class _Polaroid extends StatelessWidget {
  final String asset;
  final double angle;
  final double width;

  const _Polaroid({
    required this.asset,
    required this.angle,
    required this.width,
  });

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: width,
          padding: EdgeInsets.fromLTRB(6, 6, 6, width * 0.16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFAF2),
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Color(0x664A1230),
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AspectRatio(
              aspectRatio: 0.84,
              child: Image.asset(asset, fit: BoxFit.cover),
            ),
          ),
        ),
        Positioned(
          top: -8,
          child: Transform.rotate(
            angle: angle < 0 ? -0.08 : 0.07,
            child: Container(
              width: width * 0.46,
              height: 15,
              decoration: BoxDecoration(
                color: const Color(0xE6F7E4C8),
                border: Border.all(color: const Color(0x14442C14)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24442C14),
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _CategoryRail extends StatelessWidget {
  final List<_LandingCategory> categories;
  final double cardWidth;
  final double gap;
  final bool isLoading;
  final VoidCallback onSignIn;

  const _CategoryRail({
    required this.categories,
    required this.cardWidth,
    required this.gap,
    required this.isLoading,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) => ListView.separated(
    scrollDirection: Axis.horizontal,
    physics: const BouncingScrollPhysics(),
    padding: EdgeInsets.zero,
    itemCount: categories.length,
    separatorBuilder: (_, _) => SizedBox(width: gap),
    itemBuilder: (context, index) => _CategoryCard(
      category: categories[index],
      width: cardWidth,
      onTap: isLoading ? null : onSignIn,
    ),
  );
}

class _CategoryCard extends StatelessWidget {
  final _LandingCategory category;
  final double width;
  final VoidCallback? onTap;

  const _CategoryCard({
    required this.category,
    required this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Material(
      color: WelcomeScreen.creamDeep,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(category.asset, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xD128180A)],
                  stops: [0.42, 1],
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 11,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    category.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.playfairDisplay(
                      color: Colors.white,
                      fontSize: width > 150 ? 14 : 12.5,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    category.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.86),
                      fontSize: width > 150 ? 11 : 10,
                      height: 1.2,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Footer extends StatelessWidget {
  final bool wide;
  final VoidCallback onGuide;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  const _Footer({
    required this.wide,
    required this.onGuide,
    required this.onTerms,
    required this.onPrivacy,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: wide ? null : MediaQuery.sizeOf(context).width,
      decoration: BoxDecoration(
        color: WelcomeScreen.pink.withValues(alpha: 0.92),
        borderRadius: wide
            ? const BorderRadius.vertical(top: Radius.circular(18))
            : BorderRadius.zero,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: wide ? 28 : 14,
        vertical: wide ? 11 : 13.5,
      ),
      child: wide
          ? Row(
              children: [
                const _Brand(compact: true),
                const Spacer(),
                _FooterCenter(
                  onGuide: onGuide,
                  onTerms: onTerms,
                  onPrivacy: onPrivacy,
                ),
                const Spacer(),
                const SizedBox(width: 145),
              ],
            )
          : const Center(child: _Brand(compact: true, mobileFooter: true)),
    );
    if (wide) return content;
    final screenWidth = MediaQuery.sizeOf(context).width;
    return SizedBox(
      height: 53,
      child: OverflowBox(
        minWidth: screenWidth,
        maxWidth: screenWidth,
        minHeight: 53,
        maxHeight: 53,
        alignment: Alignment.center,
        child: content,
      ),
    );
  }
}

class _FooterCenter extends StatelessWidget {
  final VoidCallback onGuide;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  const _FooterCenter({
    required this.onGuide,
    required this.onTerms,
    required this.onPrivacy,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        'Made by hands. Kept by heart.',
        style: GoogleFonts.playfairDisplay(
          color: WelcomeScreen.brown,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          fontStyle: FontStyle.italic,
        ),
      ),
      const SizedBox(height: 2),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _FooterLink(label: 'How to use the app', onTap: onGuide),
          const Text(' · ', style: TextStyle(color: WelcomeScreen.brownSoft)),
          _FooterLink(label: 'Terms and Conditions', onTap: onTerms),
          const Text(' · ', style: TextStyle(color: WelcomeScreen.brownSoft)),
          _FooterLink(label: 'Privacy Policy', onTap: onPrivacy),
        ],
      ),
    ],
  );
}

class _FooterLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _FooterLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Text(
      label,
      style: const TextStyle(
        color: WelcomeScreen.brown,
        fontSize: 10.5,
        decoration: TextDecoration.underline,
      ),
    ),
  );
}

class _Brand extends StatelessWidget {
  final bool compact;
  final bool mobileFooter;

  const _Brand({required this.compact, this.mobileFooter = false});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Image.asset(
        'assets/images/logo_mark_transparent.png',
        width: mobileFooter ? 26 : (compact ? 30 : 37),
        height: mobileFooter ? 26 : (compact ? 30 : 37),
      ),
      Transform.translate(
        offset: Offset(mobileFooter ? -12 : -4, 0),
        child: Image.asset(
          'assets/main_page_elements/madebyhands_text.png',
          width: mobileFooter ? 96 : (compact ? 112 : 130),
          fit: BoxFit.contain,
        ),
      ),
    ],
  );
}

class _LandingCategory {
  final String title;
  final String subtitle;
  final String asset;

  const _LandingCategory({
    required this.title,
    required this.subtitle,
    required this.asset,
  });
}
