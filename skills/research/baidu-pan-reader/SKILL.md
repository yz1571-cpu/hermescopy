---
name: baidu-pan-reader
description: 读取百度网盘分享链接的文件列表并整理成层级清单
tags: [baidu, pandrive, file-listing]
version: 1
---

# 百度网盘分享链接文件读取

## 触发条件
用户提供百度网盘分享链接（pan.baidu.com/s/...）需要查看文件列表。

## 步骤

1. **打开链接**: `browser_navigate` 到分享链接URL（提取码如果在URL参数里会自动填入）
   - 如果页面要求输入提取码，找到输入框输入提取码后点击提交按钮

2. **进入根目录**: 点击主文件夹链接进入

3. **逐层浏览子文件夹** (depth-first, record siblings before diving):
   - 用 `browser_snapshot(full=true)` 获取当前页面所有文件/文件夹名，**先记录所有同级项**
   - 点击子文件夹链接进入下一级，重复浏览
   - 用 `browser_scroll(down)` + `browser_snapshot` 查看更多文件
   - **快速返回 — 用面包屑跳级**: 面包屑导航中，所有祖先文件夹名都是可点击链接（如"RTTP培训课程回放"），点击可直接跳回该层级，比反复点"返回上一级"（每次只退一层）快得多。深层嵌套时优先用面包屑一次跳回目标层级。
   - **每进入子文件夹后立即snapshot记录当前层级所有文件**，再决定是否继续深入

4. **整理输出**: 按用户要求的树形格式输出，包含文件名和大小
   - 格式示例:
     ```
     课程名
     ├── 子分类1
     │   文件1.pdf (大小)
     │   文件2.docx (大小)
     ├── 子分类2
     │   文件3.mp4 (大小)
     ```

## Output Formats

- **终端文本**: 默认树形格式输出到聊天窗口
- **Word文档**: 用户经常要求生成.docx放桌面。用 `python-docx` 生成：
  - 先 `pip install python-docx` 在 terminal 中（不是 execute_code sandbox）
  - 用 `write_file` 写脚本 + `terminal` 执行（execute_code sandbox 没有 docx 模块）
  - 按分类组织 heading 层级（一级=大项目，二级=子分类）
  - 每个文件用 `List Bullet` 样式，子文件夹用 bold + `List Bullet 2`

## Pitfalls

1. **delegate_task 子任务读网盘不稳定但可用** — 子任务浏览器连接有时成功有时 Connection error（约1/3成功率）。策略：可以派3个并行子任务，主线程同时手动读其他链接，最后合并所有来源的数据。即使子任务失败也不阻塞主线程进度。

2. **提取码可能不自动生效** — 即使URL带?pwd=xxx，有时仍跳转到提取码输入页（页面标题"百度网盘 请输入提取码"，snapshot为空）。需要手动在页面找到输入框输入提取码并提交。

3. **SPA页面Ctrl+S存HTML无用** — 百度网盘是Vue SPA，Ctrl+S保存的HTML文件只有空壳（JS/CSS骨架），所有文件列表数据都是JS动态渲染的。`read_file`解析保存的HTML搜不到任何文件名。**不要尝试解析SPA保存的HTML**。需要访问用户个人网盘内容时的降级链：
  1. **优先用 local-browser-control skill** 通过本地Chrome/Edge CDP（PowerShell杀进程 + 隔离profile，见local-browser-control skill pitfalls #8-9）
  2. CDP成功时，可以通过CDP操控浏览器登录百度网盘（填账号密码 + 勾选协议 + 点登录）
  3. **SMS验证码登录可行但必须秒填** — 百度网盘会发6位短信验证码，有效期约60秒。用户发验证码后**立刻type填入 + 立刻点提交**，中间不能做任何snapshot/截图/其他操作，否则验证码过期浪费用户时间和token。这是硬性要求，不是建议。
  4. CDP失败时，让用户在搜索结果页面 **Ctrl+A全选 + Ctrl+C复制 + 粘贴到聊天窗口**（纯文本，不是HTML）
  5. 或让用户截图搜索结果，agent用vision_analyze读取
  6. 最次选项：让用户直接提供分享链接，用云端浏览器读
4. **子文件夹嵌套很深** — 培训课程文件夹经常有3-4层嵌套（课程→模块→节→视频），逐层点击太慢。策略：进入2层后，如果内部结构一致（都是mp4视频），可以只记录层级结构不逐个展开。

5. **批量读链接效率** — 一个链接读完整棵树需要多次点击+快照，每个链接约2-3分钟。7个链接需要15-20分钟。给用户预期管理，每读完一个就汇报。

6. **提取码页面处理** — 如果navigate后snapshot为空或标题含"请输入提取码"，说明需要手动输入。用browser_snapshot查看是否有输入框，用browser_type填入提取码，再按Enter或点提交。

7. **数据不全也先出文档** — 不需要等所有链接都读完再生成Word。先用已有数据生成初版文档，后续子任务结果回来可以补充更新。用户通常希望尽快看到产出物。

8. **部分文件夹点击无反应** — 某些子文件夹链接（如"第五单元""第一单元"）多次点击后页面仍停留在父目录，snapshot内容不变。URL手动构造含中文路径时会触发 utf-8 编码错误。对策：(a) 尝试用 `browser_console` 执行 `window.location.href` 确认当前URL，然后构造目标URL navigate 过去；(b) 如果URL导航也失败（编码错误），跳过该文件夹并在最终输出中标注"(未展开)"；(c) 不要反复尝试同一失败的点击——2次不跳转就放弃，避免触发 idempotent_no_progress 警告。

## 注意事项
- 百度网盘未登录状态下可以查看分享文件列表
- 页面是动态加载的，snapshot可能不全，需要滚动
- 文件名中的链接可以直接点击进入子文件夹
- 面包屑导航中"返回上一级"用于回到上层目录
- 如果页面被截断（提示"more lines truncated"），需要继续滚动
