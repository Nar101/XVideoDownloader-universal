# X Video Downloader

本地 macOS 小工具：粘贴 X/Twitter 原文链接，点击 `Download Best`，用本机 `yt-dlp` 下载最高质量视频。

## 使用

双击：

```text
X Video Downloader.app
```

下载文件固定保存到系统下载文件夹：

```text
~/Downloads
```

如果访问 X 需要本机代理，在 `Proxy` 里填代理地址，例如：

```text
http://127.0.0.1:1082
```

普通公开视频不用勾 `Use Chrome session`。如果需要登录态才能访问，再勾它试试。

如果 `yt-dlp` 默认的 X/Twitter GraphQL 路径报告没有视频，App 会自动再用 syndication API 重试一次。
如果 X 自己的匿名接口仍然找不到视频，App 会再尝试公开解析接口：

```text
api.fxtwitter.com
api.vxtwitter.com
```

解析成功后，App 会把拿到的 `video.twimg.com` 直链继续交给 `yt-dlp` 下载。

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
