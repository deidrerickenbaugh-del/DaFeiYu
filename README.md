# 大肥鱼 · DaFeiYu

**作者及转载署名：B站地球OL官方**

来自 VRChat「大肥鱼 AI 陪伴室」的角色模型、骨骼、动作和小脸盆。

## Unity
使用 Unity 2022.3.22f1 内置渲染管线。将 Assets 下的 DaFeiYu 文件夹和 DaFeiYu.meta 一起复制到工程 Assets 中，保留所有 .meta。把 DaFeiYu.prefab 拖入场景即可。Animator 中有呼吸、走路、小跑、挥手、弹跳、歪头和 15 段 Take 动捕。可在 Animation 窗口逐个预览。

Basin.prefab 是独立脸盆。角色头部也保留了隐藏的佩戴网格和收起呆毛的替换网格，需自行控制显隐。此包没有地图交互脚本、AI 服务或 VRChat 上传绑定。

## 角色声音
Assets/DaFeiYu/Voice 收录 9 段地图角色原声。按地图原有顺序分别为开心2、开心、开心3、兴奋与开心、感叹、疑惑、沮丧与同情、哼小调、少见的歌声。可直接拖入 AudioSource 的 AudioClip 栏播放。预制体没有自动触发声音的脚本。

## Blender
用 Blender 5.2 打开 Source/DaFeiYu.blend。角色有 48 根骨骼，选中骨架后可在动作编辑器中切换 6 个基础动作。脸盆是旁边独立的 Basin 对象，材质近似还原 Unity 效果。Source/DaFeiYu.glb 是带绑定和 6 个基础动作的角色交换文件，不含脸盆。15 段额外动画位于 Unity 的 Model/Captures 目录。

## 授权
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.zh-hans) 允许商用、改模和再发布。请保留署名、附上来源与许可链接，并注明改动。

署名示例：大肥鱼（DaFeiYu）｜B站地球OL官方｜https://github.com/deidrerickenbaugh-del/DaFeiYu｜CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ ｜改动（填写实际改动）


