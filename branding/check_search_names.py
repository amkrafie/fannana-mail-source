#!/usr/bin/env python3
"""Checks that the app is findable by its Arabic and its English name.

iOS search matches the home-screen name in the phone's language only
(ios/Runner/<lang>.lproj/InfoPlist.strings), and the other language through
the Core Spotlight item AppDelegate.swift indexes from Info.plist
FannanaSearchKeywords. Android launchers search the label in the phone's
language (values/ Arabic, values-en/ English strings.xml), and launchers that search
shortcuts find res/xml/shortcuts.xml, on every launcher alias.

Run from the repository root: python3 branding/check_search_names.py
"""
import plistlib
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EN, AR = 'Fannana Mail', 'بريد فنانة'
A = '{http://schemas.android.com/apk/res/android}'
problems = []


def need(ok, what):
    if not ok:
        problems.append(what)


info = plistlib.loads((ROOT / 'ios/Runner/Info.plist').read_bytes())
need(info.get('CFBundleDisplayName') == AR, 'Info.plist: the base name is the Arabic one')
keywords = info.get('FannanaSearchKeywords') or []
need(EN in keywords and AR in keywords, 'Info.plist FannanaSearchKeywords: both names')
need(any(re.search(r'[؀-ۿ]', k) for k in keywords) and any(re.search(r'[A-Za-z]', k) for k in keywords), 'keywords in both scripts')
for lang in ('en', 'ar', 'fr', 'ru', 'vi'):
    f = ROOT / f'ios/Runner/{lang}.lproj/InfoPlist.strings'
    want = EN if lang == 'en' else AR  # English on English phones, Arabic on every other
    text = f.read_text() if f.exists() else ''
    need(f'"CFBundleDisplayName" = "{want}";' in text and f'"CFBundleName" = "{want}";' in text, f'{f.relative_to(ROOT)}: {want}')
pbx = (ROOT / 'ios/Runner.xcodeproj/project.pbxproj').read_text()
need(re.search(r'knownRegions = \([^)]*\bar,', pbx) is not None, 'pbxproj: ar is a known region')
need(len(re.findall(r'path = \w+\.lproj/InfoPlist\.strings;', pbx)) == 5, 'pbxproj: the five InfoPlist.strings')
need('InfoPlist.strings in Resources */,' in pbx, 'pbxproj: InfoPlist.strings in the Runner resources')
delegate = (ROOT / 'ios/Runner/AppDelegate.swift').read_text()
need('FannanaSearchKeywords' in delegate and 'indexSearchableItems' in delegate, 'AppDelegate indexes the app for search')

res = ROOT / 'android/app/src/main/res'
label = lambda f: ET.parse(res / f).getroot().find("string[@name='app_name']").text
need(label('values/strings.xml') == AR, 'values/strings.xml app_name is Arabic')
need(label('values-en/strings.xml') == EN, 'values-en/strings.xml app_name is English')
both = ET.parse(res / 'values/strings.xml').getroot().find("string[@name='app_search_names']")
need(both is not None and EN in both.text and AR in both.text, 'app_search_names carries both names')
manifest = ET.parse(ROOT / 'android/app/src/main/AndroidManifest.xml').getroot()
aliases = manifest.findall('.//activity-alias')
need(len(aliases) > 0, 'launcher aliases exist')
for a in aliases:
    name = a.get(A + 'name')
    need(a.get(A + 'label') == '@string/app_name', f'{name}: label')
    need(any(m.get(A + 'name') == 'android.app.shortcuts' for m in a.findall('meta-data')), f'{name}: search shortcut')

if problems:
    print('search names: ' + '; '.join(problems))
    sys.exit(1)
print(f'search names: ok ({len(keywords)} keywords, {len(aliases)} launcher aliases)')
