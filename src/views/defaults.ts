/**
 * 默认视图注册 — 在应用入口调用，注册内置的 3 个视图。
 * 添加新页面只需在此文件中加一条 register()。
 */

import { viewRegistry } from "./registry";
import Listing from "../pages/Listing";
import DocPage from "../pages/DocPage";
import AdminPage from "../pages/AdminPage";
import type { ViewProps } from "./registry";
import { BASE_PATH } from "../utils/basePath";

/** 去掉 BASE_PATH 前缀 */
const strip = (path: string) => {
    if (path.startsWith(BASE_PATH)) return path.slice(BASE_PATH.length) || "/";
    return path;
};

/** 注册所有默认视图 */
export function registerDefaultViews() {
    // 文档列表
    viewRegistry.register({
        name: "listing",
        match: (path) => {
            const p = strip(path);
            if (p === "/" || p === "/listing") return "listing";
            return null;
        },
        component: () => {
            // ⚠️ Listing 需要额外 props（siteName, cats 等），这里用别名模式处理
            // 实际渲染时由 App.tsx 通过 viewRegistry 获取外部状态注入
            throw new Error("Listing view requires app state injection");
        },
    });

    // 管理面板（必须在 doc 之前注册，因为 /listing/lib/0 同时匹配两者）
    viewRegistry.register({
        name: "admin",
        match: (path) => {
            const p = strip(path);
            if (p === "/listing/lib/0") return "admin";
            return null;
        },
        component: () => {
            throw new Error("AdminPage view requires app state injection");
        },
    });

    // 文档详情
    viewRegistry.register({
        name: "doc",
        match: (path) => {
            const p = strip(path);
            const m = p.match(/^\/listing\/lib\/(\d+)$/);
            if (m && m[1] !== "0") return "doc";
            return null;
        },
        component: () => {
            throw new Error("DocPage view requires app state injection");
        },
    });
}
