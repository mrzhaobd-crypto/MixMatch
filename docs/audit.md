# MixMatch 期末核对 · 2026-12-23

按[课程清单](https://gai3008-final-a6099841.miri.dev/notice.html)和本地课程仓库的 `docs/guide/submission-checklist.md` 复核。截止按 [LearnUs](https://ys.learnus.org/mod/assign/view.php?id=4665071) 的 12 月 23 日 23:58（韩国时间）安排。仓库仅保留在本机。

| 项 | 状态 | 依据或待办 |
|---|---|---|
| 01 问题 | 已写明 | [原计划与成功条件](goal.md)。第一口发现味道或口感不符合期望是规划中的旅程低点。 |
| 02 五屏 | 已验证 | [流程截图](validation.md)与 [Flutter 测试](../test/app_test.dart)。 |
| 03 技术与数据 | 已验证 | [六项实现](../README.md)、[四种状态](validation.md)、[写入日志画面](screenshots/api.png)、[跨进程重启](../test/http_test.dart)。 |
| 04 真机 | 部分完成 | [安装结果](ios-install.txt)。待解锁后复核，拍安装照片和 30 秒操作视频。 |
| 05 商店页 | 已制作 | [含三张界面的虚拟商店图](store.png)。 |
| 06 动画 | 已验证 | 选中卡片通过 Hero 进入详情。自动测试模拟 Reduce Motion，真机系统开关未复核。 |
| 07 AI 使用 | 已记录 | [README 第 7 节](../README.md)及每次提交末行。App 和商店页标注 AI 辅助插画及文字。 |
| 08 诱导式设计 | 已实现 | [默认勾选示例](screenshots/06-ethics.png)。可切换为主动同意，无真实通知或授权。发表时展示两种结果。 |
| 09 期中对照 | 待确认 | 下表列三处可核实变化。现有资料无法证明老师同意换题。 |
| 10 两张图 | 已绘制 | [README 第 4 节](../README.md) 的架构与数据流 Mermaid 图。 |
| 11 真人试用 | 待实测 | [匿名记录表](user-test.md)。课程收集 2–3 人反馈，原目标需 5 名成人，其中 4 人在 180 秒内达标。 |
| 12 提交过程 | 本地可查 | 用 `git log --format="%h %an %s"` 核对作者与每个阶段。 |
| 13 AI 末行 | 本地可查 | 用 `git log --format=%B` 核对工具、采纳、修改和舍弃。 |
| 14 五份文件 | 已齐 | [README](../README.md)、[AGENTS](../AGENTS.md)、[goal](goal.md)、[menu](menu.md)、[progress](progress.md)。 |
| 15 版本 | 仅本机 | 检查 `git rev-parse HEAD 'v2.0^{}'` 两行一致。暂未推送，没有可提交的 GitHub URL。 |
| 16 来源和隐私 | 已检查项目 | 依赖和图片来源见 README。私有数据库和设备信息未打包。对外分享前另查视频通知、测试中个人资料及 Git 作者邮箱。 |
| 17 发表 | 待本人完成 | 6 分钟内，含本人声音、幻灯片与真机画面。提交部分公开的 YouTube 链接及 PPT 或 PDF。 |
| 18 回看 | 待录制后完成 | 全程检查声音、文字、操作和链接访问。 |
| 19 同伴反馈 | 待本人完成 | 面向两名同学，每人写保留点、建议、问题各一行。 |

另交第 11–15 周作品集与成长反思卡。需按真实周次提供练习、困难、解决过程、下一步和证据。

## 중간 프로젝트와 비교한 세 가지 변화

확인한 중간 과제는 NoteQuiz이고 기말 계획은 MixMatch다. 아래 비교는 두 프로젝트의 실제 코드에 근거한다. 동일 앱을 확장했다거나 주제 변경을 승인받았다고 단정할 수 없다.

| 항목 | NoteQuiz | MixMatch |
|---|---|---|
| 입력 검증 | `lib/screens/input.dart`의 LectureInputScreen이 빈 강의 입력을 확인했다. | [TastePage](../lib/taste.dart)는 맛 단계, 선호와 제외 충돌을 확인하고 [ReviewForm](../lib/detail.dart)은 필수 평가와 300자 메모를 검사한다. |
| 상태 범위 | `lib/screens/quiz.dart`의 QuizBody가 문항의 선택값을 setState로 바꿨다. | [MixMatchViewModel](../lib/data.dart)은 상세에서 저장한 즐겨찾기와 평가를 내 기록에 공유한다. |
| 통신과 저장 | `lib/api.dart`의 getRows는 HTTP GET으로 자료를 읽었다. | [RecipeRepository](../lib/data.dart)는 레시피와 풍미를 결합하고 POST·PATCH·DELETE로 기록을 관리한다. 서버와 클라이언트를 재시작한 후에도 값을 읽는지 검사했다. |

## 真机复核路线

同一私人 Wi-Fi 下保持 Mac 服务运行。先拍到主屏幕上的 MixMatch，再开始录屏。打开应用 → 취향으로 찾기 → 在 제외 재료 选择 민트 → 추천 보기 → 核对 팔로마 的推荐理由 → 저장하기 → 평가 쓰기 → 选择评价后保存 → 내 기록 보기。重新打开应用，核对偏好、收藏和评价。录屏时避免出现通知和账户信息。演示用评价不计入试用者反馈。
