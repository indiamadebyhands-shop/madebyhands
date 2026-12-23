import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:madebyhands/core/constants/feature_flags.dart';
import 'package:madebyhands/core/constants/support_contact.dart';
import 'package:madebyhands/core/legal/terms_document.dart';
import 'package:madebyhands/core/legal/terms_text.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/guide/presentation/user_guide_page.dart';
import 'package:madebyhands/features/web/web_icons.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_shell.dart';

/// The website for people who are not signed in: landing page, about, terms
/// and privacy. Everything else asks them to sign in first, because the shop
/// can only be read by a signed-in person.
class WebLandingShell extends StatefulWidget {
  const WebLandingShell({super.key});

  @override
  State<WebLandingShell> createState() => _WebLandingShellState();
}

class _WebLandingShellState extends State<WebLandingShell> {
  final _navigator = GlobalKey<NavigatorState>();
  final _observer = WebPageObserver();

  late final WebNav _nav = WebNav(
    home: () => _navigator.currentState?.popUntil((route) => route.isFirst),
    shop: ({category, query}) => _askToSignIn(),
    creators: _askToSignIn,
    stories: _askToSignIn,
    about: () => _open('about', const WebAboutPage()),
    wishlist: _askToSignIn,
    cart: _askToSignIn,
    notifications: _askToSignIn,
    account: _askToSignIn,
    orders: _askToSignIn,
    addresses: _askToSignIn,
    support: () => writeToSupport(context),
    terms: () => _open('terms', const WebLegalPage(LegalDocument.terms)),
    privacy: () => _open('privacy', const WebLegalPage(LegalDocument.privacy)),
    guide: () => _open('guide', const UserGuidePage()),
    product: (_) => _askToSignIn(),
    creator: (_) => _askToSignIn(),
  );

  void _open(String name, Widget page) {
    if (_observer.current.value == name) return;
    _navigator.currentState?.push(
      WebRoute<void>(name: name, builder: (_) => page),
    );
  }

  void _message(String text, {Color? color}) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), backgroundColor: color));

  void _askToSignIn() => _message('Sign in with Google to start shopping.');

  void _signIn() {
    if (!kGoogleSignInEnabled) {
      _message('Sign-in is temporarily unavailable.');
      return;
    }
    context.read<AuthBloc>().add(AuthGoogleSignInRequested());
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthBloc, AuthState>(
    listener: (context, state) {
      if (state is AuthFailure) {
        _message(state.message, color: Colors.redAccent);
      }
    },
    builder: (context, state) {
      final busy = state is AuthLoading;
      return WebShell(
        nav: _nav,
        navigatorKey: _navigator,
        observer: _observer,
        header: WebHeader(
          nav: _nav,
          page: _observer.current,
          onSignIn: busy ? null : _signIn,
        ),
        home: (_) => WebLandingPage(onSignIn: _signIn),
      );
    },
  );
}

/// The arched frame used for the picture on the right of a hero.
class WebArch extends StatelessWidget {
  final double width;
  final Widget child;

  const WebArch({super.key, required this.width, required this.child});

  static const _shape = BorderRadius.vertical(
    top: Radius.circular(999),
    bottom: Radius.circular(26),
  );

