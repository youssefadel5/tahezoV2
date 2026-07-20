import 'package:flutter/material.dart';

/// بيدي كل قسم لون وأيقونة مميزة عشان الشكل يبقى حيوي وسهل التمييز
class CategoryStyle {
  final Color color;
  final IconData icon;

  const CategoryStyle(this.color, this.icon);

  static const List<Color> _palette = [
    Color(0xFFE91E63), // وردي
    Color(0xFF9C27B0), // بنفسجي
    Color(0xFF673AB7), // بنفسجي غامق
    Color(0xFF3F51B5), // إنديجو
    Color(0xFF2196F3), // أزرق
    Color(0xFF00BCD4), // فيروزي
    Color(0xFF009688), // أخضر مزرق
    Color(0xFF4CAF50), // أخضر
    Color(0xFFFF9800), // برتقالي
    Color(0xFFFF5722), // برتقالي غامق
    Color(0xFFF44336), // أحمر
    Color(0xFF795548), // بني
  ];

  static final Map<String, IconData> _iconKeywords = {
    'مطبخ': Icons.kitchen_rounded,
    'كهرباء': Icons.bolt_rounded,
    'كهربائ': Icons.bolt_rounded,
    'حلل': Icons.soup_kitchen_rounded,
    'توزيع': Icons.soup_kitchen_rounded,
    'أواني': Icons.ramen_dining_rounded,
    'صوان': Icons.local_pizza_rounded,
    'طواجن': Icons.local_pizza_rounded,
    'أطباق': Icons.dinner_dining_rounded,
    'مشروبات': Icons.local_cafe_rounded,
    'تقديم': Icons.coffee_maker_rounded,
    'تخزين': Icons.inventory_2_rounded,
    'استهلاك': Icons.cleaning_services_rounded,
    'غذائية': Icons.local_grocery_store_rounded,
    'لحوم': Icons.set_meal_rounded,
    'خضروات': Icons.eco_rounded,
    'بلاستيك': Icons.delete_outline_rounded,
    'حمام': Icons.bathtub_rounded,
    'تنظيف': Icons.cleaning_services_rounded,
    'نظافة': Icons.soap_rounded,
    'كماليات': Icons.chair_rounded,
    'مفروشات': Icons.bed_rounded,
    'أثاث': Icons.weekend_rounded,
    'ملابس': Icons.checkroom_rounded,
    'لانجيري': Icons.checkroom_rounded,
    'إكسسوار': Icons.diamond_rounded,
    'اكسسوار': Icons.diamond_rounded,
    'شخصية': Icons.face_retouching_natural_rounded,
    'ميكياج': Icons.brush_rounded,
    'بشرة': Icons.spa_rounded,
    'جسم': Icons.spa_rounded,
    'شعر': Icons.content_cut_rounded,
    'سفر': Icons.card_travel_rounded,
    'عسل': Icons.beach_access_rounded,
    'عناية': Icons.face_retouching_natural_rounded,
  };

  static CategoryStyle of(String category) {
    IconData icon = Icons.category_rounded;
    for (final entry in _iconKeywords.entries) {
      if (category.contains(entry.key)) {
        icon = entry.value;
        break;
      }
    }
    final colorIndex = category.hashCode.abs() % _palette.length;
    return CategoryStyle(_palette[colorIndex], icon);
  }
}
