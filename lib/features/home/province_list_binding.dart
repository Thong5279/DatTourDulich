import 'package:get/get.dart';
import 'dart:developer' as developer;
import 'controllers/province_list_controller.dart';

/// Binding cho ProvinceListScreen
/// 
/// **Chức năng:**
/// - Lazy loading ProvinceListController
/// - Dependency injection cho province list screen
/// - Auto cleanup khi screen bị dispose
class ProvinceListBinding extends Bindings {
  @override
  void dependencies() {
    developer.log('🔧 ProvinceListBinding: Bắt đầu inject dependencies', 
        name: 'ProvinceListBinding');
    
    try {
      // Lazy load ProvinceListController với debug logging
      Get.lazyPut<ProvinceListController>(
        () {
          developer.log('🏗️ Creating ProvinceListController instance', 
              name: 'ProvinceListBinding');
          return ProvinceListController();
        },
      );
      
      developer.log('✅ ProvinceListBinding: Dependencies injected thành công', 
          name: 'ProvinceListBinding');
    } catch (e) {
      developer.log('❌ ProvinceListBinding: Lỗi inject dependencies: $e', 
          name: 'ProvinceListBinding');
      rethrow;
    }
  }
}