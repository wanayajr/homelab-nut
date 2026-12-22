FROM alpine:3.22

# nut 2.8.x, plus what the helper scripts need: bash, curl + jq for ntfy,
# dbus-send to ask the host's logind to power off, tzdata for local timestamps.
RUN apk add --no-cache nut bash curl jq dbus tzdata

COPY --chmod=0755 bin/ /usr/local/bin/

ENTRYPOINT ["/usr/local/bin/nut-entrypoint"]
