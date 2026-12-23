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

/// A [ProductDraft] on the device, with what tells it apart from the others.
class SavedProductDraft {
  final String id;
  final DateTime savedAt;
  final ProductDraft draft;

  const SavedProductDraft({
    required this.id,
    required this.savedAt,
    required this.draft,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'savedAt': savedAt.millisecondsSinceEpoch,
    'draft': draft.toJson(),
  };

  factory SavedProductDraft.fromJson(Map<String, dynamic> json) =>
      SavedProductDraft(
        id: json['id'] as String,
        savedAt: DateTime.fromMillisecondsSinceEpoch(json['savedAt'] as int),
        draft: ProductDraft.fromJson(json['draft'] as Map<String, dynamic>),
      );
}

/// The unfinished products of each creator, newest first.
class ProductDraftStore {
  /// The oldest drafts beyond this many are dropped.
  static const maxDrafts = 10;

  static String _key(String uid) => 'product_drafts_$uid';

  /// Earlier versions of the app kept a single draft here.
  static String _oldKey(String uid) => 'product_draft_$uid';

  static Future<List<SavedProductDraft>> load(String uid) async =>
      _read(await SharedPreferences.getInstance(), uid);

  static List<SavedProductDraft> _read(
    SharedPreferences preferences,
    String uid,
  ) {
    final drafts = <SavedProductDraft>[];
    try {
      final saved = preferences.getString(_key(uid));
      if (saved != null) {
        drafts.addAll(
          (jsonDecode(saved) as List).map(
            (json) => SavedProductDraft.fromJson(json as Map<String, dynamic>),
          ),
        );
      }
      final old = preferences.getString(_oldKey(uid));
      if (old != null) {
        drafts.add(
          SavedProductDraft(
            id: 'old',
            savedAt: DateTime.now(),
            draft: ProductDraft.fromJson(
              jsonDecode(old) as Map<String, dynamic>,
            ),
          ),
        );
      }
    } on FormatException {
      // Damaged: carry on with what could be read.
    } on TypeError {
      // Same.
    }
    return drafts..removeWhere((saved) => saved.draft.isEmpty);
  }

  /// Adds or replaces draft [id]. An empty draft is removed instead.
  static Future<void> save(String uid, String id, ProductDraft draft) async {
    final preferences = await SharedPreferences.getInstance();
    final others = _read(preferences, uid)..removeWhere((d) => d.id == id);
    await _write(preferences, uid, [
      if (!draft.isEmpty)
        SavedProductDraft(id: id, savedAt: DateTime.now(), draft: draft),
      ...others,
    ]);
  }

  static Future<void> remove(String uid, String id) async {
    final preferences = await SharedPreferences.getInstance();
    await _write(
      preferences,
      uid,
      _read(preferences, uid)..removeWhere((d) => d.id == id),
    );
  }

  static Future<void> _write(
    SharedPreferences preferences,
    String uid,
    List<SavedProductDraft> drafts,
  ) => Future.wait([
    preferences.setString(
      _key(uid),
      jsonEncode([for (final d in drafts.take(maxDrafts)) d.toJson()]),
    ),
    preferences.remove(_oldKey(uid)),
  ]);
}
