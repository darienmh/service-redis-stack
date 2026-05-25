#!/usr/bin/dumb-init /bin/sh

### Docker entrypoint for Redis Stack.
### Configuration is driven by environment variables (see example.env).
### Compatible with both the redis/redis-stack and redis/redis-stack-server images.

BASEDIR=/opt/redis-stack
cd "${BASEDIR}" || exit 1

CMD="${BASEDIR}/bin/redis-server"
LIBDIR="${BASEDIR}/lib"

# Optional config file for advanced overrides (mounted by compose).
CONFFILE=""
if [ -f /redis-stack.conf ]; then
    CONFFILE=/redis-stack.conf
fi

# --- Defaults (can be overridden via env) ------------------------------------
: "${REDIS_DATA_DIR:=/data}"
: "${PROTECTED_MODE:=yes}"
: "${MAXMEMORY:=1gb}"
: "${MAXMEMORY_POLICY:=allkeys-lru}"
: "${APPENDONLY:=yes}"
: "${APPENDFSYNC:=everysec}"
: "${MODULE_SEARCH:=yes}"
: "${MODULE_JSON:=yes}"
: "${MODULE_TIMESERIES:=yes}"
: "${MODULE_BLOOM:=yes}"
: "${MODULE_GEARS:=no}"
: "${REDISINSIGHT_ENABLED:=no}"
: "${REDISEARCH_ARGS:=MAXSEARCHRESULTS 10000 MAXAGGREGATERESULTS 10000}"

# Helper: is a variable enabled? (yes/true/1/on)
is_enabled() {
    case "$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" in
        yes|true|1|on) return 0 ;;
        *) return 1 ;;
    esac
}

# --- RedisInsight (only on the 'full' variant and if enabled) ----------------
if [ -f "${BASEDIR}/nodejs/bin/node" ]; then
    if is_enabled "${REDISINSIGHT_ENABLED}"; then
        echo "[entrypoint] Starting RedisInsight..."
        "${BASEDIR}/nodejs/bin/node" \
            -r "${BASEDIR}/share/redisinsight/api/node_modules/dotenv/config" \
            "${BASEDIR}/share/redisinsight/api/dist/src/main.js" \
            dotenv_config_path="${BASEDIR}/share/redisinsight/.env" &
    else
        echo "[entrypoint] RedisInsight available but disabled (REDISINSIGHT_ENABLED=no)."
    fi
fi

# --- Build the module list (opt-in) ------------------------------------------
# rediscompat is always loaded: the other modules require it.
MODULES="--loadmodule ${LIBDIR}/rediscompat.so"

add_module() {
    # $1 = .so name, $2 = optional extra args
    if [ -f "${LIBDIR}/$1" ]; then
        MODULES="${MODULES} --loadmodule ${LIBDIR}/$1 $2"
    else
        echo "[entrypoint] WARNING: module $1 not found in the image, skipping."
    fi
}

is_enabled "${MODULE_SEARCH}"     && add_module redisearch.so      "${REDISEARCH_ARGS}"
is_enabled "${MODULE_JSON}"       && add_module rejson.so          "${REDISJSON_ARGS}"
is_enabled "${MODULE_TIMESERIES}" && add_module redistimeseries.so "${REDISTIMESERIES_ARGS}"
is_enabled "${MODULE_BLOOM}"      && add_module redisbloom.so      "${REDISBLOOM_ARGS}"
if is_enabled "${MODULE_GEARS}"; then
    add_module redisgears.so "v8-plugin-path ${LIBDIR}/libredisgears_v8_plugin.so ${REDISGEARS_ARGS}"
fi

# --- Authentication: requirepass only when a password is set -----------------
AUTH=""
if [ -n "${REDIS_PASSWORD}" ]; then
    AUTH="--requirepass ${REDIS_PASSWORD}"
else
    echo "[entrypoint] WARNING: no REDIS_PASSWORD set, Redis is starting WITHOUT authentication."
fi

# --- Startup -----------------------------------------------------------------
# Order matters: the config file goes first and the flags override it.
# shellcheck disable=SC2086
"${CMD}" ${CONFFILE} \
    --dir "${REDIS_DATA_DIR}" \
    --protected-mode "${PROTECTED_MODE}" \
    --maxmemory "${MAXMEMORY}" \
    --maxmemory-policy "${MAXMEMORY_POLICY}" \
    --appendonly "${APPENDONLY}" \
    --appendfsync "${APPENDFSYNC}" \
    --daemonize no \
    ${AUTH} \
    ${MODULES} \
    ${REDIS_ARGS} &

child=$!
wait $child
