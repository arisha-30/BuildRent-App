import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../model/equipment_model.dart';

class HomeController extends GetxController {
  final selectedCity = 'Karachi'.obs;
  final search = ''.obs;
  final category = 'All'.obs;
  final favoritePhotos = <String>{}.obs;

  final isLoading = true.obs;
  final errorMessage = ''.obs;
  final equipmentList = <Equipment>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchEquipment();
  }

  Future<void> fetchEquipment() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final List<Equipment> items = [];

      int page = 1;
      int totalPages = 1;

      do {
        final response = await http.get(
          Uri.parse(ApiConstants.equipment).replace(
            queryParameters: {
              'page': page.toString(),
              'limit': '100',
            },
          ),
          headers: {
            'Accept': 'application/json',
            'ngrok-skip-browser-warning': 'true',
          },
        ).timeout(const Duration(seconds: 15));

        if (isClosed) return;

        if (response.statusCode != 200) {
          throw Exception(
            'Unable to fetch equipment: ${response.statusCode}',
          );
        }

        final json = jsonDecode(response.body);
        final List data = json['data'];

        items.addAll(
          data.map(
            (item) => Equipment.fromJson(
              Map<String, dynamic>.from(item),
            ),
          ),
        );

        totalPages = json['meta']['totalPages'] as int;
        page++;
      } while (page <= totalPages);

      if (isClosed) return;

      equipmentList.assignAll(items);
    } catch (e) {
      if (isClosed) return;

      errorMessage.value = e.toString();

      Get.snackbar(
        'Error',
        'Unable to load equipment.',
      );
    } finally {
      if (!isClosed) {
        isLoading.value = false;
      }
    }
  }

List<Equipment> get equipment {
  List<Equipment> filteredItems = [];

  for (final item in equipmentList) {
    bool matchesCategory =
        category.value == 'All' ||
        item.category == category.value;

    bool matchesSearch = item.name.toLowerCase().contains(
      search.value.toLowerCase(),
    );

    if (matchesCategory && matchesSearch) {
      filteredItems.add(item);
    }
  }

  return filteredItems;
}

  bool isSaved(Equipment item) =>
      favoritePhotos.contains(item.id);

  void toggleFavorite(Equipment item) {
    if (!favoritePhotos.remove(item.id)) {
      favoritePhotos.add(item.id);
    }
  }
}