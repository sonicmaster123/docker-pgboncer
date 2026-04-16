#!/bin/sh

set -e

# 健康检查脚本：通过 pgbouncer 连接数据库执行 SELECT 1

# 函数：检查环境变量是否存在
check_env_var() {
    local var_name="$1"
    if [ -z "$(eval echo \$$var_name)" ]; then
        echo "Error: Environment variable $var_name is required but not set."
        exit 1
    fi
}

# 确定使用的环境变量前缀（POSTGRES_* 或 DB_*）
# 优先检查 POSTGRES_* 前缀，如果不存在则检查 DB_* 前缀
if [ -n "$POSTGRES_HOST" ]; then
    DB_HOST="$POSTGRES_HOST"
elif [ -n "$DB_HOST" ]; then
    DB_HOST="$DB_HOST"
else
    echo "Error: Neither POSTGRES_HOST nor DB_HOST environment variable is set."
    exit 1
fi

if [ -n "$POSTGRES_PORT" ]; then
    DB_PORT="$POSTGRES_PORT"
elif [ -n "$DB_PORT" ]; then
    DB_PORT="$DB_PORT"
else
    echo "Error: Neither POSTGRES_PORT nor DB_PORT environment variable is set."
    exit 1
fi

if [ -n "$POSTGRES_DB" ]; then
    DB_NAME="$POSTGRES_DB"
elif [ -n "$DB_NAME" ]; then
    DB_NAME="$DB_NAME"
else
    echo "Error: Neither POSTGRES_DB nor DB_NAME environment variable is set."
    exit 1
fi

if [ -n "$POSTGRES_USER" ]; then
    DB_USER="$POSTGRES_USER"
elif [ -n "$DB_USER" ]; then
    DB_USER="$DB_USER"
else
    echo "Error: Neither POSTGRES_USER nor DB_USER environment variable is set."
    exit 1
fi

if [ -n "$POSTGRES_PASSWORD" ]; then
    DB_PASSWORD="$POSTGRES_PASSWORD"
elif [ -n "$DB_PASSWORD" ]; then
    DB_PASSWORD="$DB_PASSWORD"
else
    echo "Error: Neither POSTGRES_PASSWORD nor DB_PASSWORD environment variable is set."
    exit 1
fi

# 设置 PGPASSWORD 环境变量供 psql 使用
export PGPASSWORD="$DB_PASSWORD"

# 通过 pgbouncer 连接数据库执行 SELECT 1
# pgbouncer 监听在 localhost:6432
echo "Performing health check: connecting to pgbouncer on localhost:6432..."

# 使用 psql 连接到 pgbouncer，执行 SELECT 1
# 连接参数：
# -h localhost: 连接到本地 pgbouncer
# -p 6432: pgbouncer 端口
# -U $DB_USER: 数据库用户
# -d $DB_NAME: 数据库名
# -c "SELECT 1": 执行的 SQL 语句
# -w: 不提示输入密码（使用 PGPASSWORD 环境变量）
# -t: 只输出结果，不输出列名和其他信息
# -q: 安静模式，减少输出

if psql -h localhost -p 6432 -U "$DB_USER" -d "$DB_NAME" -c "SELECT 1" -w -t -q; then
    echo "Health check passed: Successfully connected to database through pgbouncer"
    exit 0
else
    echo "Health check failed: Could not connect to database through pgbouncer"
    exit 1
fi