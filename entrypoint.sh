#!/bin/sh

set -e

echo "Starting PgBouncer entrypoint script..."

# 函数：检查环境变量是否存在
check_env_var() {
    local var_name="$1"
    if [ -z "$(eval echo \$$var_name)" ]; then
        echo "Error: Environment variable $var_name is required but not set."
        exit 1
    fi
}

# 函数：检查 pgbouncer.ini 中的配置项
check_ini_item() {
    local config_file="$1"
    local item_name="$2"
    
    # 使用 grep 检查配置项是否存在（忽略注释和空行）
    # 格式：item_name = value 或 item_name=value
    if ! grep -qE "^\s*${item_name}\s*=\s*[^\s]+" "$config_file"; then
        echo "Error: Required configuration item '$item_name' not found or invalid in $config_file"
        exit 1
    fi
    
    # 提取值并检查是否为空或为占位符
    local value=$(grep -E "^\s*${item_name}\s*=\s*[^\s]+" "$config_file" | sed -E "s/^\s*${item_name}\s*=\s*//" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    
    if [ -z "$value" ] || echo "$value" | grep -qE "^\$\{.*\}$"; then
        echo "Error: Configuration item '$item_name' has empty or placeholder value in $config_file"
        exit 1
    fi
    
    echo "✓ Configuration item '$item_name' is valid: $value"
}

# 函数：检查 userlist.txt 格式
check_userlist_format() {
    local userlist_file="$1"
    
    if [ ! -f "$userlist_file" ]; then
        echo "Error: userlist.txt not found at $userlist_file"
        exit 1
    fi
    
    # 检查文件是否为空
    if [ ! -s "$userlist_file" ]; then
        echo "Error: userlist.txt is empty"
        exit 1
    fi
    
    # 检查每一行的格式："username" "password"
    local line_num=0
    while IFS= read -r line || [ -n "$line" ]; do
        line_num=$((line_num + 1))
        
        # 跳过空行和注释行
        if [ -z "$line" ] || echo "$line" | grep -qE "^\s*#"; then
            continue
        fi
        
        # 检查格式："username" "password"
        # 用户名和密码应该用双引号括起来，中间用空格分隔
        if ! echo "$line" | grep -qE '^"[^"]+"\s+"[^"]+"$'; then
            echo "Error: Invalid format in userlist.txt at line $line_num: $line"
            echo "Expected format: \"username\" \"password\""
            exit 1
        fi
        
        # 提取用户名和密码
        local username=$(echo "$line" | sed -E 's/^"([^"]+)"\s+"([^"]+)"$/\1/')
        local password=$(echo "$line" | sed -E 's/^"([^"]+)"\s+"([^"]+)"$/\2/')
        
        # 检查用户名和密码是否为空
        if [ -z "$username" ]; then
            echo "Error: Empty username in userlist.txt at line $line_num"
            exit 1
        fi
        
        if [ -z "$password" ]; then
            echo "Error: Empty password in userlist.txt at line $line_num"
            exit 1
        fi
        
        echo "✓ User '$username' entry is valid in userlist.txt"
    done < "$userlist_file"
}

# 检查环境变量（支持 POSTGRES_* 前缀或 DB_* 前缀）
echo "Checking required environment variables..."

# 优先检查 POSTGRES_* 前缀，如果不存在则检查 DB_* 前缀
if [ -n "$POSTGRES_HOST" ]; then
    DB_HOST="$POSTGRES_HOST"
    echo "Using POSTGRES_HOST environment variable"
elif [ -n "$DB_HOST" ]; then
    echo "Using DB_HOST environment variable"
else
    echo "Error: Neither POSTGRES_HOST nor DB_HOST environment variable is set."
    exit 1
fi

if [ -n "$POSTGRES_PORT" ]; then
    DB_PORT="$POSTGRES_PORT"
    echo "Using POSTGRES_PORT environment variable"
elif [ -n "$DB_PORT" ]; then
    echo "Using DB_PORT environment variable"
else
    echo "Error: Neither POSTGRES_PORT nor DB_PORT environment variable is set."
    exit 1
fi

if [ -n "$POSTGRES_DB" ]; then
    DB_NAME="$POSTGRES_DB"
    echo "Using POSTGRES_DB environment variable"
elif [ -n "$DB_NAME" ]; then
    echo "Using DB_NAME environment variable"
else
    echo "Error: Neither POSTGRES_DB nor DB_NAME environment variable is set."
    exit 1
fi

if [ -n "$POSTGRES_USER" ]; then
    DB_USER="$POSTGRES_USER"
    echo "Using POSTGRES_USER environment variable"
elif [ -n "$DB_USER" ]; then
    echo "Using DB_USER environment variable"
else
    echo "Error: Neither POSTGRES_USER nor DB_USER environment variable is set."
    exit 1
fi

if [ -n "$POSTGRES_PASSWORD" ]; then
    DB_PASSWORD="$POSTGRES_PASSWORD"
    echo "Using POSTGRES_PASSWORD environment variable"
elif [ -n "$DB_PASSWORD" ]; then
    echo "Using DB_PASSWORD environment variable"
else
    echo "Error: Neither POSTGRES_PASSWORD nor DB_PASSWORD environment variable is set."
    exit 1
fi

echo "✓ All required environment variables are set"

# 检查 pgbouncer.ini.template 是否存在
echo "Checking configuration files..."
if [ ! -f "/etc/pgbouncer/pgbouncer.ini.template" ]; then
    echo "Error: pgbouncer.ini.template not found in /etc/pgbouncer/"
    exit 1
fi
echo "✓ pgbouncer.ini.template found"

# 检查 userlist.txt 是否存在
if [ ! -f "/etc/pgbouncer/userlist.txt" ]; then
    echo "Error: userlist.txt not found in /etc/pgbouncer/"
    exit 1
fi
echo "✓ userlist.txt found"

# 生成 pgbouncer.ini 文件
echo "Generating pgbouncer.ini from template..."
cp /etc/pgbouncer/pgbouncer.ini.template /etc/pgbouncer/pgbouncer.ini

# 替换环境变量
echo "Substituting environment variables in pgbouncer.ini..."
sed -i "s/\${DB_HOST}/$DB_HOST/g" /etc/pgbouncer/pgbouncer.ini
sed -i "s/\${DB_PORT}/$DB_PORT/g" /etc/pgbouncer/pgbouncer.ini
sed -i "s/\${DB_NAME}/$DB_NAME/g" /etc/pgbouncer/pgbouncer.ini
sed -i "s/\${DB_USER}/$DB_USER/g" /etc/pgbouncer/pgbouncer.ini
sed -i "s/\${DB_PASSWORD}/$DB_PASSWORD/g" /etc/pgbouncer/pgbouncer.ini

# 显示生成的配置（隐藏密码）
echo "Generated pgbouncer.ini (passwords hidden):"
sed 's/password=[^ ]*/password=********/g' /etc/pgbouncer/pgbouncer.ini

# 校验 pgbouncer.ini 必需配置项
echo "Validating pgbouncer.ini configuration..."
check_ini_item "/etc/pgbouncer/pgbouncer.ini" "listen_addr"
check_ini_item "/etc/pgbouncer/pgbouncer.ini" "auth_type"
check_ini_item "/etc/pgbouncer/pgbouncer.ini" "pool_mode"
echo "✓ All required pgbouncer.ini configuration items are valid"

# 校验 userlist.txt 格式
echo "Validating userlist.txt format..."
check_userlist_format "/etc/pgbouncer/userlist.txt"
echo "✓ userlist.txt format is valid"

# 确保目录权限正确
echo "Setting correct permissions..."
chown -R pgbouncer:pgbouncer /etc/pgbouncer /var/log/pgbouncer /var/run/pgbouncer
echo "✓ Permissions set correctly"

echo ""
echo "=============================================="
echo "All validation checks passed successfully!"
echo "Starting PgBouncer..."
echo "=============================================="
echo ""

# 执行命令
exec "$@"