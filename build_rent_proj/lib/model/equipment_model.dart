
import '../constants/images.dart';

class Equipment {
  final String name, photo, rating, category,
      description, location, condition;

  final String? equipmentId;
  final String vendorId;
  final int pricePerDay;
  final bool available;

  const Equipment(
    this.name,
    this.photo,
    this.pricePerDay,
    this.rating, {
    this.equipmentId,
    this.vendorId = 'demo-vendor',
    this.category = 'Excavators',
    this.description =
        'Reliable equipment for your construction project.',
    this.location = 'Karachi',
    this.condition = 'Good',
    this.available = true,
  });

  String get id => equipmentId ?? photo;

  bool get isNetworkImage =>
      photo.startsWith('https://') ||
      photo.startsWith('http://');

  String get image =>
      Images.equipment[photo] ?? Images.excavatorImage;

  String get price => money(pricePerDay);

  static String money(int value) {
  return 'Rs. $value';
}
  Equipment copyWith({bool? available}) => Equipment(
    name,
    photo,
    pricePerDay,
    rating,
    equipmentId: id,
    vendorId: vendorId,
    category: category,
    description: description,
    location: location,
    condition: condition,
    available: available ?? this.available,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'vendorId': vendorId,
    'name': name,
    'photo': photo,
    'price': pricePerDay,
    'rating': rating,
    'category': category,
    'description': description,
    'location': location,
    'condition': condition,
    'available': available,
  };

  factory Equipment.fromJson(Map<String, dynamic> j) {
    return Equipment(
      j['name'] as String,
      (j['imageUrl'] ?? j['photo']) as String,
      (j['pricePerDay'] ?? j['price']) as int,
      j['rating']?.toString() ?? '',
      equipmentId: j['id'] as String,
      vendorId: j['vendorId'] as String,
      category: j['category'] as String,
      description: j['description'] as String,
      location: j['location'] as String,
      condition: j['condition'] as String,
      available: j['available'] as bool,
    );
  }
}
