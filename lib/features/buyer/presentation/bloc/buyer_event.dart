part of 'buyer_bloc.dart';

sealed class BuyerEvent extends Equatable {
  const BuyerEvent();

  @override
  List<Object> get props => [];
}

final class BuyerWatchProducts extends BuyerEvent {}

final class BuyerWatchCreators extends BuyerEvent {}

final class BuyerCreatorsUpdated extends BuyerEvent {
  final List<PublicCreator> creators;
  const BuyerCreatorsUpdated(this.creators);
}

final class BuyerLoadCart extends BuyerEvent {
  final String userId;
  const BuyerLoadCart(this.userId);
}

final class BuyerProductsUpdated extends BuyerEvent {
  final List<Product> products;
  const BuyerProductsUpdated(this.products);
}

final class BuyerWatchFavorites extends BuyerEvent {
  final String userId;
  const BuyerWatchFavorites(this.userId);
}

final class BuyerFavoritesUpdated extends BuyerEvent {
  final Set<String> favoriteIds;
  const BuyerFavoritesUpdated(this.favoriteIds);
}

final class BuyerWatchBlocked extends BuyerEvent {
  final String userId;
  const BuyerWatchBlocked(this.userId);
}

final class BuyerBlockedUpdated extends BuyerEvent {
  final Set<String> blockedIds;
  const BuyerBlockedUpdated(this.blockedIds);
}

final class BuyerToggleFavorite extends BuyerEvent {
  final String userId;
  final Product product;
  const BuyerToggleFavorite({required this.userId, required this.product});
}

final class BuyerUpdateCartQuantity extends BuyerEvent {
  final Product product;
  final int quantity;
  const BuyerUpdateCartQuantity(this.product, this.quantity);
}

final class BuyerUpdateProductCustomization extends BuyerEvent {
  final Product product;
  final ProductCustomizationSelection selection;

  const BuyerUpdateProductCustomization(this.product, this.selection);
}

final class BuyerErrorOccurred extends BuyerEvent {
  final String message;
  const BuyerErrorOccurred(this.message);
}

final class BuyerWatchCategories extends BuyerEvent {}

final class BuyerCategoriesUpdated extends BuyerEvent {
  final List<String> categories;
  const BuyerCategoriesUpdated(this.categories);
}

/// Stops all listeners and clears buyer data on sign-out.
final class BuyerSessionEnded extends BuyerEvent {}
