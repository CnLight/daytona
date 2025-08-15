#!/bin/bash

# Daytona 部署脚本
# 用于生产环境的 HTTP 部署

set -e

echo "🚀 开始部署 Daytona 项目..."

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 函数：打印带颜色的消息
print_message() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查必要工具
check_requirements() {
    print_message "检查系统要求..."
    
    if ! command -v docker &> /dev/null; then
        print_error "Docker 未安装，请先安装 Docker"
        exit 1
    fi
    
    if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
        print_error "Docker Compose 未安装，请先安装 Docker Compose"
        exit 1
    fi
    
    if ! command -v yarn &> /dev/null; then
        print_error "Yarn 未安装，请先安装 Yarn"
        exit 1
    fi
    
    print_message "✅ 系统要求检查通过"
}

# 构建项目
build_project() {
    print_message "构建项目..."
    
    # 安装依赖
    print_message "安装依赖..."
    yarn install
    
    # 构建生产版本
    print_message "构建生产版本..."
    yarn build:production
    
    print_message "✅ 项目构建完成"
}

# 创建环境文件
create_env_files() {
    print_message "创建环境配置文件..."
    
    # API 环境变量
    if [ ! -f ".env.api" ]; then
        cat > .env.api << EOF
NODE_ENV=production
PORT=3001
DATABASE_URL=postgresql://daytona:daytona@postgres:5432/daytona
REDIS_URL=redis://redis:6379
JWT_SECRET=your-jwt-secret-change-this
API_KEY=your-api-key-change-this
CORS_ORIGIN=http://localhost:3000
EOF
        print_warning "已创建 .env.api 文件，请修改其中的配置"
    fi
    
    # Dashboard 环境变量
    if [ ! -f ".env.dashboard" ]; then
        cat > .env.dashboard << EOF
VITE_API_URL=http://localhost:3001
VITE_WS_URL=ws://localhost:3001
EOF
        print_warning "已创建 .env.dashboard 文件，请根据需要修改"
    fi
    
    print_message "✅ 环境文件创建完成"
}

# 创建SSL目录和自签名证书（可选）
setup_ssl() {
    if [ "$1" = "--ssl" ]; then
        print_message "设置SSL证书..."
        
        mkdir -p ssl
        
        if [ ! -f "ssl/cert.pem" ] || [ ! -f "ssl/key.pem" ]; then
            print_message "生成自签名SSL证书..."
            openssl req -x509 -newkey rsa:4096 -keyout ssl/key.pem -out ssl/cert.pem -days 365 -nodes \
                -subj "/C=US/ST=State/L=City/O=Organization/CN=localhost"
            print_warning "已生成自签名证书，生产环境请使用有效的SSL证书"
        fi
        
        print_message "✅ SSL设置完成"
    fi
}

# Docker部署
deploy_with_docker() {
    print_message "使用 Docker 部署..."
    
    # 停止现有容器
    print_message "停止现有容器..."
    docker-compose down || docker compose down || true
    
    # 构建镜像
    print_message "构建 Docker 镜像..."
    docker-compose build || docker compose build
    
    # 启动服务
    print_message "启动服务..."
    docker-compose up -d || docker compose up -d
    
    # 等待服务启动
    print_message "等待服务启动..."
    sleep 10
    
    # 检查服务状态
    print_message "检查服务状态..."
    docker-compose ps || docker compose ps
    
    print_message "✅ Docker 部署完成"
}

# PM2部署
deploy_with_pm2() {
    print_message "使用 PM2 部署..."
    
    # 检查PM2是否安装
    if ! command -v pm2 &> /dev/null; then
        print_message "安装 PM2..."
        npm install -g pm2
    fi
    
    # 停止现有进程
    print_message "停止现有PM2进程..."
    pm2 stop ecosystem.config.js || true
    pm2 delete ecosystem.config.js || true
    
    # 启动服务
    print_message "启动PM2服务..."
    pm2 start ecosystem.config.js
    
    # 保存PM2配置
    pm2 save
    
    # 设置开机自启
    pm2 startup
    
    print_message "✅ PM2 部署完成"
}

# 健康检查
health_check() {
    print_message "执行健康检查..."
    
    # 检查主要服务
    services=("http://localhost:3000" "http://localhost:3001/api/health" "http://localhost:3002")
    
    for service in "${services[@]}"; do
        if curl -f "$service" > /dev/null 2>&1; then
            print_message "✅ $service 运行正常"
        else
            print_warning "⚠️  $service 可能未正常启动"
        fi
    done
}

# 显示部署信息
show_info() {
    print_message "🎉 部署完成！"
    echo ""
    echo -e "${BLUE}服务访问地址：${NC}"
    echo "  - 主应用 (Dashboard): http://localhost:3000"
    echo "  - API 服务: http://localhost:3001"
    echo "  - 文档: http://localhost:3002"
    echo "  - 代理服务: http://localhost:8080"
    echo ""
    echo -e "${BLUE}管理命令：${NC}"
    if [ "$DEPLOY_METHOD" = "docker" ]; then
        echo "  - 查看日志: docker-compose logs -f"
        echo "  - 停止服务: docker-compose down"
        echo "  - 重启服务: docker-compose restart"
    else
        echo "  - 查看日志: pm2 logs"
        echo "  - 停止服务: pm2 stop ecosystem.config.js"
        echo "  - 重启服务: pm2 restart ecosystem.config.js"
    fi
    echo ""
}

# 清理函数
cleanup() {
    if [ "$1" = "--clean" ]; then
        print_message "清理部署环境..."
        docker-compose down -v || docker compose down -v || true
        pm2 stop ecosystem.config.js || true
        pm2 delete ecosystem.config.js || true
        print_message "✅ 清理完成"
        exit 0
    fi
}

# 主函数
main() {
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                    Daytona 部署脚本                            ║"
    echo "║                   HTTP 生产环境部署                            ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    # 解析参数
    DEPLOY_METHOD="docker"
    SSL_ENABLED=false
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --pm2)
                DEPLOY_METHOD="pm2"
                shift
                ;;
            --docker)
                DEPLOY_METHOD="docker"
                shift
                ;;
            --ssl)
                SSL_ENABLED=true
                shift
                ;;
            --clean)
                cleanup --clean
                ;;
            --help)
                echo "使用方法: $0 [选项]"
                echo "选项:"
                echo "  --docker    使用 Docker 部署 (默认)"
                echo "  --pm2       使用 PM2 部署"
                echo "  --ssl       启用 SSL (生成自签名证书)"
                echo "  --clean     清理部署环境"
                echo "  --help      显示帮助信息"
                exit 0
                ;;
            *)
                print_error "未知参数: $1"
                echo "使用 --help 查看可用选项"
                exit 1
                ;;
        esac
    done
    
    # 执行部署流程
    check_requirements
    build_project
    create_env_files
    
    if [ "$SSL_ENABLED" = true ]; then
        setup_ssl --ssl
    fi
    
    if [ "$DEPLOY_METHOD" = "docker" ]; then
        deploy_with_docker
    else
        deploy_with_pm2
    fi
    
    sleep 5
    health_check
    show_info
}

# 错误处理
trap 'print_error "部署过程中发生错误"; exit 1' ERR

# 运行主函数
main "$@"