#!/usr/bin/env python3
"""Convert tab bar configuration files to and from Firebase Remote Config.

[EN] docs/Configuration-File.md, "Firebase Remote Config". Turns a configuration file (JSON, property list or TOML: the
     formats Python's standard library reads) into what Remote Config takes, and back:
     - a Remote Config template JSON (`{"parameters": {...}}`, the shape the console's "Publish from a file" and the REST
       API use), one parameter per top-level key: a scalar as STRING / NUMBER / BOOLEAN, a nested value as JSON holding
       exactly the JSON the `.json` file has under that key (`--whole` puts the whole file in one JSON parameter,
       `CYLTabBarConfiguration`);
     - an Android defaults file (`res/xml/remote_config_defaults.xml`, for `setDefaultsAsync(R.xml.…)`);
     - an iOS defaults property list (for `setDefaults(fromPlist:)`).
     Each output reads back, through the library (`+configurationWithContentsOfFile:error:`, `CYLTabBarConfigurationParser`
     on Android) or through `to-config` here, into the same dictionary as the input. The checks follow Remote Config's
     quotas (firebase.google.com/docs/remote-config/parameters): at most 3,000 parameters, keys of at most 256 characters
     that start with a letter or an underscore and hold only letters, digits and underscores, and at most 1,000,000
     characters across all values. Python 3 standard library only.
[CN] docs/Configuration-File.md，“Firebase Remote Config”。把配置文件（JSON、属性列表或 TOML：Python 标准库能读取的格式）转换为 Remote Config
     使用的文件，也可以转换回来：
     - Remote Config 模板 JSON（`{"parameters": {...}}`，即控制台“从文件发布”与 REST API 使用的格式），每个顶层 key 一个参数：标量为
       STRING / NUMBER / BOOLEAN，嵌套的值为 JSON，内容与 `.json` 文件中该 key 下的 JSON 完全相同（`--whole` 把整个文件放进一个 JSON 参数
       `CYLTabBarConfiguration`）；
     - Android 默认值文件（`res/xml/remote_config_defaults.xml`，用于 `setDefaultsAsync(R.xml.…)`）；
     - iOS 默认值属性列表（用于 `setDefaults(fromPlist:)`）。
     每种输出都可以通过本库（`+configurationWithContentsOfFile:error:`、Android 的 `CYLTabBarConfigurationParser`）或这里的 `to-config`
     读取回与输入相同的字典。检查遵循 Remote Config 的配额（firebase.google.com/docs/remote-config/parameters）：最多 3,000 个参数，key 最长
     256 个字符、以字母或下划线开头且只包含字母、数字与下划线，所有值合计最多 1,000,000 个字符。仅使用 Python 3 标准库。

Usage 用法:
    python3 scripts/remote-config.py to-template Example-Shared/Configurations/cyl_tabbar_configuration.json -o template.json
    python3 scripts/remote-config.py to-template --whole tabbar.toml -o template.json
    python3 scripts/remote-config.py to-defaults-xml tabbar.json -o app/src/main/res/xml/remote_config_defaults.xml
    python3 scripts/remote-config.py to-defaults-plist tabbar.json -o RemoteConfigDefaults.plist
    python3 scripts/remote-config.py to-config template.json -o tabbar.json     # also a defaults .xml or .plist
    python3 scripts/remote-config.py --self-test                                # round trips of the sample files
"""

import argparse
import contextlib
import io
import json
import math
import os
import plistlib
import re
import sys
import tomllib
import tempfile
import xml.etree.ElementTree as ElementTree

WHOLE_CONFIGURATION_KEY = "CYLTabBarConfiguration"
PARAMETER_PREFIX = "CYL"
# [EN] The parameters whose value is a list or a dictionary and never text: broken JSON in one of them is an error also when it is typed
#      STRING. The same names as the library's `containerKeys` (iOS) and `CONTAINER_KEYS` (Android).
# [CN] 值为列表或字典、绝不是文本的参数：其中损坏的 JSON 即使标为 STRING 也是错误。与本库的 `containerKeys`（iOS）和 `CONTAINER_KEYS`（Android）名称相同。
CONTAINER_KEYS = frozenset((
    "CYLTabBarControllerTabBarItemsAttributes", "CYLTabBarControllerThemes", "CYLTabBarControllerPlusButton",
    "CYLTabBarControllerConfigurationVersion", "CYLTabBarManifest", "CYLTabBarControllerPageLookupOrder",
    "CYLTabBarControllerLoginRequiredTabBarItemIdentifiers", "CYLTabBarControllerKeepsLoadedTabBarItemIdentifiers",
))
MAXIMUM_PARAMETERS = 3000
MAXIMUM_KEY_LENGTH = 256
MAXIMUM_VALUE_CHARACTERS = 1_000_000
KEY_PATTERN = re.compile(r"^[A-Za-z_]\w*$", re.ASCII)
# [EN] Geometry strings ("{0, -2}") start with "{" but are not JSON. [CN] 几何字符串（"{0, -2}"）以 "{" 开头但不是 JSON。
GEOMETRY = re.compile(r"^\{\s*-?[0-9.]+(\s*,\s*-?[0-9.]+)*\s*\}$")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAMPLES = os.path.join(ROOT, "Example-Shared", "Configurations")
PLIST_EXTENSION = ".plist"
JSON_EXTENSION = ".json"


class ConversionError(Exception):
    """[EN] A file that cannot be converted, with the reason. [CN] 无法转换的文件及原因。"""


