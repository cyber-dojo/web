FROM ghcr.io/cyber-dojo/sinatra-base:9b85914@sha256:77f5d7441a2ead36920f63d9c95ce9c05edd45ef9ea71999e618cd119faf3128 AS base
# The FROM statement above is typically set via an automated pull-request from the sinatra-base repo

# path_coverage measures which paths through each decision and method the
# tests take, alongside SimpleCov's line and branch coverage. It is used only
# by the test suites (app-*/test/coverage.rb). It is pinned to keep the image
# reproducible, at the version the sibling repos (eg saver) pin. It is installed
# in the base stage because CI runs the server tests in that bare image, and the
# deployed images must carry the same packages as it.
RUN gem install --no-document path_coverage --version 0.7.2

# ============== creator ==============
# Compile the SCSS/JS assets to a single app.css and app.js.
# The output is platform-independent text, so the stage runs on the build
# machine's own platform and every target platform copies the same files.
FROM --platform=$BUILDPLATFORM cyberdojo/asset_builder:4f30636 AS creator-assets
COPY app-creator/source/server/creator/assets/javascripts /app/app/assets/javascripts
COPY app-creator/source/server/creator/assets/stylesheets /app/app/assets/stylesheets
COPY common/stylesheets /app/app/assets/stylesheets/common
COPY common/javascripts /app/app/assets/javascripts/common
RUN /app/config/compile.sh /tmp/out

FROM base AS creator
LABEL maintainer=jon@jaggersoft.com
ARG COMMIT_SHA
ENV SHA=${COMMIT_SHA}
ARG APP_DIR=/app
ENV APP_DIR=${APP_DIR}
WORKDIR ${APP_DIR}/source
COPY --chown=nobody:nogroup app-creator/source/server/ .
COPY --from=creator-assets --chown=nobody:nogroup /tmp/out/app.css ${APP_DIR}/assets/app.css
COPY --from=creator-assets --chown=nobody:nogroup /tmp/out/app.js  ${APP_DIR}/assets/app.js
USER nobody
HEALTHCHECK --interval=1s --timeout=1s --retries=5 --start-period=5s CMD ./config/healthcheck.sh
ENTRYPOINT [ "/sbin/tini", "-g", "--" ]
CMD [ "./config/up.sh" ]

# ============== dashboard ==============
# Compile the SCSS/JS assets to a single app.css and app.js.
FROM --platform=$BUILDPLATFORM cyberdojo/asset_builder:4f30636 AS dashboard-assets
COPY app-dashboard/source/server/dashboard/assets/javascripts /app/app/assets/javascripts
COPY app-dashboard/source/server/dashboard/assets/stylesheets /app/app/assets/stylesheets
COPY common/stylesheets /app/app/assets/stylesheets/common
COPY common/javascripts /app/app/assets/javascripts/common
RUN /app/config/compile.sh /tmp/out

FROM base AS dashboard
LABEL maintainer=jon@jaggersoft.com
ARG COMMIT_SHA
ENV SHA=${COMMIT_SHA}
ARG APP_DIR=/dashboard
ENV APP_DIR=${APP_DIR}
WORKDIR ${APP_DIR}/source
COPY --chown=nobody:nogroup app-dashboard/source/server/ .
COPY --from=dashboard-assets --chown=nobody:nogroup /tmp/out/app.css ${APP_DIR}/assets/app.css
COPY --from=dashboard-assets --chown=nobody:nogroup /tmp/out/app.js  ${APP_DIR}/assets/app.js
USER nobody
HEALTHCHECK --interval=1s --timeout=1s --retries=5 --start-period=5s CMD ./config/healthcheck.sh
ENTRYPOINT ["/sbin/tini", "-g", "--"]
CMD ["./config/up.sh"]

# ============== web ==============
# Compile the SCSS/JS assets to a single app.css and app.js.
FROM --platform=$BUILDPLATFORM cyberdojo/asset_builder:4f30636 AS web-assets
COPY app-web/source/server/web/assets/javascripts /app/app/assets/javascripts
COPY app-web/source/server/web/assets/stylesheets /app/app/assets/stylesheets
COPY common/stylesheets /app/app/assets/stylesheets/common
COPY common/javascripts /app/app/assets/javascripts/common
RUN /app/config/compile.sh /tmp/out

# Only the two compiled bundles, for docker build --output, which exports a
# stage's whole filesystem. app-web/bin/run_server_tests_bare.sh mounts them
# into the bare image, at the path the stage below copies them to.
FROM scratch AS web-assets-files
COPY --from=web-assets /tmp/out/app.css /tmp/out/app.js /

FROM base AS web
LABEL maintainer=jon@jaggersoft.com
ARG COMMIT_SHA
ENV SHA=${COMMIT_SHA}
ARG APP_DIR=/web
ENV APP_DIR=${APP_DIR}
WORKDIR ${APP_DIR}/source
COPY --chown=nobody:nogroup app-web/source/server/ .
COPY --from=web-assets --chown=nobody:nogroup /tmp/out/app.css ${APP_DIR}/assets/app.css
COPY --from=web-assets --chown=nobody:nogroup /tmp/out/app.js  ${APP_DIR}/assets/app.js
USER nobody
HEALTHCHECK --interval=1s --timeout=1s --retries=5 --start-period=5s CMD ./config/healthcheck.sh
ENTRYPOINT ["/sbin/tini", "-g", "--"]
CMD [ "./config/up.sh" ]
