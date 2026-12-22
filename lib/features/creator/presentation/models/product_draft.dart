import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One customization block of an unfinished product.
class ProductDraftCustomization {
  final String name;
  final String description;
  final String price;
  final bool isMultipleSelection;
  final List<String> options;
  final List<String> imagePaths;

  const ProductDraftCustomization({
    required this.name,
    required this.description,
    required this.price,
    required this.isMultipleSelection,
    required this.options,
    required this.imagePaths,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'price': price,
    'isMultipleSelection': isMultipleSelection,
    'options': options,
    'imagePaths': imagePaths,
  };

  factory ProductDraftCustomization.fromJson(Map<String, dynamic> json) =>
      ProductDraftCustomization(
        name: json['name'] as String? ?? '',
        description: json['description'] as String? ?? '',
        price: json['price'] as String? ?? '',
        isMultipleSelection: json['isMultipleSelection'] as bool? ?? false,
        options: _strings(json['options']),
        imagePaths: _strings(json['imagePaths']),
      );
}

List<String> _strings(Object? value) =>
    (value as List? ?? const []).whereType<String>().toList();

/// A new product the creator started but has not sent for review yet, kept on
/// the device so going back does not lose their work.
class ProductDraft {
  final String name;
  final String description;
  final String price;
  final String stock;
  final String materials;
  final String length;
  final String width;
  final String height;
  final String dimensionUnit;
  final String weight;
  final String weightUnit;
  final String shipping;
  final List<String> categories;
  final bool? isFramed;
  final bool? isPrinted;
  final bool isCustomizable;
  final List<String> imagePaths;
  final List<ProductDraftCustomization> customizations;

  const ProductDraft({
    this.name = '',
    this.description = '',
    this.price = '',
    this.stock = '',
    this.materials = '',
    this.length = '',
    this.width = '',
    this.height = '',
    this.dimensionUnit = 'cm',
    this.weight = '',
    this.weightUnit = 'g',
    this.shipping = '',
    this.categories = const [],
    this.isFramed,
    this.isPrinted,
    this.isCustomizable = false,
    this.imagePaths = const [],
    this.customizations = const [],
  });

  /// True when nothing worth restoring has been entered yet.
  bool get isEmpty =>
      [
        name,
        description,
        price,
        stock,
        materials,
        length,
        width,
        height,
        weight,
        shipping,
      ].every((value) => value.trim().isEmpty) &&
      categories.isEmpty &&
      imagePaths.isEmpty &&
      isFramed == null &&
      isPrinted == null &&
      !isCustomizable;

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'price': price,
    'stock': stock,
    'materials': materials,
    'length': length,
    'width': width,
    'height': height,
    'dimensionUnit': dimensionUnit,
    'weight': weight,
    'weightUnit': weightUnit,
    'shipping': shipping,
    'categories': categories,
    'isFramed': isFramed,
    'isPrinted': isPrinted,
    'isCustomizable': isCustomizable,
    'imagePaths': imagePaths,
    'customizations': customizations.map((c) => c.toJson()).toList(),
  };

  factory ProductDraft.fromJson(Map<String, dynamic> json) => ProductDraft(
    name: json['name'] as String? ?? '',
    description: json['description'] as String? ?? '',
    price: json['price'] as String? ?? '',
    stock: json['stock'] as String? ?? '',
    materials: json['materials'] as String? ?? '',
    length: json['length'] as String? ?? '',
    width: json['width'] as String? ?? '',
    height: json['height'] as String? ?? '',
    dimensionUnit: json['dimensionUnit'] as String? ?? 'cm',
    weight: json['weight'] as String? ?? '',
    weightUnit: json['weightUnit'] as String? ?? 'g',
    shipping: json['shipping'] as String? ?? '',
    categories: _strings(json['categories']),
    isFramed: json['isFramed'] as bool?,
    isPrinted: json['isPrinted'] as bool?,
    isCustomizable: json['isCustomizable'] as bool? ?? false,
    imagePaths: _strings(json['imagePaths']),
    customizations: (json['customizations'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProductDraftCustomization.fromJson)
        .toList(),
  );
}

class ProductDraftStore {
  static String _key(String uid) => 'product_draft_$uid';

  static Future<void> save(String uid, ProductDraft draft) async {
    final preferences = await SharedPreferences.getInstance();
    if (draft.isEmpty) {
      await preferences.remove(_key(uid));
      return;
    }
    await preferences.setString(_key(uid), jsonEncode(draft.toJson()));
  }

  static Future<ProductDraft?> load(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_key(uid));
    if (encoded == null || encoded.isEmpty) return null;
    try {
      final draft = ProductDraft.fromJson(
        jsonDecode(encoded) as Map<String, dynamic>,
      );
      return draft.isEmpty ? null : draft;
    } on FormatException {
      await clear(uid);
      return null;
    } on TypeError {
      await clear(uid);
      return null;
    }
  }

  static Future<void> clear(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_key(uid));
  }
}