def checked_path(path, must_exist):
    """[EN] `path` resolved (symbolic links and `..` followed), and inside this repository, the current folder or the temporary
    folder, so that an argument written by a person or by an agent cannot reach another place; an existing file when `must_exist`.
    [CN] 解析后的 `path`（跟随符号链接与 `..`），必须位于本仓库、当前目录或临时目录之内，因此由人或 agent 写出的参数无法到达其他位置；
    `must_exist` 时必须是已存在的文件。"""
    resolved = os.path.realpath(path)
    # [EN] UNVERIFIED (written 2026-12-06, never run): the current folder counts only when it is not a filesystem root or the home folder. [CN] 未验证（2026-12-06 编写，未运行）：当前目录只有在不是文件系统根目录或主目录时才算。
    here = os.path.realpath(os.getcwd())
    folders = [ROOT, tempfile.gettempdir()]
    if os.path.dirname(here) != here and here != os.path.realpath(os.path.expanduser("~")):
        folders.append(here)
    allowed = {os.path.normcase(os.path.realpath(folder)) for folder in folders}
    if not any(os.path.normcase(resolved).startswith(folder + os.sep) for folder in allowed):
        raise ConversionError(f"{path}: outside this repository, the current folder and the temporary folder")
    if must_exist and not os.path.isfile(resolved):
        raise ConversionError(f"{path}: no such file")
    return resolved


# MARK: - Reading configuration files 读取配置文件

def read_configuration(path):
    """[EN] A configuration file as a dictionary (JSON, property list, TOML). [CN] 将配置文件读取为字典（JSON、属性列表、TOML）。"""
    extension = os.path.splitext(path)[1].lower()
    with open(checked_path(path, True), "rb") as handle:
        data = handle.read()
    try:
        if extension == PLIST_EXTENSION:
            value = plistlib.loads(data)
        elif extension == ".toml":
            value = tomllib.loads(data.decode("utf-8"))
        elif extension == JSON_EXTENSION:
            value = json.loads(data.decode("utf-8-sig"))
        else:
            raise ConversionError(f"{path}: use a .json, .plist or .toml file (other formats: convert them to JSON "
                                  "first, e.g. with the Example's \"export\" row)")
    except ValueError as error:  # [EN] also plistlib.InvalidFileException and tomllib.TOMLDecodeError. [CN] 也包括它们。
        raise ConversionError(f"{path}: {error}") from error
    if not isinstance(value, dict) or not value:
        raise ConversionError(f"{path}: the top level must be a non-empty dictionary")
    return value


# MARK: - Parameters 参数

def json_text(value):
    """[EN] Compact JSON, as a Remote Config value. [CN] 紧凑的 JSON，作为 Remote Config 的值。"""
    try:
        return json.dumps(value, ensure_ascii=False, separators=(",", ":"), sort_keys=False, allow_nan=False)
    except ValueError as error:
        # [EN] TOML `nan` and `inf` have no JSON form ("NaN" and "Infinity" are not JSON). [CN] TOML 的 `nan` 与 `inf` 没有 JSON 写法（"NaN" 与 "Infinity" 不是 JSON）。
        raise ConversionError("a number that is not finite (nan, inf) cannot be a Remote Config value") from error


def parameter(value):
    """[EN] (string value, Remote Config value type) of one configuration value. [CN] 一个配置值对应的（字符串值，Remote Config 值类型）。"""
    if isinstance(value, bool):
        return ("true" if value else "false"), "BOOLEAN"
    if isinstance(value, (int, float)):
        return json_text(value), "NUMBER"
    if isinstance(value, str):
        return value, "STRING"
    if isinstance(value, (dict, list)):
        return json_text(value), "JSON"
    raise ConversionError(f"a {type(value).__name__} value cannot be a Remote Config parameter (dates and data are not "
                          "configuration values)")


# [EN] The keys that hold a geometry value, and how many numbers it has: an inset has 4 (top, left, bottom, right), an
#      offset or a size has 2. A string is only read as a geometry for these keys, so a title such as "{1}" stays text.
# [CN] 几何值所在的 key 及数字个数：内边距 4 个（上、左、下、右），偏移与尺寸 2 个。只有这些 key 的字符串才按几何值读取，因此 "{1}" 这样的标题仍是文本。
GEOMETRY_KEYS = (
    (re.compile(r"^CYLTabBar(Controller|Item)?Image(Insets)$"), 4),
    (re.compile(r"^CYLTabBar(Controller|Item)?(Title|Image)PositionAdjustment$"), 2),
    (re.compile(r"^CYLTabBar(Item)?(ImageURL|Lottie|Animation|PAG|Rive|GIF)Size$"), 2),
    # [EN] Badges (docs/Configuration-File.md, "Setting badges at initialization"): the skin's badge offset, and the offset, smallest size and
    #      text insets inside `CYLTabBarItemBadgeAttributes`. A badge text such as "12" is not a geometry and stays a string.
    # [CN] 角标（docs/Configuration-File.md，“初始化时指定角标”）：皮肤的角标偏移，以及 `CYLTabBarItemBadgeAttributes` 中的偏移、最小尺寸与文字内边距。
    #      "12" 这样的角标文字不是几何值，保持字符串。
    (re.compile(r"^(CYLTabBarItemBadgePositionAdjustment|centerOffset|minimumSize)$"), 2),
    (re.compile(r"^contentInsets$"), 4),
)