  @override
  Widget build(BuildContext context) {
    final height = width * 5 / 4;
    return SizedBox(
      width: width + 20,
      height: height + 32,
      child: Stack(
        children: [
          // The offset outline behind the arch.
          Positioned(
            left: 0,
            top: 32,
            width: width,
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: WebColors.paper(0.1),
                borderRadius: _shape,
                border: Border.all(color: WebColors.paper(0.5)),
              ),
            ),
          ),
          Positioned(
            left: 20,
            top: 0,
            width: width,
            height: height,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                color: BuyerColors.card,
                borderRadius: _shape,
                boxShadow: [
                  BoxShadow(
                    color: Color(0xE65C1A1A),
                    blurRadius: 80,
                    spreadRadius: -50,
                    offset: Offset(0, 40),
                  ),
                ],
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: _shape,
                border: Border.all(color: BuyerColors.goldSoft),
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class WebLandingPage extends StatelessWidget {
  final VoidCallback onSignIn;

  const WebLandingPage({super.key, required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    final nav = WebNav.of(context);
    return WebPage(
      padding: const EdgeInsets.only(top: 64),
      hero: WebHero(
        glow: true,
        child: WebWidth(
          padding: const EdgeInsets.only(top: 80, bottom: 64),
          child: Row(
            children: [
              Expanded(
                flex: 105,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WebEyebrow(
                      'Made by hands',
                      tracking: 0.34,
                      color: WebColors.paper(0.8),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Handmade pieces,\nwith the maker's\nname on them.",
                      style: webDisplay(
                        60,
                        height: 1.06,
                        color: WebColors.heroText,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 448),
                      child: Text(
                        'Paintings, pottery, textiles and small-batch craft '
                        'from independent artisans across India. Buy directly '
                        'from the person who made it.',
                        style: webSans(
                          15,
                          height: 1.625,
                          color: WebColors.paper(0.9),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        WebButton(
                          'Continue with Google',
                          size: WebButtonSize.large,
                          icon: WebGlyph.arrow,
                          onPressed: onSignIn,
                        ),
                        WebButton(
                          'How MadeByHands works',
                          size: WebButtonSize.large,
                          style: WebButtonStyle.light,
                          onPressed: nav.about,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'One tap to sign in. Your MadeByHands app account works '
                      'here as it is. By continuing you agree to our terms '
                      'and privacy policy.',
                      style: webSans(12, color: WebColors.paper(0.8)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 48),
              Expanded(
                flex: 95,
                child: Center(
                  child: WebArch(
                    width: 400,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      decoration: const BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(-0.3, -0.5),
                          radius: 1.25,
                          colors: [
                            Color(0xFFFFF6E9),
                            Color(0xFFF1E0C8),
                            Color(0xFFE4C9A6),
                          ],
                          stops: [0, 0.55, 1],
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: BuyerColors.card.withValues(alpha: 0.7),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: BuyerColors.gold.withValues(alpha: 0.4),
                              ),
                            ),
                            child: const WebIcon(
                              WebGlyph.spark,
                              size: 24,
                              color: BuyerColors.maroon,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Every piece has a person behind it',
                            textAlign: TextAlign.center,
                            style: webDisplay(24, height: 1.375),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'A studio, a name and a way of working. Sign in '
                            'to see what they are making right now.',
                            textAlign: TextAlign.center,
                            style: webSans(12.5, height: 1.625),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: WebEyebrow('How it works', tracking: 0.28)),
          const SizedBox(height: 8),
          Text(
            'Three steps, and the money reaches the maker',
            textAlign: TextAlign.center,
            style: webDisplay(30, height: 1.2),
          ),
          const SizedBox(height: 36),
          WebGrid(
            columns: 3,
            children: [
              for (final (glyph, step, title, body) in const [
                (
                  WebGlyph.bag,
                  '01',
                  'Browse the storefronts',
                  'Each collection belongs to one artisan. Read their story '
                      'before you buy.',
                ),
                (
                  WebGlyph.shield,
                  '02',
                  'Pay securely',
                  'Razorpay handles UPI and cards. We hold the money until '
                      'the order is delivered.',
                ),
                (
                  WebGlyph.truck,
                  '03',
                  'Shipped by the maker',
                  'The parcel leaves the studio, with tracking that appears '
                      'in your orders.',
                ),
              ])
                WebCard(
                  radius: 22,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          WebBadgeIcon(glyph),
                          Text(
                            step,
                            style: webDisplay(18, color: BuyerColors.gold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        style: webSans(
                          14,
                          color: BuyerColors.ink,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(body, style: webSans(12.5, height: 1.625)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 64),
          WebCard(
            radius: 26,
            padding: const EdgeInsets.all(40),
            child: Row(
              children: [
                Expanded(
                  flex: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WebEyebrow('Sold by hands', tracking: 0.28),
                      const SizedBox(height: 8),
                      Text(
                        'No factories, no dropshipping, no borrowed '
                        'photographs',
                        style: webDisplay(30),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Everything on MadeByHands is made by hand. Creators '
                        'are verified before they can list, set their own '
                        'prices, and pack their own parcels.',
                        style: webSans(14, height: 1.625),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          WebButton(
                            'Sign in to start shopping',
                            size: WebButtonSize.medium,
                            onPressed: onSignIn,
                          ),
                          WebButton(
                            'About MadeByHands',
                            size: WebButtonSize.medium,
                            style: WebButtonStyle.outline,
                            onPressed: nav.about,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 32),
                Expanded(
                  flex: 8,
                  child: Column(
                    children: [
                      for (final point in const [
                        'Verified artisan storefronts',
                        'Prices set by the maker',
                        'Secure Razorpay payments',
                        'Tracking on every order',
                      ])
                        Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: WebColors.paper(0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: BuyerColors.maroon,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(point, style: webSans(13))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class WebAboutPage extends StatelessWidget {
  const WebAboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = WebNav.of(context);
    return WebPage(
      maxWidth: 768,
      padding: const EdgeInsets.symmetric(vertical: 56),
      hero: WebHero(
        child: WebWidth(
          max: 768,
          padding: const EdgeInsets.symmetric(vertical: 64),
          child: Column(
            children: [
              WebEyebrow(
                'About us',
                tracking: 0.34,
                color: WebColors.paper(0.8),
              ),
              const SizedBox(height: 12),
              Text(
                'A marketplace where the maker is not anonymous',
                textAlign: TextAlign.center,
                style: webDisplay(48, height: 1.1, color: WebColors.heroText),
              ),
              const SizedBox(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 576),
                child: Text(
                  'MadeByHands connects buyers with independent artisans. '
                  'Every piece has a person behind it, with a name, a studio '
                  'and a way of working.',
                  textAlign: TextAlign.center,
                  style: webSans(
                    15,
                    height: 1.625,
                    color: WebColors.paper(0.9),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final text in const [
            'Most marketplaces hide the maker behind a catalogue. We do the '
                'opposite. A listing on MadeByHands belongs to a storefront '
                'run by the artisan, who sets their own price, packs their '
                'own parcel and answers for the work.',
            'We keep the boring parts out of their way: the storefront, the '
                'cart, secure payment, order tracking and support. The money '
                'is collected at checkout and paid to the maker once the '
                'order is delivered.',
            'Everything sold here has to be handmade. No factory runs, no '
                'dropshipping, no borrowed photographs.',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(text, style: webSans(15, height: 1.75)),
            ),
          const SizedBox(height: 20),
          const WebPromises([
            (
              WebGlyph.shield,
              'Reviewed storefronts',
              'Creators are verified before they can list.',
            ),
            (
              WebGlyph.truck,
              'Direct shipping',
              'Parcels leave the studio, not a warehouse.',
            ),
            (WebGlyph.spark, 'One of a kind', 'Small batches, made by hand.'),
          ]),
          const SizedBox(height: 40),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              WebButton(
                'Browse pieces',
                size: WebButtonSize.medium,
                icon: WebGlyph.arrow,
                onPressed: () => nav.shop(),
              ),
              WebButton(
                supportEmail,
                size: WebButtonSize.medium,
                style: WebButtonStyle.outline,
                onPressed: () => writeToSupport(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Three cards that each make one promise.
class WebPromises extends StatelessWidget {
  final List<(WebGlyph, String, String)> items;

  const WebPromises(this.items, {super.key});

  @override
  Widget build(BuildContext context) => WebGrid(
    columns: 3,
    children: [
      for (final (glyph, title, body) in items)
        WebCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WebBadgeIcon(glyph, size: 36),
              const SizedBox(height: 12),
              Text(
                title,
                style: webSans(
                  13,
                  color: BuyerColors.ink,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(body, style: webSans(12.5, height: 1.625)),
            ],
          ),
        ),
    ],
  );
}

/// Terms or privacy policy, with a list of sections that stays in view.
class WebLegalPage extends StatefulWidget {
  final LegalDocument document;

  const WebLegalPage(this.document, {super.key});

  @override
  State<WebLegalPage> createState() => _WebLegalPageState();
}

class _WebLegalPageState extends State<WebLegalPage> {
  late final _keys = [for (final _ in widget.document.sections) GlobalKey()];

  void _show(int index) {
    final target = _keys[index].currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final document = widget.document;
    return WebPage(
      maxWidth: 896,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WebPageTitle(eyebrow: document.shortTitle, title: document.title),
          const SizedBox(height: 8),
          Text(
            '${document.versionLine}\n${document.appliesTo}',
            style: webSans(12.5, color: BuyerColors.muted),
          ),
          const SizedBox(height: 32),
          WebColumns(
            sideFirst: true,
            sideWidth: 220,
            // The list of sections only follows the page where it fits.
            sticky: MediaQuery.sizeOf(context).height >= 760,
            side: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WebEyebrow('Sections', size: 10, tracking: 0.2),
                const SizedBox(height: 8),
                for (final (index, section) in document.sections.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: WebLink(
                      '${section.number}. ${section.title}',
                      size: 12,
                      weight: FontWeight.w400,
                      color: BuyerColors.body,
                      hoverColor: BuyerColors.maroon,
                      onTap: () => _show(index),
                    ),
                  ),
              ],
            ),
            main: SelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, section) in document.sections.indexed)
                    Padding(
                      key: _keys[index],
                      padding: const EdgeInsets.only(bottom: 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${section.number}. ${section.title}',
                            style: webDisplay(20, height: 1.4),
                          ),
                          const SizedBox(height: 12),
                          for (final clause in section.clauses)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${clause.number}  ',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: BuyerColors.ink,
                                      ),
                                    ),
                                    TextSpan(
                                      text: resolveTermsText(clause.text),
                                    ),
                                  ],
                                ),
                                style: webSans(13.5, height: 1.7),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
