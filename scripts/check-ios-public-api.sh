#!/bin/sh
# [EN] Fails when a public name listed in scripts/ios-public-api.json is no longer declared by the built iOS frameworks
#      (the Public API rule: never remove a public API). Names only, not signatures: signatures differ between Xcode
#      versions. A new public name that is not listed does not fail. Run with --help for the options.
# [CN] scripts/ios-public-api.json 中列出的公开名称，如果构建出的 iOS framework 不再声明它，则失败（公开 API 规则：不删除公开 API）。
#      只比较名称，不比较签名：签名随 Xcode 版本而变。清单中没有的新公开名称不会导致失败。参数见 --help。
set -eu
CYL_API_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export CYL_API_ROOT
exec python3 -I - "$@" <<'PY'
import argparse, collections, glob, json, os, shutil, subprocess, sys

ROOT = os.environ['CYL_API_ROOT']
TARGET = 'arm64-apple-ios15.0-simulator'

parser = argparse.ArgumentParser(
    prog='scripts/check-ios-public-api.sh',
    description='Fails (exit 1) when a name of the public API list is not declared by the built frameworks and is not '
                'on the allowlist. Exit 2: wrong arguments or the names could not be read.',
    epilog='Build first: xcodebuild build -project CYLTabBarController.xcodeproj -scheme CYLTabBarController-Framework '
           "-destination 'generic/platform=iOS Simulator' -derivedDataPath build/DerivedData/framework "
           'CODE_SIGNING_ALLOWED=NO')
parser.add_argument('--derived-data', default=os.path.join(ROOT, 'build', 'DerivedData', 'framework'),
                    help='derived data folder of the framework build (default: build/DerivedData/framework)')
parser.add_argument('--names', help='compare only: read this names file instead of extracting (no Xcode needed)')
parser.add_argument('--list', default=os.path.join(ROOT, 'scripts', 'ios-public-api.json'), help='public API list')
parser.add_argument('--allow', default=os.path.join(ROOT, 'scripts', 'ios-public-api-allowlist.txt'),
                    help='names that may be absent, one per line: kind owner name # reason')
parser.add_argument('--out', default=os.path.join(ROOT, 'build', 'public-api'),
                    help='folder for the extracted symbol graphs and names.txt (default: build/public-api)')
args = parser.parse_args()


def die(message):
    print('check-ios-public-api: ' + message, file=sys.stderr)
    sys.exit(2)


# [EN] SDK classes above the owners in the list: the symbol graphs name only the direct SDK parent of our own classes.
# [CN] 清单中 owner 之上的 SDK 类：符号图只给出我们自己的类的直接 SDK 父类。
SDK_PARENTS = {
    'UIResponder': 'NSObject', 'UIViewController': 'UIResponder', 'UITabBarController': 'UIViewController',
    'UIView': 'UIResponder', 'UIControl': 'UIView', 'UIButton': 'UIControl', 'UITabBar': 'UIView',
    'UIBarItem': 'NSObject', 'UITabBarItem': 'UIBarItem',
}
TYPE_KINDS = {'class': 'class', 'protocol': 'protocol', 'enum': 'enum', 'typealias': 'typedef',
              'var': 'constant', 'macro': 'constant', 'func': 'function'}


def run(command):
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode:
        die('failed (%d): %s\n%s' % (result.returncode, ' '.join(command[:3]), result.stderr[-4000:]))
    return result.stdout


def graphs_in(folder):
    for path in sorted(glob.glob(os.path.join(folder, '*.json'))):
        with open(path, encoding='utf-8') as handle:
            yield json.load(handle)


