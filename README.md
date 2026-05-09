# Universal Video Downloader

本地 macOS 小工具：粘贴任意视频页面 URL，点击 `Add Download` 加入队列，用本机 `yt-dlp` 尽量下载最高质量视频。

它不是“任何网站 100% 都能下”的魔法工具，而是一个最大覆盖率下载器：

- 普通视频网站：直接交给 `yt-dlp`
- 网页直链视频：`.mp4`、`.m3u8`、`.mpd` 等直接交给 `yt-dlp`
- 需要登录的网站：可勾选 `Use Chrome session`
- 抖音：自动把短链/旧分享链解析成标准视频链接，再交给 `yt-dlp`
- X/Twitter：使用专门 fallback：GraphQL -> syndication -> fxtwitter/vxtwitter
- 并行任务：最多 3 个任务同时下载，更多 URL 会自动排队

## 使用

双击：

```text
Universal Video Downloader.app
```

下载文件固定保存到系统下载文件夹：

```text
~/Downloads
```

如果访问 X 需要本机代理，在 `Proxy` 里填代理地址，例如：

```text
http://127.0.0.1:1082
```

普通公开视频不用勾 `Use Chrome session`。如果页面需要登录态才能访问，再勾它试试。

抖音公开视频通常可以直接加到队列。遇到 `Fresh cookies` 或验证失败时，先在 Chrome 里打开抖音视频并完成验证，再勾选 `Use Chrome session` 重新添加链接。

如果 `yt-dlp` 默认的 X/Twitter GraphQL 路径报告没有视频，App 会自动再用 syndication API 重试一次。
如果 X 自己的匿名接口仍然找不到视频，App 会再尝试公开解析接口：

```text
api.fxtwitter.com
api.vxtwitter.com
```

解析成功后，App 会把拿到的 `video.twimg.com` 直链继续交给 `yt-dlp` 下载。

不能保证的情况：

- DRM 加密视频，比如 Netflix、Disney+、部分课程平台
- 只在 App 内播放、网页不给真实媒体地址的网站
- 严格反爬、频繁变接口的网站
- 需要付费/权限但 Chrome 登录态也拿不到资源的内容
- 直播回放还没生成、或分片临时签名过期的内容

## 开发

重新编译：

```sh
./build.sh
```

源码入口：

```text
XVideoDownloader.m
```

依赖：

```text
yt-dlp
ffmpeg
```

当前机器上 `yt-dlp` 和 `ffmpeg` 已经在 `/opt/homebrew/bin`。

## GitHub 下载包

如果只是上传到 GitHub Releases，不走 Developer ID，也可以发布未签名版。默认发布包会要求内置 `yt-dlp`、`ffmpeg`、`ffprobe`，这样用户只下载 App 就能用。

发布前先放入可再分发的 macOS 二进制工具：

```text
vendor/bin/yt-dlp
vendor/bin/ffmpeg
vendor/bin/ffprobe
```

`yt-dlp` 建议使用官方 GitHub Release 里的 `yt-dlp_macos`，并保存为 `vendor/bin/yt-dlp`。`ffmpeg` / `ffprobe` 需要使用可再分发的 macOS 静态二进制，不能直接把本机 Homebrew 的 `/opt/homebrew/bin/ffmpeg` 打包进去，因为它依赖本机 Homebrew 库。

然后运行：

```sh
./scripts/package_github_release.sh
```

脚本会输出：

```text
dist/UniversalVideoDownloader-1.0-macOS-unsigned.zip
```

上传这个 zip 到 GitHub Release 即可。用户第一次打开时，macOS 可能提示无法验证开发者，需要右键点击 App 再选择 `Open`。

如果你接受让用户自己安装 `yt-dlp` / `ffmpeg`，也可以生成不内置工具的包：

```sh
REQUIRE_BUNDLED_TOOLS=0 ./scripts/package_github_release.sh
```

仓库里还带了 GitHub Actions 发布流程：

```text
.github/workflows/release.yml
```

它会在 GitHub 服务器上下载 `yt-dlp_macos`，再下载 macOS x86_64 / arm64 的 `ffmpeg-ffprobe-static` 二进制并用 `lipo` 合成 universal `ffmpeg` / `ffprobe`。推送 tag 后会自动生成 GitHub Release：

```sh
git tag v1.0
git push origin v1.0
```
