################################################################################
# [Base Stage] CSEnv for Test
# Stage Name: base_csenv-for-test
#
# *** DO NOT PUBLISH AS A DOCKER IMAGE ***
#
################################################################################
ARG CSENV_BASE_IMAGE=docker.io/mossuru777/csenv:latest
FROM ${CSENV_BASE_IMAGE} AS base_csenv-for-test

# Echoing dummy ARGs for cache control of builds
ARG CHROME_VERSION="(not set)"
RUN echo "Chrome Version: ${CHROME_VERSION}" > /dev/null \
# Create /var/www/html
    && mkdir -p /var/www/html \
# Install common packages
    && apt-get -q update \
    && apt-get -q -y install --no-install-recommends \
         sudo \
# Install Node.js (20, LTS) \
    && apt-get -y install ca-certificates curl gnupg \
    && mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_20.x nodistro main" | tee /etc/apt/sources.list.d/nodesource.list \
    && apt-get update \
    && apt-get -y install --no-install-recommends \
         nodejs \
# Install Google Chrome
    && apt-get -q -y install --no-install-recommends \
         fonts-ipafont \
    && wget -q -O /tmp/google-chrome-stable_current_amd64.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb \
    && apt-get -q -y install --no-install-recommends /tmp/google-chrome-stable_current_amd64.deb \
    && rm /tmp/google-chrome-stable_current_amd64.deb \
    && sed -i -e 's/"\$HERE\/chrome" "\$@"/"$HERE\/chrome" "--disable-gpu" "$@"/' /opt/google/chrome/google-chrome \
