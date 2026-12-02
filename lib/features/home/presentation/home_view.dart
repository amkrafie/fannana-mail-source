import 'package:core/presentation/extensions/color_extension.dart';
import 'package:core/presentation/utils/theme_utils.dart';
import 'package:core/utils/platform_info.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tmail_ui_user/features/home/presentation/home_controller.dart';

class HomeView extends GetWidget<HomeController> {
  const HomeView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    ThemeUtils.setSystemDarkUIStyle();

    if (PlatformInfo.isIOS) {
      return ColoredBox(
        color: AppColor.fannanaCream,
        child: Stack(
          alignment: Alignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => Opacity(
                opacity: value,
                child: Transform.scale(scale: 0.9 + 0.1 * value, child: child),
              ),
              child: SvgPicture.asset(
                controller.imagePaths.icFannanaLogo,
                width: 160,
              ),
            ),
            Positioned(
              bottom: 40,
              child: SafeArea(
                child: Image.asset(
                  controller.imagePaths.icTwakeWorkplace,
                  width: 210,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      color: AppColor.primaryLightColor,
      child: const SizedBox(
        width: 100,
        height: 100,
        child: CupertinoActivityIndicator(),
      ),
    );
  }
}