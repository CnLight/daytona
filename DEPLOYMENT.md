# Daytona 沙盒项目 HTTP 部署指南

## 📋 项目概览

Daytona 是一个安全弹性的AI代码运行基础设施项目，包含以下核心服务：

- **API Service** (NestJS): 后端API服务器 (端口: 3001)
- **Dashboard** (React + Vite): 前端管理界面 (端口: 3000)  
- **Documentation** (Astro): 项目文档站点 (端口: 3002)
- **Proxy Service** (Go): 代理服务 (端口: 8080)
- **Database**: PostgreSQL 数据库
- **Cache**: Redis 缓存服务

## 🚀 快速部署

### 方式一：使用部署脚本（推荐）

```bash
# 给脚本执行权限
chmod +x deploy.sh

# 使用 Docker 部署（默认）
./deploy.sh

# 使用 PM2 部署
./deploy.sh --pm2

# 启用 SSL
./deploy.sh --ssl

# 查看帮助
./deploy.sh --help
```

### 方式二：手动 Docker 部署

```bash
# 1. 安装依赖
yarn install

# 2. 构建项目
yarn build:production

# 3. 启动 Docker 服务
docker-compose up -d

# 4. 查看服务状态
docker-compose ps
```

### 方式三：本地开发部署

```bash
# 安装依赖
yarn install

# 启动所有服务
yarn serve

# 或选择性启动服务
yarn serve:skip-runner  # 跳过 runner 和 daemon
yarn serve:skip-proxy   # 跳过 proxy 和 daemon
```

## 🔧 环境配置

### API 环境变量 (.env.api)
```env
NODE_ENV=production
PORT=3001
DATABASE_URL=postgresql://daytona:daytona@postgres:5432/daytona
REDIS_URL=redis://redis:6379
JWT_SECRET=your-jwt-secret-change-this
API_KEY=your-api-key-change-this
CORS_ORIGIN=http://localhost:3000
```

### Dashboard 环境变量 (.env.dashboard)
```env
VITE_API_URL=http://localhost:3001
VITE_WS_URL=ws://localhost:3001
```

## 🌐 服务访问地址

部署完成后，您可以通过以下地址访问各个服务：

- **主应用**: http://localhost:3000
- **API 服务**: http://localhost:3001
- **文档**: http://localhost:3002  
- **代理服务**: http://localhost:8080
- **健康检查**: http://localhost/health

## 📦 Docker 容器管理

### 基本命令
```bash
# 启动所有服务
docker-compose up -d

# 停止所有服务
docker-compose down

# 查看服务状态
docker-compose ps

# 查看服务日志
docker-compose logs -f

# 重启特定服务
docker-compose restart api

# 重新构建并启动
docker-compose up -d --build
```

### 服务扩展
```bash
# 扩展 API 服务到 3 个实例
docker-compose up -d --scale api=3

# 扩展 Dashboard 服务
docker-compose up -d --scale dashboard=2
```

## 🔄 PM2 进程管理

如果选择使用 PM2 部署：

```bash
# 查看进程状态
pm2 status

# 查看日志
pm2 logs

# 重启服务
pm2 restart ecosystem.config.js

# 停止服务
pm2 stop ecosystem.config.js

# 删除进程
pm2 delete ecosystem.config.js

# 监控面板
pm2 monit
```

## 🔐 SSL/HTTPS 配置

### 自动生成自签名证书
```bash
./deploy.sh --ssl
```

### 使用自定义证书
1. 将证书文件放置在 `ssl/` 目录下：
   - `ssl/cert.pem` - SSL 证书
   - `ssl/key.pem` - 私钥文件

2. 重启 nginx 服务：
```bash
docker-compose restart nginx
```

## 🔍 健康检查与监控

### 服务健康检查
```bash
# 检查所有服务
curl http://localhost/health

# 检查 API 服务
curl http://localhost:3001/api/health

# 检查 Dashboard
curl http://localhost:3000
```

### 日志监控
```bash
# Docker 日志
docker-compose logs -f [service-name]

# Nginx 访问日志
docker-compose exec nginx tail -f /var/log/nginx/access.log

# PM2 日志
pm2 logs --lines 100
```

## 🔧 故障排除

### 常见问题

**1. 端口被占用**
```bash
# 查看端口占用
lsof -i :3000
netstat -tulpn | grep :3000

# 杀死进程
kill -9 <PID>
```

**2. Docker 容器无法启动**
```bash
# 查看容器日志
docker-compose logs [service-name]

# 重新构建镜像
docker-compose build --no-cache [service-name]
```

**3. 数据库连接问题**
```bash
# 检查数据库容器状态
docker-compose ps postgres

# 连接到数据库
docker-compose exec postgres psql -U daytona -d daytona
```

### 性能优化

**1. 数据库优化**
```sql
-- 创建索引
CREATE INDEX IF NOT EXISTS idx_user_id ON sandboxes(user_id);
CREATE INDEX IF NOT EXISTS idx_created_at ON sandboxes(created_at);
```

**2. Redis 配置优化**
```bash
# 在 docker-compose.yml 中添加 Redis 配置
redis:
  command: redis-server --maxmemory 256mb --maxmemory-policy allkeys-lru
```

## 🚀 生产环境部署建议

### 安全配置
1. **更改默认密码和密钥**
2. **配置防火墙规则**
3. **启用 SSL/TLS**
4. **设置日志轮转**
5. **配置备份策略**

### 扩展性配置
1. **使用负载均衡器（如 HAProxy 或 AWS ALB）**
2. **配置多个 API 实例**
3. **使用外部数据库（如 AWS RDS）**
4. **配置 CDN（如 CloudFlare）**

### 监控配置
1. **集成 Prometheus + Grafana**
2. **配置告警规则**
3. **设置健康检查**
4. **日志聚合（如 ELK Stack）**

## 📝 维护命令

### 数据库维护
```bash
# 数据库备份
docker-compose exec postgres pg_dump -U daytona daytona > backup.sql

# 数据库还原
docker-compose exec -T postgres psql -U daytona -d daytona < backup.sql

# 运行数据库迁移
yarn migration:run
```

### 清理命令
```bash
# 清理 Docker 资源
docker system prune -a

# 清理部署环境
./deploy.sh --clean

# 清理日志文件
docker-compose exec nginx truncate -s 0 /var/log/nginx/access.log
```

## 📞 技术支持

如果在部署过程中遇到问题，请：

1. 查看服务日志获取错误信息
2. 检查环境配置文件
3. 确认所有依赖服务已正常启动
4. 参考官方文档：https://www.daytona.io/docs

---

**注意**: 这个部署指南适用于 Daytona 沙盒项目的 HTTP 部署。在生产环境中，请确保根据实际需求调整配置参数。