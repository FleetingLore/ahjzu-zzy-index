/** 应用部署的子路径前缀，与 vite.config.js 中的 base 保持一致 */
export const BASE_PATH = '/zzy'

/** 去掉路径中的 BASE_PATH 前缀，用于路由匹配 */
export function stripBase(pathname: string): string {
  if (pathname.startsWith(BASE_PATH)) {
    return pathname.slice(BASE_PATH.length) || '/'
  }
  return pathname
}
