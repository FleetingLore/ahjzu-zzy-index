# ducia-listing-framework
# 所有操作通过 make 执行

.PHONY: dev stop build deploy nginx clean

# ---- 配置（首次使用请修改 scripts/deploy.conf） ----
-include scripts/deploy.conf

# ---- 本地开发 ----
dev:
	./scripts/run-dev.sh

stop:
	./scripts/stop-dev.sh

# ---- 构建 ----
build:
	npm install
	npm run build
	cd backend && cargo build --release

# ---- 部署 ----
deploy:
	@./deploy.sh deploy

nginx:
	@./deploy.sh nginx

# ---- 文档 ----
deploy-docs:
	@./scripts/build-docs.sh

# ---- 清理 ----
clean:
	rm -rf dist backend/target
