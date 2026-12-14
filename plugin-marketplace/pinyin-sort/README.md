# 中文拼音排序增强（官方插件）

适用于支持 `library.sortKey` 的 SylphyMusic 版本。安装、启用后，在插件设置的「曲库名称排序」选择本插件。选择默认或停用插件可恢复原生排序。首次生成排序键需要处理已有曲库；后续新增名称增量处理。插件工具中提供「排序状态」页面，可手动刷新。1.1.12 可查看本次运行生成的排序键数和批次，无法读取宿主全库进度；支持 library.sort.status 的新版宿主可查看实际已处理数、总数、选择及生效状态。支持进度显示的宿主也在插件卡片及插件设置中显示进度。

支持简繁体常见汉字及部分扩展汉字，按无声调全拼排序，中英文混排，兼容字符规范化，不更改歌曲显示名称。字典使用普通话常用读音，不能识别所有多音字词组；未收录字符保留原样。仅请求 `library.sort`，无网络或文件权限。词库随插件独立安装，不进入宿主包体。

数据： [pinyin-data 固定版本](https://github.com/mozillazg/pinyin-data/tree/056e333e26926c3f532519264ec32a6c71aafed2)，共 44356 个映射。授权见 NOTICE.txt，并内嵌于脚本及安装包。
重新生成：在仓库根目录运行 `node plugin-marketplace/pinyin-sort/generate.mjs`；再用 `node tool/plugins/pack.mjs plugin-marketplace/pinyin-sort/manifest.json plugin-marketplace/pinyin-sort/main.js <新输出文件>` 打包。
当前版本 0.2.0，API 0.2.0，需 SylphyMusic 1.1.15+129 或兼容版本；安装包 161107 字节，SHA-256：`39fb11184466ef311b5f28b80b2ad1527ac6dd513e3cfcf58e0b7334535ff32b`。