# [EN] A configuration with every badge key, checked by --self-test besides the sample files. [CN] 含所有角标键的配置，--self-test 在示例文件之外也检查它。
BADGE_SAMPLE = {
    "CYLTabBarControllerBadgeAnimationType": "scale",
    "CYLTabBarItemBadgeBackgroundColor": "#FF9500",
    "CYLTabBarItemBadgePositionAdjustment": "{2, -2}",
    "CYLTabBarControllerTabBarItemsAttributes": [
        {"CYLTabBarItemTitle": "Home", "CYLTabBarItemIdentifier": "home", "CYLTabBarItemBadgeValue": "dot"},
        {"CYLTabBarItemTitle": "Message", "CYLTabBarItemIdentifier": "message", "CYLTabBarItemBadgeValue": "12",
         "CYLTabBarItemBadgeAttributes": {"color": "#FF3B30", "maximumNumber": 99, "centerOffset": "{2, -2}",
                                          "minimumSize": "{18, 18}", "contentInsets": "{1, 4, 1, 4}"}},
    ],
    "CYLTabBarControllerPlusButton": {"CYLTabBarItemImage": "system:plus", "CYLTabBarItemBadgeValue": "NEW"},
}


# [EN] Top-level scalars of every kind (no sample file has a top-level number or boolean), checked by --self-test. [CN] 各种顶层标量（示例文件中没有顶层数字或布尔值），由 --self-test 检查。
SCALAR_SAMPLE = {
    "CYLTabBarControllerTabBarItemAnimationSpeed": 1.5,
    "CYLTabBarControllerShowsAllTabs": True,
    "CYLTabBarControllerSwipeToSwitchTab": False,
    "CYLTabBarControllerConfigurationVersion": 12,
    "CYLTabBarControllerStyleType": "flatDesign",
    "CYLTabBarControllerTabBarItemsAttributes": [{"CYLTabBarItemTitle": "[New] Home", "CYLTabBarItemIdentifier": "home"}],
}


BRACKET_TEXT = "[Beta]"
STYLE_KEY = "CYLTabBarControllerStyleType"


def string_rule_problems():
    """[EN] What is wrong with the STRING rules of `decoded`, which the library shares: valid JSON text is parsed also when typed
    STRING, bracket text typed STRING stays text, without a type it is an error that names the parameter, and a defaults XML types
    its scalars. [CN] `decoded` 的 STRING 规则（与本库相同）有什么问题：合法的 JSON 文本即使标为 STRING 也会解析，标为 STRING 的方括号文本保持文本，
    没有类型时是带参数名的错误，默认值 XML 会为标量确定类型。"""
    problems = []
    # [EN] The reader warns about bracket text typed STRING; that warning is expected here and kept out of the self-test's output. [CN] 读取器会对标为 STRING 的方括号文本给出警告；这里属于预期，不输出到自测结果中。
    with contextlib.redirect_stderr(io.StringIO()):
        typed = configuration_from_values({"CYLTabBarControllerContext": "[1,2]", STYLE_KEY: BRACKET_TEXT},
                                          {"CYLTabBarControllerContext": "STRING", STYLE_KEY: "STRING"})
    if typed != {"CYLTabBarControllerContext": [1, 2], STYLE_KEY: BRACKET_TEXT}:
        problems.append(f"  FAIL STRING rule: {typed!r}")
    try:
        configuration_from_values({STYLE_KEY: BRACKET_TEXT})
        problems.append("  FAIL untyped bracket text was accepted")
    except ConversionError as error:
        if STYLE_KEY not in str(error):
            problems.append("  FAIL the error for untyped bracket text does not name the parameter")
    # [EN] As the libraries type them: leading zeros, a plus sign and hex are numbers; text and a value that is not finite stay text.
    # [CN] 与本库的类型转换相同：前导零、加号与十六进制都是数字；文本与非有限的值保持文本。
    typeless = configuration_from_values({"CYLA": "12", "CYLB": "TRUE", "CYLC": "1.5", "CYLD": "012", "CYLE": "text", "CYLF": "1e999",
                                          "CYLG": "0x10", "CYLH": "+3", "CYLI": "-.5", "CYLJ": "1.2.3", "CYLK": "-0x1"}, typeless=True)
    if typeless != {"CYLA": 12, "CYLB": True, "CYLC": 1.5, "CYLD": 12, "CYLE": "text", "CYLF": "1e999",
                    "CYLG": 16, "CYLH": 3, "CYLI": -0.5, "CYLJ": "1.2.3", "CYLK": -1}:
        problems.append(f"  FAIL defaults XML scalars: {typeless!r}")
    problems += [problem for problem in map(refused_value_problem, REFUSED_VALUES) if problem]
    malformed_checks, malformed = malformed_input_problems()
    # [EN] The 3 checks above, one per refused value, and the malformed inputs. [CN] 上面的 3 项检查、每个被拒绝的值一项，以及格式错误的输入。
    return 3 + len(REFUSED_VALUES) + malformed_checks, problems + malformed


