# 构建 Vite 前端产物。
FROM node:24-bookworm-slim AS web-build

RUN npm install --global pnpm@12.6.0

WORKDIR /app
# 依赖下载单独成层：只在 lockfile 或 workspace 配置变化时失效，CI 的 GHA 层缓存可直接复用。
COPY pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm fetch
COPY . .
RUN pnpm install --offline --frozen-lockfile --ignore-scripts
RUN pnpm --filter @infinite-canvas/web build

# 运行镜像：只启动静态前端，AI 请求由浏览器前台直连用户自己的接口。
FROM nginx:1.27-alpine

COPY --from=web-build /app/apps/web/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY apps/web/docker-entrypoint.sh /docker-entrypoint.d/40-runtime-config.sh
RUN chmod +x /docker-entrypoint.d/40-runtime-config.sh

EXPOSE 3000
