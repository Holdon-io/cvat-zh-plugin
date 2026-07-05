# CVAT 中文化插件（外挂式，零源码改动）

适用：CVAT v2.44.x，当前已在 `cvat/ui:v2.44.3` 验证。

这个仓库就是完整插件包。分发给别人时，可以直接克隆或下载本仓库。

## 设计原则

- 不改 `cvat-ui/src` 源码。
- 不重新构建 `cvat/ui` 镜像。
- 不改数据库、不改后端、不改 Redis/OPA/ClickHouse。
- 不改项目、任务、图片、标注数据。
- 只给 `cvat_ui` 容器只读挂载 3 个文件：
  - `cvat-zh-plugin.js`
  - `cvat-zh-plugin.css`
  - `nginx-default.zh-plugin.conf`
- 卸载时删除插件 override 并重建 `cvat_ui`，即可恢复官方原版页面。

## 快速安装

方式一：双击/命令行运行：

```text
install.cmd
```

方式二：PowerShell 运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

脚本会自动寻找常见 CVAT 目录，例如：

```text
\\wsl.localhost\Ubuntu\home\YOUR_USER\cvat
```

如果自动找不到，就手动指定：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -CvatDir "\\wsl.localhost\Ubuntu\home\YOUR_USER\cvat" -CvatVersion "v2.44.3"
```

安装后打开或刷新：

```text
http://localhost:8080
```

页面右侧应出现“CVAT 中文助手”贴边标签。

## 查看状态

```powershell
powershell -ExecutionPolicy Bypass -File .\status.ps1
```

或运行：

```text
status.cmd
```

正常状态应看到：

```text
cvat_ui image: cvat/ui:v2.44.3
Read-only mounts: OK
Page injection: detected
Main UI asset: cvat-ui.1e2e3b07f29b508e1f90.min.js
Injected plugin version query: 20260705-64
```

## 卸载

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

或运行：

```text
uninstall.cmd
```

卸载只会移除：

```text
docker-compose.override.zh-plugin.yml
```

然后只重建 `cvat_ui`。不会删除项目、任务、图片、标注数据。

## 出现 `useI18n is not defined` 怎么处理

这个错误不是当前外挂插件产生的。它通常来自旧的源码级中文化构建包或浏览器缓存，例如页面加载了类似：

```text
cvat-ui.2f860b7806370d709175.min.js
```

处理步骤：

1. 重新运行安装：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1
   ```

2. 查看状态：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\status.ps1
   ```

3. 确认主 UI 资产不是 `2f860...`，而是官方镜像里的资产，例如：

   ```text
   cvat-ui.1e2e3b07f29b508e1f90.min.js
   ```

4. 浏览器按 `Ctrl + F5` 强制刷新；还不行就用无痕窗口打开 `http://localhost:8080`。

安装脚本会自动禁用明显属于旧源码级/构建级中文化方案的 compose 文件，例如包含 `zh-en`、`useI18n`、`plugins/chinese-helper`、`CLIENT_PLUGINS` 的文件，并保留 `.disabled-时间戳` 备份。

## 当前插件机制

安装脚本会在 CVAT 目录生成：

```text
docker-compose.override.zh-plugin.yml
```

内容只做一件事：让 `cvat_ui` 使用官方镜像，并把插件 JS/CSS/Nginx 配置只读挂载进去。

Nginx 返回 `index.html` 时注入：

```html
<link rel="stylesheet" href="/assets/cvat-zh-plugin.css?v=20260705-64">
<script defer src="/assets/cvat-zh-plugin.js?v=20260705-64"></script>
```

删除 override 或运行卸载脚本后，官方页面恢复。

## 中文助手包含什么

右侧边栏“CVAT 中文助手”包含：

