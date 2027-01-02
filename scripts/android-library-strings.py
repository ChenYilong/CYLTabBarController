#!/usr/bin/env python3
"""
[EN] Writes the Android library's texts that iOS reads from its string tables (badge and plus button accessibility texts,
     the memory warning check) into Android resources, one values-<language> folder per iOS .lproj folder, so both platforms say the same
     thing in every language. Run it after changing CYLTabBarController.bundle/*.lproj; `--check` fails when a file is
     out of date (for CI).
[CN] 把 iOS 从字符串表读取的 Android 库文字（角标与 PlusButton 的无障碍文字、内存警告检查）写入 Android 资源，每个 iOS .lproj 文件夹对应一个
     values-<语言> 文件夹，使两个平台在每种语言中说法一致。修改 CYLTabBarController.bundle/*.lproj 后运行；`--check` 在文件过期时失败（用于 CI）。
"""
import os
import re
import sys
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUNDLE = os.path.join(ROOT, 'CYLTabBarController', 'Resources', 'CYLTabBarController.bundle')
RES = os.path.join(ROOT, 'Example-Android', 'cyltabbar', 'src', 'main', 'res')
FILE = 'cyl_localized_strings.xml'
# [EN] The badge's own strings go to the `:cylbadge` module (docs/Animated-Item-Badge-CrossPlatform.md, step A3), the rest stays in `:cyltabbar`.
# [CN] 角标自己的字符串放入 `:cylbadge` 模块（docs/Animated-Item-Badge-CrossPlatform.md，步骤 A3），其余留在 `:cyltabbar`。
RES_BADGE = os.path.join(ROOT, 'Example-Android', 'cylbadge', 'src', 'main', 'res')
FILE_BADGE = 'cyl_badge_strings.xml'
LPROJ = '.lproj'
BADGE_KEYS = {'cyl_badge_new_content', 'cyl_badge_new_messages', 'cyl_badge_new_lowercase', 'cyl_badge_new_uppercase'}
# [EN] Android resource name -> iOS key. [CN] Android 资源名 -> iOS 键。
STRINGS = {
    'cyl_badge_new_content': '有新内容',
    'cyl_badge_new_messages': '%@ 条新消息',
    'cyl_plus_button': '加号按钮',
    'cyl_more': '更多',
    'cyl_tab_card_menu': '菜单',
    # [EN] The More sheet (docs/More-Sheet.md, "Strings"). [CN] 「更多」面板（docs/More-Sheet.md「Strings」）。
    'cyl_more_sheet_explainer': '拖动手柄调整顺序，线以上的行占用标签栏的位置。',
    'cyl_more_sheet_not_in_bar': '未显示在标签栏',
    'cyl_more_sheet_pinned': '已固定',
    'cyl_more_sheet_restore': '还原顺序',
    'cyl_badge_new_lowercase': 'new',
    'cyl_badge_new_uppercase': 'NEW',
    'cyl_memory_warning_title': '模拟内存警告',
    'cyl_memory_warning_detail': '卸载未选中的 Tab，切换时重新加载',
    'cyl_memory_warning_alert_title': '内存警告',
    'cyl_memory_warning_no_controller': '不在 CYLTabBarController 中，没有可卸载的 Tab。',
    'cyl_memory_warning_disabled': 'unloadsUnselectedViewsOnMemoryWarning = NO，未卸载任何 Tab。',
    'cyl_memory_warning_not_loaded': '未加载',
    'cyl_memory_warning_unloaded': '已卸载',
    'cyl_memory_warning_kept_selected': '保留：当前选中',
    'cyl_memory_warning_kept_should_unload': '保留：shouldUnload 返回 NO',
    'cyl_memory_warning_kept': '保留',
    # [EN] Scroll hiding simulations (issue #13), used by the demo kit. [CN] 滚动隐藏模拟（问题 #13），供示例使用。
    'cyl_scroll_self_test': '自测',
    'cyl_scroll_title_manual': '手动：%@',
    'cyl_scroll_title_real': '实测：%@',
    'cyl_scroll_title_self_test': '自测：依次运行所有自动模拟，报告 PASS / FAIL',
}
# [EN] Texts only Android has (iOS gets them from the system): resource name -> {iOS language: text}. Every language of the bundle
#      needs its own text; a missing or extra one fails, with and without `--check`.
# [CN] 仅 Android 需要的文字（iOS 由系统提供）：资源名 -> {iOS 语言: 文字}。资源包的每种语言都必须有自己的文字；缺少或多余都会报错，
#      无论是否带 `--check`。
ANDROID_ONLY = {
    'cyl_more_sheet_move_up': {
        'en': 'Move up', 'ar': 'نقل لأعلى', 'ca': 'Mou amunt', 'cs': 'Přesunout nahoru',
        'da': 'Flyt op', 'de': 'Nach oben verschieben', 'el': 'Μετακίνηση επάνω', 'es': 'Mover arriba',
        'fi': 'Siirrä ylös', 'fr': 'Déplacer vers le haut', 'he': 'העברה למעלה', 'hi': 'ऊपर ले जाएँ',
        'hr': 'Pomakni gore', 'hu': 'Mozgatás felfelé', 'id': 'Pindahkan ke atas', 'it': 'Sposta su',
        'ja': '上に移動', 'ko': '위로 이동', 'ms': 'Alih ke atas', 'nb': 'Flytt opp',
        'nl': 'Omhoog verplaatsen', 'pl': 'Przenieś w górę', 'pt-BR': 'Mover para cima', 'ro': 'Mutați în sus',
        'ru': 'Переместить вверх', 'sk': 'Posunúť nahor', 'sv': 'Flytta upp', 'th': 'ย้ายขึ้น',
        'tr': 'Yukarı taşı', 'uk': 'Перемістити вгору', 'vi': 'Di chuyển lên', 'zh-Hans': '上移',
        'zh-Hant': '上移',
    },
    'cyl_more_sheet_move_down': {
        'en': 'Move down', 'ar': 'نقل لأسفل', 'ca': 'Mou avall', 'cs': 'Přesunout dolů',
        'da': 'Flyt ned', 'de': 'Nach unten verschieben', 'el': 'Μετακίνηση κάτω', 'es': 'Mover abajo',
        'fi': 'Siirrä alas', 'fr': 'Déplacer vers le bas', 'he': 'העברה למטה', 'hi': 'नीचे ले जाएँ',
        'hr': 'Pomakni dolje', 'hu': 'Mozgatás lefelé', 'id': 'Pindahkan ke bawah', 'it': 'Sposta giù',
        'ja': '下に移動', 'ko': '아래로 이동', 'ms': 'Alih ke bawah', 'nb': 'Flytt ned',
        'nl': 'Omlaag verplaatsen', 'pl': 'Przenieś w dół', 'pt-BR': 'Mover para baixo', 'ro': 'Mutați în jos',
        'ru': 'Переместить вниз', 'sk': 'Posunúť nadol', 'sv': 'Flytta ned', 'th': 'ย้ายลง',
        'tr': 'Aşağı taşı', 'uk': 'Перемістити вниз', 'vi': 'Di chuyển xuống', 'zh-Hans': '下移',
        'zh-Hant': '下移',
    },
}
PAIR = re.compile(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";', re.M)


def folder(language):
    """[EN] values-<qualifier> of an iOS language: BCP 47 form, e.g. b+zh+Hans. [CN] iOS 语言对应的 values-<限定符>：BCP 47 形式，如 b+zh+Hans。"""
    return 'values' if language == 'en' else 'values-b+' + language.replace('-', '+')


def android_text(text):
    """[EN] %@ -> %1$s, %n$@ -> %n$s; quotes and apostrophes escaped. [CN] %@ -> %1$s，%n$@ -> %n$s；转义引号与撇号。"""
    count = [0]

    def placeholder(match):
        count[0] += 1
        return '%' + (match.group(1) or str(count[0])) + '$s'

    text = re.sub(r'%(?:(\d+)\$)?@', placeholder, text.replace('\\"', '"'))
    return escape(text).replace("'", "\\'").replace('"', '\\"')


def languages():
    return [name[:-len(LPROJ)] for name in sorted(os.listdir(BUNDLE)) if name.endswith(LPROJ) and not name.startswith('._')]


def android_only_errors():
    wanted = set(languages())
    for resource, texts in ANDROID_ONLY.items():
        for language in sorted(wanted - set(texts)):
            yield f'error: ANDROID_ONLY {resource} has no text for {language}'
        for language in sorted(set(texts) - wanted):
            yield f'error: ANDROID_ONLY {resource} has a text for {language}, which the bundle does not have'


def missing_errors():
    for language in languages():
        path = os.path.join(BUNDLE, language + LPROJ, 'CYLTabBarController.strings')
        table = dict(PAIR.findall(open(path, encoding='utf-8').read()))
        for key in sorted(set(STRINGS.values()) - set(table)):
            yield f'error: {language}.lproj has no text for "{key}"'


def string_lines(table, language, wanted):
    """[EN] The <string> lines of one resource file. [CN] 一个资源文件的 <string> 行。"""
    texts = [(resource, table[key]) for resource, key in STRINGS.items() if wanted(resource)]
    texts += [(resource, only[language]) for resource, only in ANDROID_ONLY.items() if wanted(resource)]
    return ['    <string name="%s">%s</string>' % (resource, android_text(text)) for resource, text in texts]


def files():
    for language in languages():
        name = language + LPROJ
        table = dict(PAIR.findall(open(os.path.join(BUNDLE, name, 'CYLTabBarController.strings'), encoding='utf-8').read()))
        for res_root, file_name, wanted in ((RES, FILE, lambda r: r not in BADGE_KEYS), (RES_BADGE, FILE_BADGE, lambda r: r in BADGE_KEYS)):
            lines = ['<?xml version="1.0" encoding="utf-8"?>',
                     '<!-- Generated by scripts/android-library-strings.py from CYLTabBarController.bundle/%s. Do not edit. -->' % name,
                     '<!-- 由 scripts/android-library-strings.py 根据 CYLTabBarController.bundle/%s 生成，请勿手动修改。 -->' % name,
                     '<resources>']
            lines += string_lines(table, language, wanted)
            lines += ['</resources>', '']
            yield os.path.join(res_root, folder(language), file_name), '\n'.join(lines)


def keys_file():
    """[EN] The iOS key of each Android text, for `CYLLocalizedString(context, key)`: two parallel arrays (the keys, the resource names). [CN] 每条 Android 文字对应的 iOS 键，供 `CYLLocalizedString(context, key)` 使用：两个平行数组（键、资源名）。"""
    lines = ['<?xml version="1.0" encoding="utf-8"?>',
             '<!-- Generated by scripts/android-library-strings.py from its STRINGS table. Do not edit. -->',
             '<!-- 由 scripts/android-library-strings.py 根据其 STRINGS 表生成，请勿手动修改。 -->',
             '<resources>']
    for array, values in (('cyl_localized_keys', list(STRINGS.values())), ('cyl_localized_resources', list(STRINGS))):
        lines.append('    <string-array name="%s" translatable="false">' % array)
        lines += ['        <item>%s</item>' % escape(value).replace("'", "\\'") for value in values]
        lines.append('    </string-array>')
    lines += ['</resources>', '']
    return os.path.join(RES, 'values', 'cyl_localized_keys.xml'), '\n'.join(lines)


def main():
    errors = list(android_only_errors()) + list(missing_errors())
    if errors:
        print('\n'.join(errors))
        return 1
    stale = []
    for path, text in list(files()) + [keys_file()]:
        current = open(path, encoding='utf-8').read() if os.path.exists(path) else None
        if current == text:
            continue
        if '--check' in sys.argv:
            stale.append(path)
            continue
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8') as file:
            file.write(text)
    for path in stale:
        print(f'error: {os.path.relpath(path, ROOT)} is out of date: run scripts/android-library-strings.py')
    if '--check' not in sys.argv:
        print('Wrote the Android library strings from CYLTabBarController.bundle.')
    return 1 if stale else 0


if __name__ == '__main__':
    sys.exit(main())