# Clean up Apt Cache
    && apt-get -q clean \
    && rm -rf /var/lib/apt/lists/*

# Route CGI shebangs to the bundled Perl while keeping Debian's perl-base.
COPY perl/cgi-perl /usr/local/libexec/csenv-cgi-perl
RUN sed -i 's/\r$//' /usr/local/libexec/csenv-cgi-perl \
    && chmod 0755 /usr/local/libexec/csenv-cgi-perl \
    && dpkg-divert --local --rename --divert /usr/bin/perl.debian --add /usr/bin/perl \
    && ln -s /usr/local/libexec/csenv-cgi-perl /usr/bin/perl



################################################################################
# [Base Stage] CSEnv for Test with LiteSpeed
# Stage Name: base_csenv-for-test-litespeed
#
# *** DO NOT PUBLISH AS A DOCKER IMAGE ***
#
################################################################################
FROM base_csenv-for-test AS base_csenv-for-test-litespeed

# Install & Setup LiteSpeed
ENV DEBIAN_FRONTEND=noninteractive
RUN install -d -m 0755 /etc/apt/keyrings \
    && curl -fsSLo /etc/apt/keyrings/lst_debian_repo.gpg https://rpms.litespeedtech.com/debian/lst_debian_repo.gpg \
    && curl -fsSLo /etc/apt/keyrings/lst_repo.gpg https://rpms.litespeedtech.com/debian/lst_repo.gpg \
    && echo 'deb [signed-by=/etc/apt/keyrings/lst_debian_repo.gpg,/etc/apt/keyrings/lst_repo.gpg] https://rpms.litespeedtech.com/debian/ trixie main' > /etc/apt/sources.list.d/lst_debian_repo.list \
    && apt-get -q update \
    && apt-get -q -y install --no-install-recommends \
         openlitespeed \
         lsphp83 \
    && mv /usr/local/lsws/conf/httpd_config.conf /usr/local/lsws/conf/httpd_config.conf.orig \
    && apt-get -q clean \
    && rm -rf /var/lib/apt/lists/*
COPY litespeed/httpd_config.conf /usr/local/lsws/conf/httpd_config.conf
COPY litespeed/vhconf.conf /usr/local/lsws/conf/vhosts/www/vhconf.conf



################################################################################
# CSEnv for Test with LiteSpeed for General
# Stage Name: csenv-for-test-litespeed-general
################################################################################
FROM base_csenv-for-test-litespeed AS csenv-for-test-litespeed-general

COPY litespeed/entrypoint.sh /usr/bin/
RUN sed -i 's/\r$//' /usr/bin/entrypoint.sh \
    && chmod +x /usr/bin/entrypoint.sh

WORKDIR /var/www
ENTRYPOINT ["entrypoint.sh"]
CMD ["serve"]

# Define mountable directories
VOLUME ["/var/www/html"]

# Expose LiteSpeed WebServer Port
EXPOSE 80



################################################################################
# CSEnv for Test with LiteSpeed for CircleCI
# Stage Name: csenv-for-test-litespeed-circleci
################################################################################
FROM base_csenv-for-test-litespeed AS csenv-for-test-litespeed-circleci

# Setup for CircleCI
# - Add User circleci and config to allow sudo
# - Pre-Install packages and setup for CircleCI
RUN useradd --uid=3434 --user-group --create-home circleci \
    && echo 'circleci ALL=NOPASSWD: ALL' >> /etc/sudoers.d/50-circleci \
    && sudo -u circleci mkdir /home/circleci/project \
    && apt-get -q update \
    && apt-get -q -y install --no-install-recommends \
         git \
         ssh \
         tar \
         gzip \
         ca-certificates \
         nkf \
         zip \
    && apt-get -q clean \
    && rm -rf /var/lib/apt/lists/*

# Set Environment Variables for CircleCI
ENV PATH=/home/circleci/bin:/home/circleci/.local/bin:$PATH

# Switch User to circleci
WORKDIR /home/circleci
USER circleci



################################################################################
# [Base Stage] CSEnv for Test with Apache
# Stage Name: base_csenv-for-test-apache
#
# *** DO NOT PUBLISH AS A DOCKER IMAGE ***
#
################################################################################
FROM base_csenv-for-test AS base_csenv-for-test-apache

# Copy site configuration
COPY apache/all-catch.conf /etc/apache2/sites-available/all-catch.conf

# Install Apache
RUN apt-get -q update \
    && apt-get -q -y install --no-install-recommends \
         apache2 \
    && apt-get -q clean \
    && rm -rf /var/lib/apt/lists/* \
# Enable site configuration
    && a2enmod cgi \
    && a2dissite 000-default \
    && a2ensite all-catch \
    && service apache2 stop



################################################################################
# CSEnv for Test with Apache for General
# Stage Name: csenv-for-test-apache-general
################################################################################
FROM base_csenv-for-test-apache AS csenv-for-test-apache-general

COPY apache/entrypoint.sh /usr/bin/
RUN sed -i 's/\r$//' /usr/bin/entrypoint.sh \
    && chmod +x /usr/bin/entrypoint.sh \
    && ln -sf /dev/stdout /var/log/apache2/access.log \
    && ln -sf /dev/stderr /var/log/apache2/error.log

WORKDIR /var/www
ENTRYPOINT ["entrypoint.sh"]
CMD ["serve"]

# Define mountable directories
VOLUME ["/var/www/html"]

# Expose Apache WebServer Port
EXPOSE 80



################################################################################
# CSEnv for Test with Apache for CircleCI
# Stage Name: csenv-for-test-apache-circleci
################################################################################
FROM base_csenv-for-test-apache AS csenv-for-test-apache-circleci

# Setup for CircleCI
# - Add User circleci and config to allow sudo
# - Pre-Install packages and setup for CircleCI
RUN useradd --uid=3434 --user-group --create-home circleci \
    && echo 'circleci ALL=NOPASSWD: ALL' >> /etc/sudoers.d/50-circleci \
    && sudo -u circleci mkdir /home/circleci/project \
    && apt-get -q update \
    && apt-get -q -y install --no-install-recommends \
         git \
         ssh \
         tar \
         gzip \
         ca-certificates \
         nkf \
         zip \
    && apt-get -q clean \
    && rm -rf /var/lib/apt/lists/*

# Set Environment Variables for CircleCI
ENV PATH=/home/circleci/bin:/home/circleci/.local/bin:$PATH

# Switch User to circleci
WORKDIR /home/circleci
USER circleci
