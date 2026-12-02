import 'package:tmail_ui_user/features/login/domain/model/company_server_login_info.dart';
import 'package:tmail_ui_user/features/login/presentation/login_form_type.dart';
import 'package:tmail_ui_user/main/deep_links/sign_in_deep_link_data.dart';
import 'package:tmail_ui_user/main/routes/router_arguments.dart';

class LoginArguments extends RouterArguments {

  final LoginFormType loginFormType;
  final CompanyServerLoginInfo? loginInfo;
  final SignInDeepLinkData? signInDeepLinkData;

  LoginArguments(this.loginFormType, {this.loginInfo, this.signInDeepLinkData});

  @override
  List<Object?> get props => [loginFormType, loginInfo, signInDeepLinkData];
}