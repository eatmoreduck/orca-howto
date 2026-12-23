# Design Mode 视觉精修、无障碍修复与响应式改版 Prompt 模板

> 在 Orca 内置浏览器中开启 **Design Mode** 点选页面元素后（或配合 `orca tab annotations`），直接复制以下对应场景的 Prompt 卡片发给工作区 Agent，实现“一次定位组件 + 修改代码 + 浏览器自证”完整闭环。

---

## 1. 像素级间距、对齐与视觉层级精修

在 **Design Mode** 下点击错位或排版拥挤的元素（必要时一并点选其父容器），附上：

```markdown
请修复当前选中组件的视觉对齐与间距细节：
1. 让图标与文字基线干净对齐（使用 `inline-flex items-center` 搭配统一的 `gap`），防止按钮或标签文案在常规宽度下意外折成多行；
2. 优先复用项目设计系统中既有的间距、圆角与字号 Token，不要硬编码随意的魔法像素值；
3. 保持相邻兄弟节点与外层网格轨道布局不受影响。
```

---

## 2. 暗黑模式对比度修复与 Design Token 收敛

先将标签页切到暗黑模式（`orca set media --color-scheme dark`），在 **Design Mode** 下点选发灰看不清或底色刺眼的卡片/输入框/徽章，附上：

```markdown
当前选中组件在暗黑模式下存在对比度不足 / 硬编码亮色色值的问题：
1. 将该组件中硬编码的 Hex/RGB 背景色、边框色与文字颜色替换为语义化主题 Token（或补齐暗黑模式变体），确保满足 WCAG AA 对比度标准（正文文本 >= 4.5:1，交互控件与边框 >= 3:1）；
2. 修改后请在内置浏览器中同时切回 `--color-scheme light` 与 `--color-scheme dark` 双态验证，确保亮色模式无视觉回退。
```

---

## 3. 键盘无障碍、焦点环与 ARIA 语义加固

在 **Design Mode** 下点选自定义下拉框、弹窗触发器、纯图标按钮或表单控件，附上：

```markdown
请加固当前选中交互组件的无障碍（Accessibility）与键盘可用性：
1. 优先使用原生语义化标签（`<button>`、`<a>`、`<label>`）；若是纯图标按钮，必须补齐清晰的 `aria-label`；
2. 确保纯键盘可完整操作（支持 `Tab` 聚焦、`Enter`/`Space` 触发，浮层或弹窗支持 `Escape` 关闭并将焦点归还触发按钮）；
3. 使用主题标准焦点环样式补齐清晰的 `:focus-visible` 态，严禁粗暴设置 `outline: none`；
4. 完成后在该页面运行 `orca snapshot --interactive`，确认该控件暴露了正确的无障碍角色（Role）与名称。
```

---

## 4. 移动端窄屏横向溢出与触控热区适配

先仿真手机视口（`orca set device --name "iPhone 12"`），在 **Design Mode** 下点选撑破屏幕宽度的导航栏、表格或底部操作区，附上：

```markdown
请将当前选中组件适配移动端窄屏视口（375px～390px 宽），同时保持桌面端（>= 1024px）现有布局不变：
1. 消除由固定像素宽度或未换行 Flex 行引起的横向滚动条溢出（确保 `scrollWidth <= innerWidth`）；
2. 确保移动端所有可点击控件的触控热区不小于 44x44 CSS 像素，并在危险操作与主操作按钮之间留出安全防误触间距。
```

---

## 5. Agent 内置浏览器自证尾缀（可追加到任意 UI Prompt 末尾）

当你希望 Agent 改完前端代码后先自己在内置浏览器里截图验明正身、确认零报错再交给你时，在 Prompt 末尾追加这一段：

```markdown
保存代码改动后，请使用 `$ORCA_CLI_COMMAND`（锁定 `--page <browserPageId>`）在 Orca 内置浏览器中完成自证：
1. 检查 `orca console --page <id> --limit 20 --json`（或动作返回的 `effects.consoleErrors`），确认零新增运行时报错；
2. 依次切换验证亮色与暗黑模式（`orca set media --page <id> --color-scheme dark`）以及移动端视口（`orca set device --page <id> --name "iPhone 12"`）；
3. 调用 `orca screenshot --page <id> --format png --json` 保存桌面端与移动端截图并检查画面效果，最后执行 `orca viewport --page <id> --reset --json` 与 `orca set media --page <id> --json` 将标签页恢复默认状态。
```
