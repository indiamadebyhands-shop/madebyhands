import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/web/web_icons.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_products.dart';
import 'package:madebyhands/features/web/web_shell.dart';

/// − 2 + in a pill.
class WebStepper extends StatelessWidget {
  final int value;
  final VoidCallback? onLess;
  final VoidCallback? onMore;
  final double padding;

  const WebStepper({
    super.key,
    required this.value,
    required this.onLess,
    required this.onMore,
    this.padding = 8,
  });

  @override
  Widget build(BuildContext context) {
    Widget button(String sign, String tooltip, VoidCallback? onTap) => Tooltip(
      message: tooltip,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: padding),
          child: Text(
            sign,
            style: webSans(
              16,
              color: BuyerColors.maroon.withValues(
                alpha: onTap == null ? 0.35 : 1,
              ),
            ),
          ),
        ),
      ),
    );
    return Material(
      color: BuyerColors.field,
      shape: const StadiumBorder(side: BorderSide(color: BuyerColors.gold)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button('−', 'Decrease quantity', onLess),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 24),
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: webSans(
                14,
                color: BuyerColors.ink,
                weight: FontWeight.w600,
              ),
            ),
          ),
          button('+', 'Increase quantity', onMore),
        ],
      ),
    );
  }
}

class WebCartPage extends StatelessWidget {
  final VoidCallback onCheckout;

  const WebCartPage({super.key, required this.onCheckout});

