import { describe, expect, it } from 'vitest';
import { communityRoutes } from './communityRoutes';

describe('社区路由', () => {
  it('提供社区入口，频道和内容均可独立打开', () => {
    expect(communityRoutes.path).toBe('/community');
    expect(communityRoutes.children?.map(route => route.path)).toEqual(
      ['', 'channels/:key', 'directory', 'contents/:id', 'search', 'publish', 'me', 'warroom', 'dikw', 'ops-radar', 'security-center'],
    );
    // 旧社区内的运营工具入口均重定向到运营分析平台
    expect(communityRoutes.children?.slice(7).every(route => typeof route.redirect === 'string')).toBe(true);
  });
});