# [EN] (key, value, valueType) the reader must refuse with an error that names the key: a tab list cut short typed STRING, and NUMBER or
#      BOOLEAN text that is not one. [CN] 读取时必须拒绝、且错误中带有键名的（键，值，valueType）：标为 STRING 的被截断 Tab 列表，以及不是数字或布尔值的 NUMBER / BOOLEAN 文本。
REFUSED_VALUES = (
    ("CYLTabBarControllerTabBarItemsAttributes", '[{"CYLTabBarItemIdentifier":"home"', "STRING"),
    ("CYLTabBarControllerThemes", '{"classic": ', "STRING"),
    ("CYLTabBarControllerTabBarItemAnimationSpeed", "NaN", "NUMBER"),
    ("CYLTabBarControllerTabBarItemAnimationSpeed", "Infinity", "NUMBER"),
    ("CYLTabBarControllerTabBarItemAnimationSpeed", "[1]", "NUMBER"),
    ("CYLTabBarControllerTabBarItemAnimationSpeed", "true", "NUMBER"),
    ("CYLTabBarControllerShowsAllTabs", "yes", "BOOLEAN"),
)


def refused_value_problem(case):
    """[EN] Why the value of `case` was not refused with an error that names its key, or None. [CN] `case` 的值为什么没有被带键名的错误拒绝；没有问题时为 None。"""
    key, value, value_type = case
    try:
        configuration_from_values({key: value}, {key: value_type})
        return f"  FAIL {value!r} typed {value_type} was accepted for {key}"
    except ConversionError as error:
        return None if key in str(error) else f"  FAIL the error for {value!r} typed {value_type} does not name {key}"


def malformed_template_problem(broken):
    """[EN] Why reading the malformed template `broken` did not end in a ConversionError, or None. [CN] 读取格式错误的模板 `broken` 为什么没有得到 ConversionError；没有问题时为 None。"""
    # [EN] A file of this run's own, so two self-tests at once do not write and delete each other's. [CN] 本次运行自己的文件，两个同时进行的自测不会互相写入或删除。
    descriptor, path = tempfile.mkstemp(prefix="cyl-remote-config-self-test-", suffix=JSON_EXTENSION)
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as handle:
            handle.write(broken)
        read_remote_config_file(path)
        return f"  FAIL the malformed template {broken} was accepted"
    except ConversionError:
        return None
    except (ValueError, TypeError, AttributeError, KeyError) as error:  # [EN] a traceback instead of a reason. [CN] 得到的是调用栈而不是原因。
        return f"  FAIL the malformed template {broken} raised {type(error).__name__}"
    finally:
        if os.path.exists(path):
            os.remove(path)


def malformed_input_problems():
    """[EN] Malformed templates, a geometry look-alike and a number that is not finite: each must end in a reason or stay text.
    [CN] 格式错误的模板、形似几何值的文本、非有限数字：都必须得到原因或保持文本。"""
    templates = ('{"parameters": []}', '{"parameters": {"CYLA": 1}}', '[]')
    problems = [problem for problem in map(malformed_template_problem, templates) if problem]
    if native_geometry("{1.2.3}", "CYLTabBarControllerImageInsets") != "{1.2.3}":
        problems.append("  FAIL {1.2.3} did not stay text")
    try:
        json_text(float("nan"))
        problems.append("  FAIL nan was written")
    except ConversionError:
        pass
    # [EN] The templates, the geometry look-alike and nan. [CN] 各模板、形似几何值的文本与 nan。
    return len(templates) + 2, problems


def badge_sample_problems():
    """[EN] What is wrong with BADGE_SAMPLE as Remote Config parameters: the badge text "12" must stay a JSON string, the offsets become
    arrays. [CN] BADGE_SAMPLE 作为 Remote Config 参数时的问题：角标文字 "12" 必须保持 JSON 字符串，偏移变为数组。"""
    problems = []
    items = json.loads(parameters_of(BADGE_SAMPLE)["CYLTabBarControllerTabBarItemsAttributes"][0])
    if items[1].get("CYLTabBarItemBadgeValue") != "12":
        problems.append("  FAIL badge sample: the badge text \"12\" did not stay a string")
    if items[1]["CYLTabBarItemBadgeAttributes"].get("centerOffset") != [2, -2]:
        problems.append("  FAIL badge sample: centerOffset did not become [2, -2]")
    if parameters_of(BADGE_SAMPLE)["CYLTabBarItemBadgePositionAdjustment"] != ("[2,-2]", "JSON"):
        problems.append("  FAIL badge sample: the skin's badge offset did not become a JSON array")
    return problems


def native_geometry(value, key=None):
    """[EN] `value` with each geometry string ("{0, -2}") of a geometry key turned into the JSON array Remote Config's JSON type holds
    ([0, -2]); everything else is kept. The library reads both forms (the string form is for old files). Applied to the
    nested values too (the tab items, the themes).
    [CN] 把几何 key 中的每个几何字符串（"{0, -2}"）转换为 Remote Config 的 JSON 类型所存的 JSON 数组（[0, -2]），其余保持不变。
    本库两种写法都能读取（字符串写法供旧文件使用）。嵌套的值（Tab 项、主题）同样转换。"""
    if isinstance(value, dict):
        return {name: native_geometry(item, name) for name, item in value.items()}
    if isinstance(value, list):
        return [native_geometry(item, key) for item in value]
    if isinstance(value, str) and key and GEOMETRY.match(value.strip()):
        count = next((expected for pattern, expected in GEOMETRY_KEYS if pattern.match(key)), None)
        try:
            numbers = [float(part) for part in value.strip().strip("{}").split(",")]
        except ValueError:
            # [EN] "{1.2.3}": the pattern lets it through, and it is not a number list; kept as text. [CN] "{1.2.3}"：能通过该模式，但不是数字列表；保持文本。
            return value
        if count == len(numbers):
            return [int(number) if number == int(number) else number for number in numbers]
    return value


