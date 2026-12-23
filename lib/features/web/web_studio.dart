import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/domain/entities/public_creator.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_product.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_profile.dart';
import 'package:madebyhands/features/web/web_kit.dart';

/// Live, Hidden, In review or Rejected, over the photo of a listing.
class WebListingBadge extends StatelessWidget {
  final CreatorProduct product;
  final double size;

  const WebListingBadge(this.product, {super.key, this.size = 9.5});

  static String labelOf(CreatorProduct product) => product.isRejected
      ? 'Rejected'
      : product.isPendingApproval
      ? 'In review'
      : product.isActive
      ? 'Live'
      : 'Hidden';

  @override
  Widget build(BuildContext context) {
    final label = labelOf(product);
    return WebPill(
      label,
      size: size,
      color: Colors.white,
      background: switch (label) {
        'Live' => WebColors.green,
        'Rejected' => BuyerColors.maroon,
        _ => BuyerColors.ink.withValues(alpha: 0.8),
      },
    );
  }
}

/// The heading of a studio tab.
class WebStudioTitle extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? subtitle;
  final Widget? action;

  const WebStudioTitle({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) => WebPageTitle(
    eyebrow: eyebrow,
    title: title,
    subtitle: subtitle,
    size: 30,
    action: action,
  );
}

/// What buyers see of [profile].
PublicCreator publicCreatorOf(CreatorProfile profile) => PublicCreator(
  uid: profile.uid,
  name: profile.name,
  businessName: profile.businessName,
  profileImage: profile.profileImage,
  bio: profile.bio,
  location: profile.location,
  socialLinks: profile.socialLinks,
  portfolio: profile.portfolio,
  exhibitionPictures: profile.exhibitionPictures,
  story: profile.story,
  isVerified: profile.isVerified,
);

/// What buyers see of a live listing.
Product publicProductOf(CreatorProduct product, CreatorProfile profile) =>
    Product(
      id: product.id,
      name: product.name,
      artisan: profile.displayName,
      artisanPhoto: profile.profileImage,
      category: product.category,
      categories: product.categories,
      description: product.description,
      price: product.price.round(),
      rating: 0,
      color: BuyerColors.sand,
      icon: Icons.image_outlined,
      creatorUid: product.creatorUid,
      images: product.images,
      stock: product.stock,
      isAvailable: product.isActive && product.stock > 0,
      isCustomizable: product.isCustomizable,
      createdAt: product.createdAt,
    );
