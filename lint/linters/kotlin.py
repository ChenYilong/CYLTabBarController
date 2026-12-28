# [EN] detekt on the Kotlin sources. The jar is the one Maven Central publishes (with its checksum). Needs Java 17 or newer.
# [CN] 对 Kotlin 源码运行 detekt；jar 取自 Maven Central（带其公布的校验和）。需要 Java 17 或更新版本。
"""[EN] detekt adapter of scripts/lint.py. [CN] scripts/lint.py 的 detekt 适配器。"""

import os
import shutil
import xml.etree.ElementTree as ElementTree

from cyl_lint import Finding, ToolError, Unavailable

NAME = "kotlin"
VERSION = "1.23.8"
TOOL = f"detekt {VERSION}"
JAR = f"detekt-cli-{VERSION}-all.jar"
PINS = {"any": (f"https://repo1.maven.org/maven2/io/gitlab/arturbosch/detekt/detekt-cli/{VERSION}/{JAR}",
                "3afe89a11120303c73c9bdda3d8fe558dd9070a6937d27819ddc04b275381245")}


def match(path):
    """[EN] The files of this linter. [CN] 本 linter 的文件。"""
    return path.endswith((".kt", ".kts"))


def java():
    """[EN] `$JAVA_HOME/bin/java`, else `java` on PATH. [CN] 优先使用 JAVA_HOME。"""
    home = os.environ.get("JAVA_HOME")
    found = shutil.which("java", path=os.path.join(home, "bin")) if home else None
    found = found or shutil.which("java")
    if not found:
        raise Unavailable("Java is not installed")
    return found


def run(ctx):
    """[EN] One detekt run over every file; exit 2 of detekt means findings. [CN] detekt 退出码 2 表示有结果。"""
    runtime = java()
    jar = ctx.fetch("detekt", VERSION, PINS) / JAR
    report = ctx.temp / "detekt.xml"
    ctx.run([runtime, "-jar", str(jar), "--input", ",".join(str(ctx.work / name) for name in ctx.files),
             "--config", str(ctx.lint / "detekt.yml"), "--report", f"xml:{report}"], ok=(0, 2))
    try:
        tree = ElementTree.fromstring(ctx.report(report))
    except ElementTree.ParseError as error:
        raise ToolError(f"unreadable report: {error}") from error
    return [Finding(error.get("source", "").replace("detekt.", ""), ctx.relative(entry.get("name")),
                    int(error.get("line", "0")), error.get("message", ""))
            for entry in tree.findall("file") for error in entry.findall("error")]


_SAMPLE = "src/Sample.kt"
GOOD = {_SAMPLE: "fun read(text: String): Int? = text.toIntOrNull()\n"}
BAD = {_SAMPLE: "fun load(run: () -> Unit) {\n    try {\n        run()\n    } catch (error: IllegalStateException) {\n    }\n}\n"}
MORE = {_SAMPLE: "fun load(run: () -> Unit) {\n    try {\n        run()\n    } catch (error: IllegalStateException) {\n    }\n"
                         "    try {\n        run()\n    } catch (failure: IllegalArgumentException) {\n    }\n}\n"}