def parameters_of(configuration, whole=False):
    """[EN] The parameters ({key: (value, type)}) of a configuration, checked against Remote Config's quotas. Geometry
    strings become JSON arrays (`native_geometry`). [CN] 配置对应的参数（{key: (值, 类型)}），并按 Remote Config 的配额检查；
    几何字符串转换为 JSON 数组（`native_geometry`）。"""
    configuration = {key: native_geometry(value, key) for key, value in configuration.items()}
    if whole:
        result = {WHOLE_CONFIGURATION_KEY: (json_text(configuration), "JSON")}
    else:
        result = {}
        for key, value in configuration.items():
            if not key.startswith(PARAMETER_PREFIX):
                raise ConversionError(f"\"{key}\" is not read from Remote Config (only {PARAMETER_PREFIX}… keys are); "
                                      "use --whole to keep it")
            result[key] = parameter(value)
    for key in result:
        if not KEY_PATTERN.match(key) or len(key) > MAXIMUM_KEY_LENGTH:
            raise ConversionError(f"\"{key}\" is not a valid Remote Config key (a letter or \"_\" first, then letters, "
                                  f"digits and \"_\", at most {MAXIMUM_KEY_LENGTH} characters); use --whole")
    if len(result) > MAXIMUM_PARAMETERS:
        raise ConversionError(f"{len(result)} parameters, more than Remote Config's {MAXIMUM_PARAMETERS}")
    characters = sum(len(value) for value, _ in result.values())
    if characters > MAXIMUM_VALUE_CHARACTERS:
        raise ConversionError(f"{characters} characters of values, more than Remote Config's "
                              f"{MAXIMUM_VALUE_CHARACTERS} per project")
    return result


# MARK: - Writing 写入

def template_json(configuration, whole=False):
    """[EN] A Remote Config template (the REST API / console file shape). [CN] Remote Config 模板（REST API / 控制台文件格式）。"""
    parameters = {key: {"defaultValue": {"value": value}, "valueType": value_type}
                  for key, (value, value_type) in parameters_of(configuration, whole).items()}
    return json.dumps({"parameters": parameters}, ensure_ascii=False, indent=2) + "\n"


def defaults_xml(configuration, whole=False):
    """[EN] An Android `remote_config_defaults.xml`. [CN] Android 的 `remote_config_defaults.xml`。"""
    root = ElementTree.Element("defaultsMap")
    for key, (value, value_type) in parameters_of(configuration, whole).items():
        # [EN] A defaults XML holds strings only, so the library types each by its look. [CN] 默认值 XML 只保存字符串，本库按外观为每个值确定类型。
        if value_type == "STRING" and (not isinstance(typed_scalar(value), str) or (value.strip()[:1] in ("{", "[") and not GEOMETRY.match(value.strip()))):
            print(f"remote-config.py: warning: \"{key}\" is the text {value!r}; from a defaults XML the library reads it as a number, "
                  "a boolean or JSON. Use a template with valueType STRING to keep it text.", file=sys.stderr)
        if value == "":
            print(f"remote-config.py: warning: \"{key}\" is empty; the library leaves an empty value out.", file=sys.stderr)
        entry = ElementTree.SubElement(root, "entry")
        ElementTree.SubElement(entry, "key").text = key
        ElementTree.SubElement(entry, "value").text = value
    ElementTree.indent(root, space="    ")
    return '<?xml version="1.0" encoding="utf-8"?>\n' + ElementTree.tostring(root, encoding="unicode") + "\n"


def defaults_plist(configuration, whole=False):
    """[EN] An iOS defaults property list: JSON parameters as strings, scalars with their type.
    [CN] iOS 默认值属性列表：JSON 参数为字符串，标量保留类型。"""
    values = {}
    for key, (value, value_type) in parameters_of(configuration, whole).items():
        if value_type == "BOOLEAN":
            values[key] = value == "true"
        elif value_type == "NUMBER":
            values[key] = json.loads(value)
        else:
            values[key] = value
    return plistlib.dumps(values, fmt=plistlib.FMT_XML)


# MARK: - Reading Remote Config files back 读取 Remote Config 文件

def library_number(text):
    """[EN] The number in `text` as the libraries read an untyped scalar (`number(from:)` in Swift, `numberFromString` in Kotlin), or
    None: an optional sign, then "0x" and up to 16 hex digits, or digits with at most one "." and one exponent. So "012" is 12, "+3"
    is 3 and "0x10" is 16, which a JSON number check would leave as text. A value that is not finite ("1e999") is None here, because
    it has no JSON form. [CN] 按本库读取无类型标量的方式（Swift 的 `number(from:)`、Kotlin 的 `numberFromString`）得到 `text` 中的数字，否则为 None：
    可选的正负号，之后是 "0x" 加最多 16 位十六进制数字，或最多带一个 "." 与一个指数的数字。因此 "012" 是 12、"+3" 是 3、"0x10" 是 16，
    而 JSON 数字检查会把它们当作文本。非有限的值（"1e999"）在这里为 None，因为它没有 JSON 写法。"""
    body = text[1:] if text[:1] in ("+", "-") else text
    negative = text[:1] == "-"
    hexadecimal = re.fullmatch(r"0[xX]([0-9a-fA-F]{1,16})", body)
    if hexadecimal:
        value = int(hexadecimal.group(1), 16)
        value -= (1 << 64) if value >= (1 << 63) else 0
        return -value if negative else value
    if not re.fullmatch(r"(?=\.?[0-9])[0-9]*\.?[0-9]*([eE][+-]?[0-9]*)?", body) or "e." in body.lower():
        return None
    if "." in body or "e" in body.lower():
        try:
            number = float(text)
        except ValueError:
            return None
        return number if math.isfinite(number) else None
    return max(-(1 << 63), min((1 << 63) - 1, int(text)))


