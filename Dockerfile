# Base image variant:
#   redis/redis-stack-server → without RedisInsight (lightweight, recommended on a server)
#   redis/redis-stack        → with RedisInsight (web UI)
ARG REDIS_IMAGE=redis/redis-stack-server
ARG REDIS_VERSION=latest
FROM ${REDIS_IMAGE}:${REDIS_VERSION}

# copy files
COPY ./entrypoint.sh /entrypoint.sh
COPY ./redis-stack.conf /redis-stack.conf

# make script executable
RUN chmod +x /entrypoint.sh

# default command
CMD ["sh", "/entrypoint.sh"]
