abstract class AbstractPreferencesRobot {
  /// Taps the reveal control enough times to enable the experimental
  /// preferences, then verifies the target preference tile (whose key is the
  /// localized title, e.g. `ValueKey('Delegation')`) is on screen. Retries
  /// with a fresh tap window when a sequence fails to reveal.
  Future<void> ensureDelegationPreferenceReady({required String optionTitle});

  Future<void> togglePreferenceOption(String title);
  Future<void> expectPreferenceOption(String title, {required bool switchedOn});
}
