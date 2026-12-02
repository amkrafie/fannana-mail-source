import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/app_icon/app_icon_catalog.dart';

/// The picker, iOS and Android must agree on the icons: an id the picker
/// offers without its native icon would fail to switch on the phone. All of
/// them are written by branding/make_app_icons.py; rerun it if this fails.
void main() {
  final ids = [for (final option in appIconOptions) option.id];

  test('30 icons, each named, the default among them', () {
    expect(ids.length, 30);
    expect(ids.toSet().length, ids.length);
    expect(ids, contains(defaultAppIconId));
    for (final option in appIconOptions) {
      expect(option.id, '${option.mark}-${option.colour}');
      expect(appIconMarkNames[option.mark], isNotNull, reason: option.mark);
      expect(appIconColourNames[option.colour], isNotNull, reason: option.colour);
    }
  });

  test('every icon has its picture in the picker', () {
    for (final option in appIconOptions) {
      expect(File(option.asset).existsSync(), isTrue, reason: option.asset);
    }
  });

  test('iOS has an alternate icon set for every icon but the default', () {
    for (final id in ids) {
      final set = File('ios/Runner/Assets.xcassets/AppIcon-$id.appiconset/Contents.json');
      expect(set.existsSync(), id != defaultAppIconId, reason: id);
    }
  });

  test('Android has one launcher alias per icon, only the default enabled', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final aliases = RegExp(r'<activity-alias\s+android:name="\.Icon_(\w+)"[^>]*android:enabled="(true|false)"')
      .allMatches(manifest)
      .map((m) => (m.group(1)!, m.group(2) == 'true'))
      .toList();
    expect(aliases.map((a) => a.$1).toList(), [for (final id in ids) id.replaceAll('-', '_')]);
    expect(aliases.where((a) => a.$2).map((a) => a.$1).toList(), [defaultAppIconId.replaceAll('-', '_')]);
    // The launcher entry is the aliases', never MainActivity's own.
    expect('category.LAUNCHER'.allMatches(manifest).length, ids.length);
  });
}
