FROM alpine:latest AS builder

ARG CB_USERNAME
ARG CB_REPO

RUN apk add --no-cache git build-base cmake libxml2-dev curl-dev openssl-dev shadow

WORKDIR /src
RUN git clone https://git.bwaaa.monster/beaker /src/beaker && \
    git clone https://codeberg.org/${CB_USERNAME}/${CB_REPO}.git /src/omnisearch

RUN make -C /src/beaker && make -C /src/beaker install
RUN make -C /src/omnisearch

FROM alpine:latest
RUN apk add --no-cache libxml2 curl openssl libstdc++ libgcc
COPY --from=builder /usr/lib/libbeaker.so /usr/lib/
COPY --from=builder /src/omnisearch/bin/omnisearch /usr/local/bin/

RUN mkdir -p /etc/omnisearch/templates /etc/omnisearch/static /var/log/omnisearch
COPY --from=builder /src/omnisearch/templates/ /etc/omnisearch/templates/
COPY --from=builder /src/omnisearch/static/ /etc/omnisearch/static/
COPY --from=builder /src/omnisearch/config.ini /etc/omnisearch/config.ini
RUN addgroup -S omnisearch && adduser -S omnisearch -G omnisearch
USER omnisearch

WORKDIR /etc/omnisearch

CMD ["/usr/local/bin/omnisearch"]