def typed_scalar(text):
    """[EN] A string as the library types a value that has no type of its own (the .properties rule): "true" and "false" in any
    case, then a number as `library_number` reads it, otherwise the text. [CN] 按本库对没有自身类型的值的处理（.properties 规则）转换字符串：
    不区分大小写的 "true" 与 "false"，然后是 `library_number` 能读出的数字，否则保持文本。"""
    stripped = text.strip()
    if stripped.lower() in ("true", "false"):
        return stripped.lower() == "true"
    number = library_number(stripped)
    return text if number is None else number


def decoded(value, key="", is_string=False, typeless=False):
    """[EN] One value as the library decodes it. Text that starts with "{" or "[" is parsed as JSON, also when the parameter is
    typed STRING (a tab list typed STRING is still a list in the app); when it does not parse, a geometry ("{0, -2}") and a
    STRING parameter stay text and anything else is an error, as in the library. `typeless` is a defaults XML, which holds
    strings only: its scalars are typed by their look ("12" is a number, "true" a boolean), as the library does. Elsewhere this
    script keeps the types the input had.
    [CN] 按本库的方式解码一个值。以 "{" 或 "[" 开头的文本按 JSON 解析，参数标为 STRING 时也一样（标为 STRING 的 Tab 列表在 App 中仍是列表）；
    无法解析时，几何值（"{0, -2}"）与 STRING 参数保持文本，其余与本库相同，都是错误。`typeless` 指默认值 XML，它只保存字符串：其标量按外观
    转换类型（"12" 是数字，"true" 是布尔值），与本库相同。其他情况下本脚本保留输入中的类型。"""
    if not isinstance(value, str):
        return value
    if value.strip()[:1] in ("{", "["):
        return decoded_bracket_text(value, key, is_string)
    return typed_scalar(value) if typeless and not is_string else value


def decoded_bracket_text(value, key, is_string):
    """[EN] Text that starts with "{" or "[": JSON when it parses; otherwise text for a geometry or a STRING parameter, and an error
    for anything else. [CN] 以 "{" 或 "[" 开头的文本：能解析时为 JSON；否则几何值或 STRING 参数保持文本，其余为错误。"""
    try:
        return json.loads(value)
    except ValueError as error:
        if GEOMETRY.match(value.strip()):
            # [EN] "{0, -2}": an offset, an inset or a size, not JSON. [CN] 偏移、内边距或尺寸，不是 JSON。
            return value
        if is_string and key not in CONTAINER_KEYS:
            # [EN] Text typed STRING stays text; said aloud, because it may be a JSON value cut short. [CN] 标为 STRING 的文本保持文本；给出提示，因为它也可能是被截断的 JSON 值。
            print(f"remote-config.py: warning: \"{key}\" is typed STRING, starts with \"{value.strip()[0]}\" and is not valid JSON; "
                  "it is kept as text. If it was meant as JSON, it is broken.", file=sys.stderr)
            return value
        reason = ("it takes a list or a dictionary, so the library refuses it also when typed STRING" if key in CONTAINER_KEYS
                  else "the library refuses such a value unless the parameter is typed STRING")
        raise ConversionError(f"the parameter \"{key}\" starts with \"{value.strip()[0]}\" and is not valid JSON ({error}); {reason}") from error


def number_value(text, key):
    """[EN] The number in the text of a NUMBER parameter. `json.loads` alone also reads NaN, Infinity, a list and true, none of which
    is a number the library can use. [CN] NUMBER 参数文本中的数字。仅用 `json.loads` 还会读入 NaN、Infinity、列表与 true，它们都不是本库可用的数字。"""
    try:
        number = json.loads(text)
    except ValueError as error:
        raise ConversionError(f"the parameter \"{key}\" is typed NUMBER and is not a number ({error})") from error
    if isinstance(number, bool) or not isinstance(number, (int, float)) or not math.isfinite(number):
        raise ConversionError(f"the parameter \"{key}\" is typed NUMBER and is {text!r}, not a finite number")
    return number


def whole_configuration(whole):
    """[EN] The configuration in the text of the whole-configuration parameter; empty without one. [CN] 完整配置参数文本中的配置；没有该参数时为空。"""
    if not isinstance(whole, str) or not whole.strip():
        return {}
    try:
        file = json.loads(whole)
    except ValueError as error:
        raise ConversionError(f"the parameter \"{WHOLE_CONFIGURATION_KEY}\" is not valid JSON ({error})") from error
    if not isinstance(file, dict):
        raise ConversionError(f"the parameter \"{WHOLE_CONFIGURATION_KEY}\" is not a dictionary")
    return dict(file)


