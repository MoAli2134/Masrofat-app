// القوائم الجاهزة لأقسام مستلزمات البيت.
// كل عنصر له مفتاح ثابت واسم بالعربية والإنجليزية.
// عند اختيار عنصر يُملأ اسم العنصر في الحقل باللغة الحالية،
// أما العناصر المخصصة فيحفظها المستخدم في قاعدة البيانات.

/// عنصر جاهز داخل قسم
class PresetSupplyItem {
  final String key;
  final String ar;
  final String en;

  const PresetSupplyItem(this.key, this.ar, this.en);

  String name(bool isArabic) => isArabic ? ar : en;
}

/// قسم جاهز مع عناصره
class PresetSupplySection {
  final String key;
  final String ar;
  final String en;
  final List<PresetSupplyItem> items;

  const PresetSupplySection(this.key, this.ar, this.en, this.items);

  String name(bool isArabic) => isArabic ? ar : en;
}

const List<PresetSupplySection> presetSupplySections = [
  PresetSupplySection('fruits', 'فواكه', 'Fruits', [
    PresetSupplyItem('apple', 'تفاح', 'Apple'),
    PresetSupplyItem('banana', 'موز', 'Banana'),
    PresetSupplyItem('orange', 'برتقال', 'Orange'),
    PresetSupplyItem('mango', 'مانجو', 'Mango'),
    PresetSupplyItem('grapes', 'عنب', 'Grapes'),
    PresetSupplyItem('strawberry', 'فراولة', 'Strawberry'),
    PresetSupplyItem('lemon', 'ليمون', 'Lemon'),
    PresetSupplyItem('pear', 'كمثرى', 'Pear'),
    PresetSupplyItem('peach', 'خوخ', 'Peach'),
    PresetSupplyItem('watermelon', 'بطيخ', 'Watermelon'),
    PresetSupplyItem('pineapple', 'أناناس', 'Pineapple'),
    PresetSupplyItem('kiwi', 'كيوي', 'Kiwi'),
  ]),
  PresetSupplySection('vegetables', 'خضروات', 'Vegetables', [
    PresetSupplyItem('tomato', 'طماطم', 'Tomato'),
    PresetSupplyItem('onion', 'بصل', 'Onion'),
    PresetSupplyItem('potato', 'بطاطا', 'Potato'),
    PresetSupplyItem('cucumber', 'خيار', 'Cucumber'),
    PresetSupplyItem('carrot', 'جزر', 'Carrot'),
    PresetSupplyItem('lettuce', 'خس', 'Lettuce'),
    PresetSupplyItem('pepper', 'فلفل', 'Pepper'),
    PresetSupplyItem('eggplant', 'باذنجان', 'Eggplant'),
    PresetSupplyItem('zucchini', 'كوسا', 'Zucchini'),
    PresetSupplyItem('broccoli', 'بروكلي', 'Broccoli'),
    PresetSupplyItem('cabbage', 'كرنب', 'Cabbage'),
    PresetSupplyItem('garlic', 'ثوم', 'Garlic'),
  ]),
  PresetSupplySection('meat', 'لحوم', 'Meat', [
    PresetSupplyItem('beef', 'لحم بقري', 'Beef'),
    PresetSupplyItem('lamb', 'لحم ضأن', 'Lamb'),
    PresetSupplyItem('minced_meat', 'لحم مفروم', 'Minced meat'),
    PresetSupplyItem('steak', 'ستيك', 'Steak'),
    PresetSupplyItem('liver', 'كبد', 'Liver'),
  ]),
  PresetSupplySection('poultry', 'دواجن', 'Poultry', [
    PresetSupplyItem('chicken', 'دجاج', 'Chicken'),
    PresetSupplyItem('turkey', 'ديك رومي', 'Turkey'),
    PresetSupplyItem('chicken_breast', 'صدر دجاج', 'Chicken breast'),
    PresetSupplyItem('eggs', 'بيض', 'Eggs'),
  ]),
  PresetSupplySection('dairy', 'ألبان وأجبان', 'Dairy & Cheese', [
    PresetSupplyItem('milk', 'حليب', 'Milk'),
    PresetSupplyItem('cheese', 'جبن', 'Cheese'),
    PresetSupplyItem('yoghurt', 'زبادي', 'Yoghurt'),
    PresetSupplyItem('butter', 'زبدة', 'Butter'),
    PresetSupplyItem('cream', 'كريمة', 'Cream'),
  ]),
  PresetSupplySection('bakery', 'مخبوزات', 'Bakery', [
    PresetSupplyItem('bread', 'خبز', 'Bread'),
    PresetSupplyItem('croissant', 'كرواسون', 'Croissant'),
    PresetSupplyItem('cake', 'كيك', 'Cake'),
    PresetSupplyItem('flour', 'دقيق', 'Flour'),
    PresetSupplyItem('rice', 'أرز', 'Rice'),
    PresetSupplyItem('pasta', 'معكرونة', 'Pasta'),
  ]),
  PresetSupplySection('drinks', 'مشروبات', 'Drinks', [
    PresetSupplyItem('water', 'ماء', 'Water'),
    PresetSupplyItem('juice', 'عصير', 'Juice'),
    PresetSupplyItem('tea', 'شاي', 'Tea'),
    PresetSupplyItem('coffee', 'قهوة', 'Coffee'),
    PresetSupplyItem('soft_drink', 'مشروب غازي', 'Soft drink'),
  ]),
  PresetSupplySection('cleaning', 'تنظيف', 'Cleaning', [
    PresetSupplyItem('detergent', 'مسحوق غسيل', 'Detergent'),
    PresetSupplyItem('soap', 'صابون', 'Soap'),
    PresetSupplyItem('sponge', 'إسفنجة', 'Sponge'),
    PresetSupplyItem('tissue', 'مناديل', 'Tissue'),
    PresetSupplyItem('shampoo', 'شامبو', 'Shampoo'),
  ]),
  PresetSupplySection('other', 'أخرى', 'Other', []),
];
