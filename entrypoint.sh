#!/bin/sh

set -e

echo "Starting PgBouncer entrypoint script..."

# 检查必要的环境变量
required_vars="DB_HOST DB_PORT DB_NAME DB_USER DB_PASSWORD"
for var in $required_vars; do
    if [ -z "$(eval echo \$$var)" ]; then
        echo "Error: Environment variable $var is required but not set."
        exit 1
    fi
done

# 检查 pgbouncer.ini.template 是否存在
if [ ! -f "/etc/pgbouncer/pgbouncer.ini.template" ]; then
    echo "Error: pgbouncer.ini.template not found in /etc/pgbouncer/"
    exit 1
fi

# 生成 pgbouncer.ini 文件
echo "Generating pgbouncer.ini from template..."
cp /etc/pgbouncer/pgbouncer.ini.template /etc/pgbouncer/pgbouncer.ini

# 替换环境变量
sed -i "s/\${DB_HOST}/$DB_HOST/g" /etc/pgbouncer/pgbouncer.ini
sed -i "s/\${DB_PORT}/$DB_PORT/g" /etc/pgbouncer/pgbouncer.ini
sed -i "s/\${DB_NAME}/$DB_NAME/g" /etc/pgbouncer/pgbouncer.ini
sed -i "s/\${DB_USER}/$DB_USER/g" /etc/pgbouncer/pgbouncer.ini
sed -i "s/\${DB_PASSWORD}/$DB_PASSWORD/g" /etc/pgbouncer/pgbouncer.ini

# 显示生成的配置（隐藏密码）
echo "Generated pgbouncer.ini (passwords hidden):"
sed 's/password=[^ ]*/password=********/g' /etc/pgbouncer/pgbouncer.ini

# 确保目录权限正确
chown -R pgbouncer:pgbouncer /etc/pgbouncer /var/log/pgbouncer /var/run/pgbouncer

echo "Entrypoint script completed. Starting PgBouncer..."

# 执行命令
exec "$@"