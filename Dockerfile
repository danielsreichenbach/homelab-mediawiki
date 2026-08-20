ARG MEDIAWIKI_VERSION=1.46.0-fpm-alpine

FROM docker.io/library/mediawiki:${MEDIAWIKI_VERSION}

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

# Install additional MediaWiki extensions not bundled in the image
RUN set -eux; \
    cd /var/www/html/extensions; \
    # CodeMirror (no release tag for REL1_46, use branch HEAD)
    wget -qO- https://github.com/wikimedia/mediawiki-extensions-CodeMirror/archive/refs/heads/REL1_46.tar.gz \
        | tar xz; \
    mv mediawiki-extensions-CodeMirror-REL1_46 CodeMirror; \
    # Variables (pinned to release tag)
    wget -qO- https://github.com/wikimedia/mediawiki-extensions-Variables/archive/refs/tags/v2.5.3.tar.gz \
        | tar xz; \
    mv mediawiki-extensions-Variables-2.5.3 Variables; \
    # VariablesLua (upgraded from 1.6.0)
    wget -qO- https://github.com/Liquipedia/VariablesLua/archive/refs/tags/1.7.0.tar.gz \
        | tar xz; \
    mv VariablesLua-1.7.0 VariablesLua; \
    # LuaCache (unmaintained upstream since 2018, no newer version available)
    wget -qO- https://gitlab.com/hydrawiki/extensions/LuaCache/-/archive/master/LuaCache-master.tar.gz \
        | tar xz; \
    mv LuaCache-master LuaCache; \
    # Mermaid (pinned to release tag)
    wget -qO- https://github.com/SemanticMediaWiki/Mermaid/archive/refs/tags/6.0.2.tar.gz \
        | tar xz; \
    mv Mermaid-6.0.2 Mermaid; \
    # PortableInfobox (pinned to release tag)
    wget -qO- https://github.com/Universal-Omega/PortableInfobox/archive/refs/tags/0.3.1.tar.gz \
        | tar xz; \
    mv PortableInfobox-0.3.1 PortableInfobox