def typed_value(value, value_type, key):
    """[EN] The text of a NUMBER or BOOLEAN parameter as that type; any other value as it is. [CN] 把 NUMBER 或 BOOLEAN 参数的文本转换为对应类型；其他值原样返回。"""
    if not isinstance(value, str):
        return value
    if value_type == "NUMBER":
        return number_value(value, key)
    if value_type == "BOOLEAN":
        if value.strip().lower() not in ("true", "false"):
            raise ConversionError(f"the parameter \"{key}\" is typed BOOLEAN and is {value!r}, not true or false")
        return value.strip().lower() == "true"
    return value


def configuration_from_values(values, types=None, typeless=False):
    """[EN] Remote Config values (and their value types) as a configuration, as the library reads them. An empty value is left
    out, as the library leaves it out, so an empty string does not survive a round trip. `typeless`: see `decoded`.
    [CN] 按本库的读取方式，把 Remote Config 的值（及其值类型）转换为配置。空值会被忽略（本库同样忽略），因此空字符串无法往返。`typeless`：见 `decoded`。"""
    types = types or {}
    configuration = whole_configuration(values.get(WHOLE_CONFIGURATION_KEY))
    for key in sorted(values):
        value = values[key]
        if key == WHOLE_CONFIGURATION_KEY or not key.startswith(PARAMETER_PREFIX) or value in ("", None):
            continue
        value_type = types.get(key)
        configuration[key] = decoded(typed_value(value, value_type, key), key, is_string=value_type == "STRING", typeless=typeless)
    if not configuration:
        raise ConversionError(f"no {PARAMETER_PREFIX}… parameter (or \"{WHOLE_CONFIGURATION_KEY}\") with a value")
    return configuration


def read_remote_config_file(path):
    """[EN] A template JSON, a defaults .xml or a defaults .plist as a configuration.
    [CN] 将模板 JSON、默认值 .xml 或默认值 .plist 读取为配置。"""
    extension = os.path.splitext(path)[1].lower()
    with open(checked_path(path, True), "rb") as handle:
        data = handle.read()
    if extension == ".xml":
        root = ElementTree.fromstring(data)
        if root.tag != "defaultsMap":
            raise ConversionError(f"{path}: not a Remote Config defaults file (<defaultsMap>)")
        values = {entry.findtext("key", ""): entry.findtext("value", "") for entry in root.iter("entry")}
        return configuration_from_values(values, typeless=True)
    if extension == PLIST_EXTENSION:
        values = plistlib.loads(data)
        if not isinstance(values, dict):
            raise ConversionError(f"{path}: the top level must be a dictionary")
        return configuration_from_values(values)
    return configuration_from_values(*template_values(json.loads(data.decode("utf-8-sig")), path))


def checked_dictionary(value, what, path):
    """[EN] `value` when it is a dictionary; a malformed template is an error with a reason, not a traceback. [CN] `value` 是字典时返回它；格式错误的模板是带原因的错误，而不是调用栈。"""
    if not isinstance(value, dict):
        raise ConversionError(f"{path}: {what} must be a dictionary, not a {type(value).__name__}")
    return value


def template_values(template, path):
    """[EN] (values, value types) of a template's parameters, those of its groups included; a parameter with `useInAppDefault` or
    without a value is left out. [CN] 模板参数（含参数组中的参数）的（值，值类型）；带 `useInAppDefault` 或没有值的参数会被忽略。"""
    checked_dictionary(template, "the template", path)
    parameter_sets = [checked_dictionary(template.get("parameters", {}), "\"parameters\"", path)]
    for name, group in checked_dictionary(template.get("parameterGroups", {}), "\"parameterGroups\"", path).items():
        group = checked_dictionary(group, f"the group \"{name}\"", path)
        parameter_sets.append(checked_dictionary(group.get("parameters", {}), f"\"parameters\" of the group \"{name}\"", path))
    values, types = {}, {}
    for parameters in parameter_sets:
        for key, item in parameters.items():
            item = checked_dictionary(item, f"the parameter \"{key}\"", path)
            default = checked_dictionary(item.get("defaultValue", {}), f"\"defaultValue\" of \"{key}\"", path)
            if not default.get("useInAppDefault") and "value" in default:
                values[key] = default["value"]
                types[key] = item.get("valueType")
    return values, types


# MARK: - Self-test 自测

def sample_configurations():
    """[EN] (relative path, configuration) of every sample file that is a configuration (not, for example, a manifest or a
    localization table). [CN] 每个属于配置的示例文件的（相对路径，配置）（例如清单或字符串表不算）。"""
    for folder, _, files in os.walk(SAMPLES):
        for name in sorted(files):
            if os.path.splitext(name)[1].lower() not in (JSON_EXTENSION, PLIST_EXTENSION, ".toml"):
                continue
            sample = os.path.join(folder, name)
            try:
                configuration = read_configuration(sample)
            except ConversionError:
                continue
            if any(key.startswith(PARAMETER_PREFIX) for key in configuration):
                yield os.path.relpath(sample, ROOT), configuration


def writers(whole):
    """[EN] (file name, function) of the three outputs, for the flat or the whole-file mapping. [CN] 三种输出的（文件名，函数），分别用于扁平映射或整个文件映射。"""
    return (("template.json", lambda configuration: template_json(configuration, whole).encode()),
            ("defaults.xml", lambda configuration: defaults_xml(configuration, whole).encode()),
            ("defaults.plist", lambda configuration: defaults_plist(configuration, whole)))


