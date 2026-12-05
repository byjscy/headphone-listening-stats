# 耳机使用统计

把 iPhone「健康」导出的记录传到电脑上，就能按耳机查看听了多久、用了几次，以及播放音量的变化。

想先看看效果，可以直接用 Edge 或 Chrome 打开下载好的 [HeadphoneStats.html](HeadphoneStats.html)，点「查看示例」。

## 使用方法

1. 在 iPhone 上打开「健康」App，点击右上角的个人头像，滑到底部选择「导出所有健康数据」。
2. 将导出的 ZIP 文件传到电脑。
3. 在 GitHub 上打开 [HeadphoneStats.html](HeadphoneStats.html)，点击文件页右上角的下载按钮，将 HTML 保存到电脑。
4. 用新版 Edge 或 Chrome 打开下载的 HTML，点击「导入 Apple 健康数据」，选择 ZIP 文件或解压后的 `export.xml`。
5. 选一副耳机和日期范围。如果 ZIP 打不开，先手动解压，再选里面的 `export.xml`。

快捷范围有 7 天、30 天、90 天、1 年和全部。「最近 7 天」从这副耳机最后一条记录往前算。

## 统计口径

- 同一副耳机的相邻播放记录间隔超过 3 分钟时，计为新的一次使用。使用时长只累计实际记录的播放区间，同一副耳机的重叠区间会去重。
- 平均音量按有音量读数的播放时长加权。超过 80 dB 的比例也以有音量读数的时长为分母。
- 如果导出记录缺少独立设备标识，同型号的耳机可能被合并统计。

## 数据隐私

程序在本机浏览器中读取和分析导出文件。使用时无需登录，健康数据不会上传到 GitHub。

本项目在开发过程中使用了 AI 辅助编写和整理文档。

## 卸载（Windows）

关闭程序，在解压的 `headphone-listening-stats-main` 或克隆的 `headphone-listening-stats` 文件夹中双击 [uninstall-headphone-listening-stats.cmd](uninstall-headphone-listening-stats.cmd)。先核对窗口里列出的完整路径，输入 `headphone-listening-stats` 确认，直接回车即可取消。

如果只下载了 `HeadphoneStats.html`，可以单独下载同版本的卸载程序，放到该文件旁边运行。

卸载程序按本版本清单核对文件名和 SHA-256。自己改过的文件、个人数据、其他软件和共享环境均保留。原始 ZIP、Git 历史和目录也会保留。遇到文件占用会提示并保留卸载程序，关闭软件后可重试。
