FROM php:8.3-apache

# Instala dependências do sistema e extensões do PHP exigidas pelo Chamilo 3
RUN apt-get update && apt-get install -y \
    git unzip curl libicu-dev libpng-dev libjpeg-dev libfreetype6-dev \
    libzip-dev libxml2-dev libonig-dev libldap2-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
        pdo_mysql intl gd zip xml mbstring bcmath soap ldap opcache \
    && pecl install apcu redis \
    && docker-php-ext-enable apcu redis \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Ativa módulos do Apache e aponta o DocumentRoot para /public (padrão Symfony/Chamilo 3)
RUN a2enmod rewrite headers expires \
    && sed -ri -e 's!/var/www/html!/var/www/html/public!g' /etc/apache2/sites-available/*.conf \
    && sed -ri -e 's!/var/www/!/var/www/html/public!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf \
    && sed -i '/<Directory \/var\/www\/>/,/<\/Directory>/ s/AllowOverride None/AllowOverride All/' /etc/apache2/apache2.conf

# Ajustes recomendados no PHP
RUN { \
    echo "date.timezone = America/Sao_Paulo"; \
    echo "memory_limit = 512M"; \
    echo "upload_max_filesize = 100M"; \
    echo "post_max_size = 100M"; \
    echo "max_execution_time = 300"; \
} > /usr/local/etc/php/conf.d/chamilo.ini

WORKDIR /var/www/html

# Baixa e extrai o pacote oficial do Chamilo 3.0.2
RUN curl -L https://github.com -o chamilo.zip \
    && unzip -q chamilo.zip \
    && if [ -d "chamilo-3.0.2" ]; then mv chamilo-3.0.2/* chamilo-3.0.2/.[!.]* . 2>/dev/null || true; rmdir chamilo-3.0.2; fi \
    && rm chamilo.zip \
    && touch .env \
    && chown -R www-data:www-data /var/www/html
