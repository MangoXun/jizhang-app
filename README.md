# 记账本 · v28.4

一个完全离线的安卓记账应用。没有网络请求，没有账号，数据只存在手机本地。

- 包名：`com.dsh.jizhang`
- 版本：**28.4**（versionCode 32）
- minSdk 24 / targetSdk 34
- 图标：芒果（绿颊锥尾鹦鹉）的照片

## 目录

```
app/AndroidManifest.xml
app/assets/index.html          界面与全部逻辑（约 53 KB）
app/res/drawable/ic_launcher.png
app/src/com/dsh/jizhang/       MainActivity.java、MyChromeClient.java
build/build.ps1                构建脚本（7 步）
apk/jizhang-v23.apk            旧版安装包
apk/jizhang-v28.apk            上一版
apk/jizhang-v28.1.apk          上一版
apk/jizhang-v28.2.apk          上一版
apk/jizhang-v28.3.apk          上一版
apk/jizhang-v28.4.apk          最新版已签名安装包，约 293 KB
```

## 构建

需要 JDK 21、Android SDK build-tools 34、platform android-34，放在 `D:\android-tools` 下。
改好 `build.ps1` 里的 `$root` 之后直接运行：

```
powershell -ExecutionPolicy Bypass -File build.ps1
```

脚本依次做：aapt2 编译资源 → 链接 → javac → d8 → 合并 dex 进 APK → zipalign → apksigner 签名。

产物在 `out/jizhang.apk`。

## 功能

- 支出 / 收入两种记录，分类可改
- 每条记录能改能删
- 多账本，可新建、切换
- 存档与回档（手动 / 自动 / 回档三个页签）
- 按天分组，每天显示小计，支持补记前几天的账
- 本期记录、分类小计可折叠（状态记住）
- 本期记录默认只显示今天；「更早 N 天」可展开，里面按天折叠
- 自绘日历（避开系统日期框）
- 周期起始日可设（生活费 15 号发，就设 15）
- 深色 / 浅色主题
- 自定义背景图（自动压缩后存本地）
- 导出 / 导入备份（JSON 文本）
- 顶部显示当天日期
- 收入逐条可选「计入可花」：勾了才进还能花，不勾不计
- 恢复存档后自动翻到数据所在的那一期

## 数据

存在 WebView 的 `localStorage` 里。卸载应用会一并清掉，所以换手机或重装前，先用「导出备份」。

## 备注

这是某段时间里一点点改出来的东西。版本号从 1 爬到 28.4，中间修过背景层级、滚动链、原生弹窗、恢复存档空白这几个坑。