def extract():
    """[EN] The names lines of every CYL*.framework of the build. [CN] 构建出的全部 CYL*.framework 的名称行。"""
    products = os.path.join(args.derived_data, 'Build', 'Products')
    every = sorted(glob.glob(os.path.join(glob.escape(products), '**', '*.framework'), recursive=True))
    ours = {}
    for path in every:
        name = os.path.basename(path)[:-len('.framework')]
        # [EN] PackageFrameworks holds dependencies (CYLDeallocBlockExecutor), not this library.
        # [CN] PackageFrameworks 中是依赖库（CYLDeallocBlockExecutor），不是本库。
        if name.startswith('CYL') and os.path.basename(os.path.dirname(path)) != 'PackageFrameworks':
            ours.setdefault(name, path)
    if not ours:
        die('no CYL*.framework under %s: build the framework first (--help)' % products)
    sdk = run(['xcrun', '--sdk', 'iphonesimulator', '--show-sdk-path']).strip()
    search = []
    for folder in sorted({os.path.dirname(path) for path in every}):
        search += ['-F', folder]
    # [EN] A framework's headers import another's with quotes: every Headers folder is a search path.
    # [CN] framework 之间用引号导入头文件：每个 Headers 目录都要加入搜索路径。
    includes = [os.path.join(path, 'Headers') for path in ours.values()]
    # [EN] Only the folders this script writes are removed, never --out itself. [CN] 只删除本脚本写入的目录，不删除 --out 本身。
    for name in ours:
        for suffix in ('.objc', '.swift'):
            shutil.rmtree(os.path.join(args.out, name + suffix), ignore_errors=True)
    modules = os.path.join(args.out, 'modules')
    shutil.rmtree(modules, ignore_errors=True)
    os.makedirs(modules)
    lines = set()

    objc = []
    for name, path in sorted(ours.items()):
        headers = sorted(glob.glob(os.path.join(glob.escape(path), 'Headers', '*.h')))
        if not headers:
            die('%s has no headers' % name)
        folder = os.path.join(args.out, name + '.objc')
        os.makedirs(folder)
        run(['xcrun', 'clang', '-extract-api', '-x', 'objective-c-header', '-isysroot', sdk, '-target', TARGET,
             '-fmodules', '-fmodules-cache-path=' + modules, '--product-name=' + name,
             '--emit-extension-symbol-graphs', '--symbol-graph-dir=' + folder]
            + search + ['-I' + folder_ for folder_ in includes] + headers)
        objc += list(graphs_in(folder))
    identifiers = {s['identifier']['precise']: s['pathComponents'][-1] for g in objc for s in g['symbols']}
    for graph in objc:
        for symbol in graph['symbols']:
            kind = symbol['kind']['identifier'].split('.', 1)[1]
            path = symbol['pathComponents']
            if kind in ('method', 'type.method'):
                sign = '+' if kind == 'type.method' else '-'
                lines.add(('method', path[-2], sign + path[-1].lstrip('+- ')))
            elif kind in ('property', 'type.property'):
                lines.add(('classproperty' if kind == 'type.property' else 'property', path[-2], path[-1]))
            elif kind in TYPE_KINDS:
                lines.add((TYPE_KINDS[kind], '', path[-1].rstrip('()')))
        for relation in graph.get('relationships', []):
            if relation['kind'] in ('inheritsFrom', 'conformsTo'):
                child = identifiers.get(relation['source'])
                parent = identifiers.get(relation['target']) or relation.get('targetFallback')
                if child and parent:
                    lines.add(('inherits', child, parent.split('.')[-1]))

    # [EN] Declarations that only Swift sees. [CN] 只有 Swift 能看到的声明。
    clang_includes = []
    for folder in includes:
        clang_includes += ['-Xcc', '-I' + folder]
    for name, path in sorted(ours.items()):
        if not glob.glob(os.path.join(glob.escape(path), 'Modules', '*.swiftmodule')):
            continue
        folder = os.path.join(args.out, name + '.swift')
        os.makedirs(folder)
        run(['xcrun', 'swift-symbolgraph-extract', '-module-name', name, '-target', TARGET, '-sdk', sdk,
             '-module-cache-path', modules, '-minimum-access-level', 'public', '-output-dir', folder]
            + search + clang_includes)
        for graph in graphs_in(folder):
            for symbol in graph['symbols']:
                # [EN] Members a type only inherits are not its declarations; "init(x:)" is not "init".
                # [CN] 类型仅继承得到的成员不是它自己的声明；"init(x:)" 也不是 "init"。
                if '::SYNTHESIZED::' in symbol['identifier']['precise']:
                    continue
                path = [part[:-2] if part.endswith('()') else part for part in symbol['pathComponents']]
                lines.add(('swift', path[-2] if len(path) > 1 else '', path[-1]))

    with open(os.path.join(args.out, 'names.txt'), 'w', encoding='utf-8') as handle:
        handle.writelines('\t'.join(line) + '\n' for line in sorted(lines))
    return lines