- 中文 / 中英对照 / English 切换。
- 当前页面自动提示。
- 页面速查：Projects、Tasks、Jobs、Annotation、Issues、Quality control、Export。
- 标注员从 0 开始 10 步流程。
- 管理员建项目/建任务流程。
- 审核员退回问题流程。
- 常用标注工具选择说明：Rectangle、Polygon、Polyline、Points、Tag、Track。
- CVAT 术语速查。
- 新手常见错误和改法。
- 质检清单。
- 导出训练数据注意事项。
- 标签规则模板。
- 管理员发布任务前检查表。
- 补词维护：收集当前页面疑似未翻译英文。
- 工业缺陷标注专项：scratch、dent、stain、crack、burr、missing、deformation、rust、foreign object 等。
- YOLO/训练集交付检查：标签顺序、OK 空标注、分割/检测格式、抽查可视化、预标注复核。
- 标注工作区实操：画框、画多边形、修改、删除、复制、Track、属性、保存。
- 审核/质检实操：Issue 评论模板、漏标/多标/错标/位置错/属性错处理方式。
- 管理员建任务排错：标签、文件列表、Segment size、Overlap、Frame step、后台请求进度。
- 上传/云存储/导入导出排错：本地上传、云存储权限、manifest、Requests 页面、备份恢复、YOLO 导出问题。
- 角色权限/状态流转：管理员、标注员、审核员、Owner/Maintainer 职责和 Stage/State 理解。
- 每日交付自检：保存、漏标、错标、边界、属性、Issue、不确定样本和进度反馈模板。
- 快捷键/鼠标操作：保存、下一帧、适应图片、缩放、拖动画布、取消、删除、撤销/重做。
- 卡顿/保存失败排错：保存按钮转圈、Unsaved changes、画布卡顿、浏览器卡死、上传导出失败、旧缓存。
- 审核返工闭环：审核退回、Issue 回复、Resolved/Unresolved、返工提交、Accepted 前终检。
- 导出格式和校验：YOLO/COCO/CVAT/Datumaro 格式选择、导出后可视化抽查、类别顺序和坐标范围检查。
- 成员权限管理：组织/项目成员邀请、角色权限矩阵、外包账号入场离场、权限巡检和 Token 回收。
- 自动标注复核：模型运行、标签映射、置信度阈值、预标注人工复核、主动学习反馈样本记录。
- 数据上传准备：本地/压缩包/服务器/云存储来源选择、压缩包结构、视频抽帧参数、云路径和 Manifest 校验。
- 管理员上线运维：发布验收、数据集版本冻结、备份策略、迁移检查、灾备恢复和恢复后完整性验证。
- 质量指标解读：Precision、Recall、F1、IoU、mAP、混淆矩阵、质检报告整改和 CAPA 闭环。
- API/Webhook 自动化：API Token 使用边界、Webhook 事件流、批量导入导出安全流程、API 状态码排错。
- 视频跟踪进阶：Track ID 连续性、关键帧插值、Outside/Occluded 状态、轨迹断裂和 ID switch 修复。
- 3D 点云标注：Point cloud、Cuboid、相机投影、标定文件、坐标系、点云密度和 3D 框质检。
- OCR/文本任务：文本转写、阅读顺序、表格单元格、模糊/遮挡字符、标点空格大小写质检。
- 分类/Tag/OK-NG：分类任务、整图 Tag、正常/异常图、负样本确认、多标签/互斥标签、标签冲突 Issue 记录。
- 分割/Mask/Polygon：实例分割、语义分割、Polygon 顶点、Mask 画笔精修、孔洞处理、过分割/欠分割和导出抽检。
- 属性/元数据：必填属性、属性类型选择、属性一致性、工业批次/相机/工位/时间戳元数据、导出前字段保留检查。
- 快捷键/效率/批量安全：快捷键速查、画布导航、复制粘贴传播、批量删除/改标防误用、速度与质量节奏。
- 审核/验收/抽样：审核清单、验收标准、随机/分层/风险抽样、判责返工、验收签字和证据留档。
- 收尾体验优化：中文助手默认收起到右侧边栏，面板内可一键隐藏；超长目录导航默认折叠，避免挡住提示内容。

## 修改词表

只编辑：

```text
cvat-zh-plugin.js
```

找到：

```javascript
var entries = [ ... ];
entries.push.apply(entries, [ ... ]);
```

按格式追加：

```javascript
['English text', '中文翻译'],
```

改完重新安装：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

不需要 build CVAT，不需要修改 `cvat-ui/src`。

## 文件说明

```text
cvat-zh-plugin.js                  中文词表、DOM 翻译、中文助手
cvat-zh-plugin.css                 中文助手样式
nginx-default.zh-plugin.conf       Nginx 注入配置
install.ps1 / install.cmd          安装
uninstall.ps1 / uninstall.cmd      卸载
status.ps1 / status.cmd            状态检测
README.md                          本说明
```

## 版本

- 插件版本：`2026.07.05.64`
- 注入缓存版本：`20260705-64`
- 已验证镜像：`cvat/ui:v2.44.3`

## 安全与公开发布说明

- 本仓库只包含 CVAT 中文助手外挂插件源码和安装/卸载/状态脚本。
- 不包含 CVAT 项目数据、标注数据、图片、模型、客户资料、账号、Token、密钥或公司内部文档。
- 插件通过只读挂载 JS/CSS/Nginx 配置工作；卸载后删除 override 并重建 `cvat_ui` 即可恢复官方页面。

## 目录结构

```text
cvat-zh-plugin.js                  中文词表、DOM 翻译、中文助手
cvat-zh-plugin.css                 中文助手样式
nginx-default.zh-plugin.conf       Nginx 外挂注入配置
install.ps1 / install.cmd          安装
uninstall.ps1 / uninstall.cmd      卸载
status.ps1 / status.cmd            状态检测
README.md                          使用说明
```
