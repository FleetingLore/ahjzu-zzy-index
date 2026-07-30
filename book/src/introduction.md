# 简介

**Ducia Listing Framework** 是一个轻量级、插件化的文档管理系统。

## 设计理念

- **框架本体极简**：只定义接口契约，不绑定具体实现
- **一切皆插件**：存储、认证——通过插件注入
- **零硬编码**：所有可变信息集中在配置文件
- **动态角色**：不预设 admin/editor/viewer，部署者自定义

## 技术栈

| 层 | 技术 |
|----|------|
| 后端 | Rust + Actix-web 4 |
| 前端 | React 18 + TypeScript + Vite |
| 数据库（可选） | SQLite (rusqlite) |
| 身份认证 | JWT + bcrypt，或序列码 |
| 文档渲染 | react-markdown + KaTeX |
| 国际化 | JSON 语言包 |
| 管理入口 | Makefile |

## 项目结构

```text
ducia-listing-framework/
├── Makefile                # 所有操作入口
├── config/                 # 所有配置文件
│   ├── site.json           #   站点名称
│   ├── auth.json           #   JWT 密钥
│   ├── roles.json          #   动态角色定义
│   ├── sequence.json       #   序列码
│   ├── settings.json       #   功能开关
│   └── i18n/               #   语言资源文件
├── backend/
│   ├── ducia-core/         # 框架核心（trait 定义）
│   ├── plugins/            # 官方插件
│   │   ├── auth-simple/    #   序列码认证
│   │   ├── auth-db/        #   JWT + 数据库认证
│   │   ├── storage-fs/     #   文件系统存储
│   │   └── storage-sqlite/ #   SQLite 存储
│   ├── server/             # 二进制入口
│   └── wasm/               # WASM 共享逻辑
├── src/                    # 前端源码
│   ├── types/              #   TypeScript 类型
│   ├── hooks/              #   React Hooks
│   ├── components/         #   UI 组件
│   └── pages/              #   页面
├── scripts/                # 辅助脚本
│   └── deploy.conf.example #   部署配置模板
└── .github/workflows/      # CI/CD（不需要可删除）
```