  @override
  Widget build(BuildContext context) => BlocBuilder<BuyerBloc, BuyerState>(
    buildWhen: (previous, current) =>
        previous.products != current.products ||
        previous.cartQuantities != current.cartQuantities ||
        previous.cartCustomizations != current.cartCustomizations ||
        previous.pendingCartProductIds != current.pendingCartProductIds,
    builder: (context, state) {
      final nav = WebNav.of(context);
      final products = [
        for (final product in state.products)
          if (state.cartQuantities.containsKey(product.id)) product,
      ];
      if (products.isEmpty) {
        return WebPage(
          padding: const EdgeInsets.symmetric(vertical: 64),
          child: WebEmpty(
            icon: WebGlyph.bag,
            title: 'Your cart is empty',
            body:
                'Pieces you add will wait here. Every order goes straight to '
                'the maker.',
            action: WebButton(
              'Start shopping',
              icon: WebGlyph.arrow,
              onPressed: () => nav.shop(),
            ),
          ),
        );
      }
      int unitPrice(Product product) =>
          (state.cartCustomizations[product.id] ??
                  const ProductCustomizationSelection())
              .unitPriceFor(product);
      final count = products.fold(
        0,
        (total, product) => total + state.cartQuantities[product.id]!,
      );
      final subtotal = products.fold(
        0,
        (total, product) =>
            total + unitPrice(product) * state.cartQuantities[product.id]!,
      );
      final makers = products.map((product) => product.creatorUid).toSet();
      return WebPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WebPageTitle(
              title: 'Your cart',
              subtitle:
                  '${counted(count, 'piece')} from '
                  '${counted(makers.length, 'maker')}',
            ),
            const SizedBox(height: 32),
            WebColumns(
              sideWidth: 360,
              main: Column(
                children: [
                  for (final product in products)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _line(context, nav, state, product, unitPrice),
                    ),
                ],
              ),
              side: WebCard(
                radius: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Order summary', style: webDisplay(20, height: 1.4)),
                    const SizedBox(height: 16),
                    WebAmountRow('Subtotal', rupees(subtotal)),
                    const WebAmountRow('Platform fee', 'added at checkout'),
                    WebAmountRow(
                      'Total',
                      '${rupees(subtotal)} + fee',
                      total: true,
                    ),
                    const SizedBox(height: 10),
                    WebButton(
                      'Checkout',
                      size: WebButtonSize.medium,
                      icon: WebGlyph.arrow,
                      expand: true,
                      onPressed: onCheckout,
                    ),
                    const SizedBox(height: 8),
                    WebButton(
                      'Continue shopping',
                      style: WebButtonStyle.ghost,
                      expand: true,
                      onPressed: () => nav.shop(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'A platform fee is added once for each maker. Prices '
                      'are confirmed on the server before payment.',
                      style: webSans(
                        11,
                        height: 1.625,
                        color: BuyerColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _line(
    BuildContext context,
    WebNav nav,
    BuyerState state,
    Product product,
    int Function(Product) unitPrice,
  ) {
    final bloc = context.read<BuyerBloc>();
    final quantity = state.cartQuantities[product.id]!;
    final busy = state.pendingCartProductIds.contains(product.id);
    final options = state.cartCustomizations[product.id]?.values ?? const {};
    void set(int value) => bloc.add(BuyerUpdateCartQuantity(product, value));
    return WebCard(
      radius: 22,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WebHover(
            onTap: () => nav.product(product),
            label: product.name,
            builder: (_, _) => ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 96,
                height: 112,
                child: WebProductPhoto(product),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 112),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            WebHover(
                              onTap: () => nav.product(product),
                              builder: (_, hovering) => Text(
                                product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: webDisplay(17, height: 1.5).copyWith(
                                  decoration: hovering
                                      ? TextDecoration.underline
                                      : null,
                                ),
                              ),
                            ),
                            Text(
                              'by ${product.artisan}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: webSans(12, color: BuyerColors.muted),
                            ),
                            for (final entry in options.entries)
                              if (entry.value.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    '${entry.key}: ${entry.value.join(', ')}',
                                    style: webSans(11.5),
                                  ),
                                ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        rupees(unitPrice(product) * quantity),
                        style: webSans(
                          14,
                          color: BuyerColors.maroon,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      WebStepper(
                        value: quantity,
                        padding: 6,
                        onLess: busy ? null : () => set(quantity - 1),
                        onMore: busy || quantity >= product.stock
                            ? null
                            : () => set(quantity + 1),
                      ),
                      WebLink(
                        'Remove',
                        size: 12,
                        color: BuyerColors.muted,
                        hoverColor: BuyerColors.maroon,
                        onTap: busy ? null : () => set(0),
                      ),
                    ],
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

/// Pieces the buyer saved.
class WebWishlistPage extends StatefulWidget {
  final String userId;

  const WebWishlistPage({super.key, required this.userId});

  @override
  State<WebWishlistPage> createState() => _WebWishlistPageState();
}

class _WebWishlistPageState extends State<WebWishlistPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<BuyerBloc, BuyerState>(
    buildWhen: (previous, current) =>
        previous.products != current.products ||
        previous.favoriteIds != current.favoriteIds,
    builder: (context, state) {
      final nav = WebNav.of(context);
      final saved = [
        for (final product in state.products)
          if (state.favoriteIds.contains(product.id)) product,
      ];
      final needle = _query.trim().toLowerCase();
      final shown = [
        for (final product in saved)
          if ('${product.name} ${product.artisan} ${product.categoryLabel}'
              .toLowerCase()
              .contains(needle))
            product,
      ];
      return WebPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WebPageTitle(
              eyebrow: 'Saved',
              title: 'Your wishlist',
              subtitle: '${counted(saved.length, 'piece')} saved',
              action: saved.isEmpty
                  ? null
                  : SizedBox(
                      width: 280,
                      child: WebSearchField(
                        controller: _search,
                        hint: 'Search your saved pieces',
                        onChanged: (text) => setState(() => _query = text),
                      ),
                    ),
            ),
            const SizedBox(height: 32),
            if (saved.isEmpty)
              WebEmpty(
                icon: WebGlyph.heart,
                title: 'Nothing saved yet',
                body: 'Tap the heart on any piece to keep it here.',
                action: WebButton('Browse pieces', onPressed: () => nav.shop()),
              )
            else if (shown.isEmpty)
              const WebEmpty(
                title: 'No pieces found',
                body: 'Try another name, creator or category.',
              )
            else
              WebProductGrid(
                products: shown,
                userId: widget.userId,
                onTap: nav.product,
              ),
          ],
        ),
      );
    },
  );
}