def read_names(path):
    with open(path, encoding='utf-8') as handle:
        return {tuple(line.rstrip('\n').split('\t')) for line in handle if line.strip()}


def read_allowlist(path):
    allowed = {}
    with open(path, encoding='utf-8') as handle:
        for number, line in enumerate(handle, 1):
            if not line.strip() or line.startswith('#'):
                continue
            entry, _, reason = line.partition('#')
            fields = entry.split()
            if len(fields) != 3 or not reason.strip():
                die('%s:%d: expected "kind owner name # reason"' % (path, number))
            allowed[(fields[0], '' if fields[1] == '-' else fields[1], fields[2])] = reason.strip()
    return allowed


if args.names:
    names = read_names(args.names)
else:
    names = extract()
with open(args.list, encoding='utf-8') as handle:
    rows = json.load(handle)['symbols']
allowed = read_allowlist(args.allow)

parents = collections.defaultdict(set)
for child, parent in SDK_PARENTS.items():
    parents[child].add(parent)
for line in names:
    if line[0] == 'inherits':
        parents[line[1]].add(line[2])
anywhere = {(line[0], line[2]) for line in names if line[0] not in ('inherits', 'swift')}


def lineage(owner):
    """[EN] The owner, then its superclasses and protocols. [CN] owner 本身，以及它的父类和协议。"""
    seen, pending = [], [owner]
    while pending:
        current = pending.pop(0)
        if current not in seen:
            seen.append(current)
            pending += sorted(parents.get(current, ()))
    return seen


def forms(kind, name):
    """[EN] The declarations that satisfy a listed member; "+" and "-" never stand for each other.
    [CN] 可满足清单成员的声明形式；"+" 与 "-" 不互相替代。"""
    if kind == 'method':
        result = [('method', name)]
        if ':' not in name:
            result.append(('classproperty' if name.startswith('+') else 'property', name[1:]))
        return result
    return [('property', name), ('classproperty', name), ('method', '-' + name)]


found = collections.Counter()
swift_only, excused, missing, used = [], [], [], set()
categories = 0
for row in rows:
    kind, owner, name = row['kind'], (row.get('owner') or '').split('(')[0], row['name']
    if kind == 'category':
        # [EN] A category's name exists for Objective-C headers only: Swift extensions have none. Its members are rows of their own.
        # [CN] 分类名只存在于 Objective-C 头文件中，Swift extension 没有名字；分类的成员各自单独成行。
        categories += 1
        continue
    if kind in ('method', 'property'):
        key = (kind, owner, name)
        if owner:
            ok = any((form, each, spelled) in names for each in lineage(owner) for form, spelled in forms(kind, name))
        else:  # [EN] the list holds no owner for this row. [CN] 清单中此行没有 owner。
            ok = any(form in anywhere for form in forms(kind, name))
        plain = name.lstrip('+-') if kind == 'method' else name
    else:
        key = (kind, '', name.rstrip('()'))
        ok = key in names
        plain = key[2]
    if ok:
        found['objc'] += 1
    elif ':' not in plain and ('swift', key[1], plain) in names:
        swift_only.append(key)
    elif key in allowed:
        excused.append(key)
        used.add(key)
    else:
        missing.append(key)


def shown(key):
    return '%s %s %s' % (key[0], key[1] or '-', key[2])


print('listed rows %d: found %d, Swift only %d, on the allowlist %d, missing %d, category rows not checked %d'
      % (len(rows), found['objc'], len(swift_only), len(excused), len(missing), categories))
for key in swift_only:
    print('note: Swift only, not visible to Objective-C: ' + shown(key))
for key in sorted(set(allowed) - used):
    print('note: allowlist line not needed: ' + shown(key))
if missing:
    print('These public names are listed in %s but not declared any more:' % os.path.relpath(args.list, ROOT))
    for key in missing:
        print('  ' + shown(key))
    print('Never remove a public API: restore the name (scripts/check-ios-public-api.sh --help).')
    sys.exit(1)
PY
