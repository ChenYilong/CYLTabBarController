# Running the root demo / 运行根示例

## [EN] Run the demo yourself

`Example/CYLTabBarControllerDemo.xcodeproj` does not resolve on its own yet:

- `CollectionViewClassifyMenu` 1.120.0 is not released, so no version matches the requirement
  `1.120.0..<2.0.0`.
- The project pins the library repository `CollectionViewClassifyMenu.git` to commit
  `e17c09b825e6618b7403f6933f2b7072ef57a3e4`. That commit is not on GitHub, so the fetch fails.
- `Example-Swift/` has a package identity conflict (`cyltabbarcontroller-swift`); do not use it for now.

Until the release exists, run a scratch copy that points at the local clone. The repository stays unchanged.

### Step 1: make the scratch copy (Terminal)

```bash
D="$HOME/cyl-demo-run"
rm -rf "$D" && mkdir -p "$D"
rsync -a --exclude .git --exclude '._*' --exclude .build \
  "/Volumes/obsidian/chenyilong/chenyilong/Vibe-Coding-Projects/orca/workspaces/CYLTabBarController/prawn/" "$D/"
git clone --bare "/Volumes/obsidian/chenyilong/chenyilong/CYL CollectionView Classify Menu/.git" "$D/cvcm.git"
```

### Step 2: point the copy at the local clone (Terminal)

```bash
sed -i '' "s#https://github.com/ChenYilong/CollectionViewClassifyMenu.git#file://$D/cvcm.git#" \
  "$D/Example/CYLTabBarControllerDemo.xcodeproj/project.pbxproj"
grep -c "file://$D/cvcm.git" "$D/Example/CYLTabBarControllerDemo.xcodeproj/project.pbxproj"
```

The last command must print `1`.

### Step 3: open and run (Xcode)

1. `open "$D/Example/CYLTabBarControllerDemo.xcodeproj"`
2. File › Packages › Reset Package Caches.
3. Product › Clean Build Folder (⇧⌘K).
4. Choose scheme `CYLTabBarControllerDemo` and an iPhone simulator, then press Run (⌘R).
5. Package Dependencies must not list `pag-ios`.

### Step 4: remove the copy when done (Terminal)

```bash
rm -rf "$HOME/cyl-demo-run"
```

### Do not commit

Xcode may rewrite `Example/CYLTabBarControllerDemo.xcodeproj/project.pbxproj` (for example `objectVersion` 46 → 60).
Do not commit that change, and do not commit the copy's `file://` pin.

### Known gaps

- The project uses the library repository URL, not the `-Swift` mirror that the rules require. Fix it when 1.120.0 is released: use `CollectionViewClassifyMenu-Swift` with `from: "1.120.0"`.
- PAG is not requested (`Example/CYLTraits/Package.swift`: `traits: [.defaults, "Rive"]`). Its `.pag` placeholders show the still image.

## [CN] 自行运行示例

`Example/CYLTabBarControllerDemo.xcodeproj` 目前无法自行解析依赖：

- `CollectionViewClassifyMenu` 1.120.0 尚未发布，没有版本满足 `1.120.0..<2.0.0`。
- 工程把库仓库 `CollectionViewClassifyMenu.git` 固定到提交 `e17c09b825e6618b7403f6933f2b7072ef57a3e4`。该提交不在 GitHub 上，拉取失败。
- `Example-Swift/` 存在包标识冲突（`cyltabbarcontroller-swift`），暂时不要使用。

在发布前，运行一个指向本地克隆的临时副本。仓库本身不变。

### 第 1 步：建立临时副本（终端）

见上方英文代码块（相同命令）。

### 第 2 步：让副本指向本地克隆（终端）

见上方英文代码块（相同命令）。最后一条命令应输出 `1`。

### 第 3 步：打开并运行（Xcode）

1. 打开 `$D` 下的工程（见第 1 步的路径）。
2. File › Packages › Reset Package Caches。
3. Product › Clean Build Folder（⇧⌘K）。
4. 选择 scheme `CYLTabBarControllerDemo` 和一个 iPhone 模拟器，按 Run（⌘R）。
5. Package Dependencies 中不应再有 `pag-ios`。

### 第 4 步：用完删除副本（终端）

见上方英文代码块（相同命令）。

### 不要提交

Xcode 可能改写 `Example/CYLTabBarControllerDemo.xcodeproj/project.pbxproj`（例如 `objectVersion` 46 → 60）。不要提交该改动，也不要提交副本中的 `file://` 固定。

### 已知问题

- 工程使用库仓库 URL，而规则要求 `-Swift` 镜像。1.120.0 发布后改为 `CollectionViewClassifyMenu-Swift`，`from: "1.120.0"`。
- 未请求 PAG（`Example/CYLTraits/Package.swift`：`traits: [.defaults, "Rive"]`），`.pag` 占位图显示静态图片。
