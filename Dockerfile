ARG MEDIAWIKI_VERSION=1.47.2-fpm-alpine

FROM docker.io/library/mediawiki:${MEDIAWIKI_VERSION}

LABEL org.opencontainers.image.title="homelab-mediawiki" \
      org.opencontainers.image.description="MediaWiki with PostgreSQL, Redis, and extensions for the homelab" \
      org.opencontainers.image.source="https://github.com/danielsreichenbach/homelab-mediawiki"

# Install runtime dependencies and build PHP extensions in one layer
RUN set -eux; \
    apk add --no-cache \
        libpq \
        librsvg \
        rsvg-convert \
        lua5.1 \
    ; \
    apk add --no-cache --virtual .build-deps \
        postgresql-dev \
        $PHPIZE_DEPS \
    ; \
    printf '\n\n\n\n\n' | pecl install redis; \
    docker-php-ext-enable redis; \
    docker-php-ext-install -j"$(nproc)" pgsql pdo_pgsql; \
    apk del --no-cache .build-deps; \
    rm -rf /tmp/pear

# Upload limits
RUN printf '[PHP]\nupload_max_filesize = 10M\npost_max_size = 12M\n' \
    > /usr/local/etc/php/conf.d/uploads.ini

# Install additional MediaWiki extensions not bundled in the image.
# CodeMirror needs no download: the official image bundles it since
# 1.47 (version 6.0.0, same as the REL1_47 branch HEAD).
RUN set -eux; \
    cd /var/www/html/extensions; \
    # Variables (no release tag for 1.47; REL1_47 branch is the tested
    # one, 2.6.0-beta. The v2.5.3 tag has diverged from REL1_47.)
    wget -qO- https://github.com/wikimedia/mediawiki-extensions-Variables/archive/refs/heads/REL1_47.tar.gz \
        | tar xz; \
    mv mediawiki-extensions-Variables-REL1_47 Variables; \
    # VariablesLua (latest release; requires MW >= 1.40 and Scribunto,
    # which the official image bundles)
    wget -qO- https://github.com/Liquipedia/VariablesLua/archive/refs/tags/1.7.0.tar.gz \
        | tar xz; \
    mv VariablesLua-1.7.0 VariablesLua; \
    # LuaCache (unmaintained since 2019, no newer version available;
    # pinned to commit SHA for URL stability)
    wget -qO- https://gitlab.com/hydrawiki/extensions/LuaCache/-/archive/d3c767278bf573368606e298e4c391869320b9e9/LuaCache-d3c767278bf573368606e298e4c391869320b9e9.tar.gz \
        | tar xz; \
    mv LuaCache-d3c767278bf573368606e298e4c391869320b9e9 LuaCache; \
    # Mermaid (pinned to release tag)
    wget -qO- https://github.com/SemanticMediaWiki/Mermaid/archive/refs/tags/6.0.2.tar.gz \
        | tar xz; \
    mv Mermaid-6.0.2 Mermaid; \
    # PortableInfobox (0.3.1 tag dates from 2018 and predates MW 1.43.
    # main is 0.8, requires MW >= 1.43, carries 1.46+ and PHP 8.6 fixes.
    # No release tags since 0.3.1, so pin to commit SHA for stability.)
    wget -qO- https://github.com/Universal-Omega/PortableInfobox/archive/69654f28c1727ddeed10fe2850fa337512106126.tar.gz \
        | tar xz; \
    mv PortableInfobox-69654f28c1727ddeed10fe2850fa337512106126 PortableInfobox
