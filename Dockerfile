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

    # Instalar dependências (wget para download, net-tools para scripts de controle do XAMPP)
RUN apt update && apt install -y wget net-tools \
    && rm -rf /var/lib/apt/lists/*

# Baixar e instalar silenciosamente o XAMPP
RUN wget -O xampp-installer https://psychz.dl.sourceforge.net/project/xampp/XAMPP%20Linux/8.2.12/xampp-linux-x64-8.2.12-0-installer.run \
    && chmod 755 xampp-installer \
    && ./xampp-installer --mode unattended --disable-components proftpd \
    && rm xampp-installer

# Expor portas do Apache e MySQL
EXPOSE 80 3306

# Iniciar serviços e manter o contêiner em execução
CMD ["/bin/sh", "-c", "/opt/lampp/lampp startapache && /opt/lampp/lampp startmysql && tail -f /opt/lampp/logs/access_log"]
