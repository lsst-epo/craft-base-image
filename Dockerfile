# Use the official PHP image.
# https://hub.docker.com/_/php
FROM php:8.2.36-apache

# Precompile PHP code with opcache.
RUN docker-php-ext-install -j "$(nproc)" opcache
RUN set -ex; \
  { \
    echo "; Configure Opcache for Containers"; \
    echo "opcache.enable = On"; \
    echo "opcache.enable_cli = On"; \
    echo "opcache.validate_timestamps = On"; \
    echo "opcache.revalidate_freq = 60"; \
    echo "; Configure Opcache Memory (Application-specific)"; \
    echo "opcache.memory_consumption = 256"; \
  } > "$PHP_INI_DIR/conf.d/custom-config.ini"

RUN uname -srm

RUN apt-get -y update

RUN apt-get update && apt-get -qq install \
  libpq-dev \
  libmagickwand-dev \
  libzip-dev \
  jq \
  libonig-dev \
  python3 \
  python3-pip \
  && rm -rf /var/lib/apt/lists/*

RUN pip install supervisor --break-system-packages
COPY supervisord.conf /etc/supervisord.conf

RUN pecl install \
  imagick \
  redis \
  zlib

RUN docker-php-ext-install -j "$(nproc)" iconv bcmath mbstring pdo_pgsql gd zip intl 
RUN docker-php-ext-enable imagick

RUN php -m

# Use the PORT environment variable in Apache configuration files.
# https://cloud.google.com/run/docs/reference/container-contract#port
RUN sed -i 's/80/${PORT}/g' /etc/apache2/sites-available/000-default.conf /etc/apache2/ports.conf && \
    sed -i 's/DocumentRoot \/var\/www\/html/DocumentRoot \/var\/www\/html\/web/g' /etc/apache2/sites-available/000-default.conf && \
    a2enmod rewrite headers

COPY php.ini-production "$PHP_INI_DIR/php.ini"

COPY 000-default.conf /etc/apache2/sites-available/000-default.conf
COPY docker-entrypoint.sh /

ENTRYPOINT [ "/docker-entrypoint.sh" ]

CMD [ "apache2-foreground" ]
