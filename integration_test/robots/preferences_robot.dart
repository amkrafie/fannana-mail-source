import 'package:core/presentation/views/button/multi_click_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/preferences/preferences_view.dart';

import '../base/core_robot.dart';
import 'abstract/abstract_preferences_robot.dart';

abstract class PreferencesRobot extends CoreRobot
    implements AbstractPreferencesRobot {
  PreferencesRobot(super.$);

  static const _revealTapCount = 7;
  static const _maxRevealAttempts = 4;

  @override
  Future<void> ensureDelegationPreferenceReady({
    required String optionTitle,
  }) async {
    // MultiClickWidget resets its counter when two consecutive taps land more
    // than 2 s apart, and on the loaded CI runner a single noSettle tap cycle
    // can stretch past that window, so one seven-tap sequence is not
    // guaranteed to fire the reveal (CI symptom: the tile never appears and a
    // later wait times out). Each attempt therefore runs a fresh tap window
    // and then verifies the target tile actually appeared; once the reveal is
    // saved it persists (SharedPreferences), so repeated attempts only
    // re-check. Tapping after a successful reveal is harmless: the reveal
    // action just re-saves the same flag.
    //
    // The tile is looked for the way every other step here finds it: by
    // scrolling the Preferences list to it (_bringPreferenceOnScreen). The
    // list builds only the rows in view, so a bare `exists` check missed a
    // revealed tile below the fold and failed every delegation test (CI on
    // fcf70fcd: 10 of 10, «no "Delegation" tile appeared»).
    for (var attempt = 1; attempt <= _maxRevealAttempts; attempt++) {
      for (var tap = 0; tap < _revealTapCount; tap++) {
        await $(MultiClickWidget).tap(settlePolicy: SettlePolicy.noSettle);
      }
      await $.pumpAndSettle();
      try {
        await _bringPreferenceOnScreen(optionTitle);
        return;
      } catch (_) {
        // Not revealed yet (or not built): another tap window.
      }
    }
    throw StateError(
      'ensureDelegationPreferenceReady: no "$optionTitle" tile appeared in '
      'Settings > Preferences after $_maxRevealAttempts reveal attempts '
      '($_revealTapCount taps each). Either the experimental-preferences '
      'reveal never fired or the option is unavailable for this session.',
    );
  }

  @override
  Future<void> togglePreferenceOption(String title) async {
    await _bringPreferenceOnScreen(title);
    await $(ValueKey(title)).tap();
  }

  @override
  Future<void> expectPreferenceOption(
    String title, {
    required bool switchedOn,
  }) async {
    final key = switchedOn
        ? 'setting_option_switch_on'
        : 'setting_option_switch_off';
    await _bringPreferenceOnScreen(title);
    await $(ValueKey(title)).$(ValueKey(key)).waitUntilVisible();
  }

  // Without a view, scrollTo drives the first Scrollable on screen (the settings menu).
  Future<void> _bringPreferenceOnScreen(String title) async {
    await $(ValueKey(title)).scrollTo(
      view: find
          .descendant(
            of: find.byType(PreferencesView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
}
