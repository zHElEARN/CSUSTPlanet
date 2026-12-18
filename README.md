<img src="CSUSTPlanet/Resources/Assets.xcassets/MinimalLogo.imageset/logo_minimal.png" alt="云岭星球" height="64">

# CSUSTPlanet

云岭星球是面向长沙理工大学学生的校园服务工具，本仓库为 iOS、iPadOS 与 macOS 原生客户端。应用支持课表与日程、成绩与绩点、考试安排、课程与学习通作业、宿舍电量、空教室、校园地图、桌面小组件及实时活动等功能。

本应用的校园网络层由 [CSUSTKit](https://github.com/zHElEARN/CSUSTKit) 提供支持，支持 iOS 17.0、iPadOS 17.0 及 macOS 14.0 以上系统。

## 下载安装

请前往 [云岭星球官网](https://planet.zhelearn.com) 获取最新版本的下载方式。

## 本地构建

由于云岭星球集成了一些特定的 App Capabilities，完整构建本项目需要具备 Apple Developer Program 会员资格，使用免费开发者账号可能导致签名失败或无法正常编译。

1. 克隆项目

   ```bash
   git clone https://github.com/zHElEARN/CSUSTPlanet.git
   cd CSUSTPlanet
   ```

2. 项目配置

   云岭星球使用 `.xcconfig` 文件与环境变量来管理构建配置和签名信息。在构建前，请先准备以下配置：

   - **构建配置**

     复制配置模板，并填入你的开发者 Team ID、Bundle Prefix 与后端地址等信息：

     ```bash
     cp Configs/User.xcconfig.template Configs/User.xcconfig
     ```

   - **环境变量**

     仅在使用 Fastlane 进行证书同步或发布时需要。复制环境变量模板并填入相应信息：

     ```bash
     cp .env.template .env
     ```

3. 安装工具与依赖

   安装用于生成开源许可列表的 LicensePlist：

   ```bash
   brew install licenseplist
   ```

   如需使用 Fastlane 进行证书同步或发布，请通过 Bundler 安装 Ruby 依赖：

   ```bash
   gem install bundler
   bundle install
   bundle exec fastlane ios sync_certs
   bundle exec fastlane mac sync_certs
   ```

4. 运行项目

   使用 Xcode 打开 `CSUSTPlanet.xcodeproj`，确认签名配置后即可构建并运行项目。

## 相关项目

| 仓库 | 说明 |
| --- | --- |
| [CSUSTPlanet](https://github.com/zHElEARN/CSUSTPlanet) | 云岭星球 iOS、iPadOS 与 macOS 客户端 |
| [CSUSTPlanet-Android](https://github.com/zHElEARN/CSUSTPlanet-Android) | 云岭星球 Android 客户端 |
| [CSUSTKit](https://github.com/zHElEARN/CSUSTKit) | 长沙理工大学校园服务 Swift 库 |
| [csustkit-rs](https://github.com/zHElEARN/csustkit-rs) | 长沙理工大学校园服务 Rust 库 |
| [go-csust-planet](https://github.com/zHElEARN/go-csust-planet) | 云岭星球配套后端服务与管理后台 |
| [csust-planet-share](https://github.com/zHElEARN/csust-planet-share) | 云岭星球官网与多端下载分享页 |

## 贡献

欢迎为 CSUSTPlanet 做出贡献，你可以 Fork 本仓库，完成修改后提交 Pull Request。

如果你在使用过程中遇到问题或有改进建议，也欢迎提交 Issue。

## 许可证

本项目采用 [MIT License](LICENSE) 开源。

---

_免责声明: 本项目仅供学习与技术研究使用，请勿用于任何非法用途。在使用过程中请遵守学校相关网络安全规定。_
