import 'package:get/get.dart';

class RideTabsController extends GetxController {
  RxInt selectedTabIndex = 0.obs;

  void changeTabIndex(int index) {
    selectedTabIndex.value = index;
  }
}