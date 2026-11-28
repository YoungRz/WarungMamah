import 'language_provider.dart';

class MenuCategory {
  final String id;
  final String en;

  const MenuCategory({required this.id, required this.en});

  String label(LanguageProvider lang) => lang.isIndonesian ? id : en;
}

class MenuTranslator {
  /// Urutan standar kategori: Minuman -> Makanan Berat -> Cemilan
  static const List<MenuCategory> orderedCategories = [
    MenuCategory(id: 'Minuman', en: 'Drinks'),
    MenuCategory(id: 'Makanan Berat', en: 'Main Dishes'),
    MenuCategory(id: 'Cemilan', en: 'Snacks'),
  ];

  static const Map<String, String> _exactNames = {
    'pisang goreng coklat keju': 'Chocolate Cheese Fried Banana',
    'tahu crispy pedas': 'Spicy Crispy Tofu',
    'ayam geprek sambal bawang': 'Smashing Fried Chicken with Garlic Chili',
    'mie goreng jawa': 'Javanese Fried Noodles',
    'nasi goreng spesial': 'Special Fried Rice',
    'es jeruk peras': 'Fresh Squeezed Orange Juice',
    'es teh manis': 'Sweet Iced Tea',
  };

  static const Map<String, String> _exactCategoriesEn = {
    'minuman': 'Drinks',
    'drink': 'Drinks',
    'drinks': 'Drinks',
    'makanan berat': 'Main Dishes',
    'makanan utama': 'Main Course',
    'main dish': 'Main Dishes',
    'main dishes': 'Main Dishes',
    'cemilan': 'Snacks',
    'camilan': 'Snacks',
    'snack': 'Snacks',
    'snacks': 'Snacks',
  };

  static const Map<String, String> _exactCategoriesId = {
    'minuman': 'Minuman',
    'drink': 'Minuman',
    'drinks': 'Minuman',
    'makanan berat': 'Makanan Berat',
    'makanan utama': 'Makanan Berat',
    'main dish': 'Makanan Berat',
    'main dishes': 'Makanan Berat',
    'cemilan': 'Cemilan',
    'camilan': 'Cemilan',
    'snack': 'Cemilan',
    'snacks': 'Cemilan',
  };

  static const Map<String, String> _wordMap = {
    'pisang': 'Banana',
    'goreng': 'Fried',
    'coklat': 'Chocolate',
    'keju': 'Cheese',
    'tahu': 'Tofu',
    'pedas': 'Spicy',
    'ayam': 'Chicken',
    'bawang': 'Garlic',
    'mie': 'Noodles',
    'jawa': 'Javanese',
    'nasi': 'Rice',
    'spesial': 'Special',
    'es': 'Iced',
    'jeruk': 'Orange',
    'peras': 'Squeezed',
    'teh': 'Tea',
    'manis': 'Sweet',
    'bakar': 'Grilled',
    'kuah': 'Broth',
    'soto': 'Soto Soup',
    'bakso': 'Meatball Soup',
  };

  static String normalizeCategoryId(String rawCategory) {
    final trimmed = rawCategory.trim();
    if (trimmed.isEmpty) return 'Minuman';
    return _exactCategoriesId[trimmed.toLowerCase()] ?? trimmed;
  }

  static String translateName(String rawName, LanguageProvider lang) {
    if (lang.isIndonesian) return rawName;

    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return rawName;

    final lower = trimmed.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (_exactNames.containsKey(lower)) {
      return _exactNames[lower]!;
    }

    final words = lower.split(' ');
    final translatedWords = words.map((word) {
      return _wordMap[word] ?? _capitalizeWord(word);
    }).toList();

    return translatedWords.join(' ');
  }

  static String translateCategory(String rawCategory, LanguageProvider lang) {
    final trimmed = rawCategory.trim();
    if (trimmed.isEmpty) return rawCategory;

    final lower = trimmed.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

    if (lang.isIndonesian) {
      return _exactCategoriesId[lower] ?? trimmed;
    }

    if (_exactCategoriesEn.containsKey(lower)) {
      return _exactCategoriesEn[lower]!;
    }

    return translateName(trimmed, lang);
  }

  static String _capitalizeWord(String word) {
    if (word.isEmpty) return word;
    return word[0].toUpperCase() + word.substring(1);
  }
}