def round_trip_problem(configuration, writer, path):
    """[EN] Why `configuration` written by `writer` to `path` does not read back as itself (the geometry strings come back as the
    JSON arrays of Remote Config), or None. [CN] `writer` 写入 `path` 的 `configuration` 为什么读不回自身（几何字符串读回时是 Remote Config 的 JSON 数组），没有问题时为 None。"""
    try:
        with open(path, "wb") as handle:
            handle.write(writer(configuration))
        back = read_remote_config_file(path)
    except (ConversionError, ValueError, ElementTree.ParseError) as error:
        return str(error)
    expected = {key: native_geometry(value, key) for key, value in configuration.items()}
    return None if back == expected else "reads back differently"


def _round_trip_label(suffix, whole):
    """[EN] The name of one round trip for a message ("defaults.xml (whole)"). [CN] 一次往返测试在信息中的名字（"defaults.xml (whole)"）。"""
    return f"{suffix}{' (whole)' if whole else ''}"


def _round_trips_for_configuration(relative, configuration, work):
    """[EN] Every round trip of one sample configuration: how many ran, and the failure message of each one that did not
    read back as itself. [CN] 单个示例配置的每一次往返测试：共运行了多少次，以及每个读不回自身的失败信息。"""
    flat_ok = all(key.startswith(PARAMETER_PREFIX) for key in configuration)
    wholes = [False, True] if flat_ok else [True]
    checks = 0
    failures = []
    for whole in wholes:
        prefix = "whole-" if whole else ""
        for suffix, writer in writers(whole):
            checks += 1
            problem = round_trip_problem(configuration, writer, os.path.join(work, prefix + suffix))
            if problem:
                failures.append(f"  FAIL {relative} → {_round_trip_label(suffix, whole)}: {problem}")
    return checks, failures


def self_test():
    """[EN] Every JSON, property list and TOML sample: each output reads back into the input, and the files written are
    valid (a template is JSON, a defaults file is a <defaultsMap>). [CN] 每个 JSON、属性列表与 TOML 示例文件：每种输出都能读取回输入，且写出的
    文件有效（模板是 JSON，默认值文件是 <defaultsMap>）。"""
    total_checks = total_failures = samples = 0
    with tempfile.TemporaryDirectory() as work:
        for relative, configuration in sample_configurations():
            samples += 1
            checks, failures = _round_trips_for_configuration(relative, configuration, work)
            total_checks += checks
            total_failures += len(failures)
            for failure in failures:
                print(failure)
        # [EN] The badge keys, in a configuration of their own. [CN] 角标键，使用单独的一份配置。
        checks, failures = _round_trips_for_configuration("BADGE_SAMPLE", BADGE_SAMPLE, work)
        failures += badge_sample_problems()
        total_checks += checks + 3
        total_failures += len(failures)
        for failure in failures:
            print(failure)
        # [EN] Top-level numbers and booleans through every output, and the STRING rules. [CN] 顶层数字与布尔值经过每种输出，以及 STRING 规则。
        checks, failures = _round_trips_for_configuration("SCALAR_SAMPLE", SCALAR_SAMPLE, work)
        rule_checks, rule_failures = string_rule_problems()
        failures += rule_failures
        total_checks += checks + rule_checks
        total_failures += len(failures)
        for failure in failures:
            print(failure)
    print(f"{total_checks} round trips, {total_failures} failures, {samples} sample configurations looked at (and the badge and scalar samples)")
    return total_failures == 0 and total_checks > 0


def build_parser():
    """[EN] The command line. [CN] 命令行。"""
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--self-test", action="store_true", help="round trips of the sample files")
    sub = parser.add_subparsers(dest="command")
    for name in ("to-template", "to-defaults-xml", "to-defaults-plist", "to-config"):
        command = sub.add_parser(name)
        command.add_argument("input")
        command.add_argument("-o", "--output", help="the file to write (default: standard output)")
        if name != "to-config":
            command.add_argument("--whole", action="store_true",
                                 help=f"one JSON parameter, {WHOLE_CONFIGURATION_KEY}, holding the whole file")
    return parser


def convert(arguments):
    """[EN] The bytes of the output file of the command `arguments` names. [CN] `arguments` 所指命令的输出文件内容。"""
    if arguments.command == "to-config":
        try:
            return (json.dumps(read_remote_config_file(arguments.input), ensure_ascii=False, indent=2, allow_nan=False) + "\n").encode()
        except ValueError as error:
            raise ConversionError("a number that is not finite (nan, inf) cannot be written as JSON") from error
    configuration = read_configuration(arguments.input)
    if arguments.command == "to-template":
        return template_json(configuration, arguments.whole).encode()
    if arguments.command == "to-defaults-xml":
        return defaults_xml(configuration, arguments.whole).encode()
    return defaults_plist(configuration, arguments.whole)


def write_output(output, destination):
    """[EN] `output` into `destination` (a path checked like the inputs), or to standard output. [CN] 将 `output` 写入 `destination`（路径与输入一样检查），没有时写到标准输出。"""
    if destination:
        with open(checked_path(destination, False), "wb") as handle:
            handle.write(output)
    else:
        sys.stdout.buffer.write(output)


def main(argv=None):
    parser = build_parser()
    arguments = parser.parse_args(argv)
    if arguments.self_test:
        return 0 if self_test() else 1
    if not arguments.command:
        parser.print_help()
        return 2
    try:
        write_output(convert(arguments), arguments.output)
    except (ConversionError, ValueError, TypeError, AttributeError, OSError, ElementTree.ParseError) as error:
        print(f"remote-config.py: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
