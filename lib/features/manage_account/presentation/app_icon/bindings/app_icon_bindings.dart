import 'package:get/get.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/app_icon/app_icon_channel.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/app_icon/app_icon_controller.dart';

class AppIconBindings extends Bindings {
  @override
  void dependencies() {
    Get.put(AppIconController(const AppIconChannel()));
  }

  void close() {
    Get.delete<AppIconController>();
  }
}
