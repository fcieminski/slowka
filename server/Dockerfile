FROM swift:6.4-noble AS system
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        libmecab-dev libsqlite3-dev mecab mecab-ipadic-utf8 mecab-utils python3 \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /slowka

FROM system AS dictionary-build
COPY Package.swift .
COPY Sources Sources
COPY Tests Tests
RUN swift build -c release --product build-dictionaries
COPY --from=sources wiktionary source-data/wiktionary
COPY --from=sources unimorph source-data/unimorph
COPY --from=sources wikdict source-data/wikdict
RUN .build/release/build-dictionaries

FROM scratch AS dictionaries
COPY --from=dictionary-build /slowka/Resources /

FROM system AS build
COPY . .
RUN mkdir -p /opt/slowka \
    && python3 -I server/japanese/hiragana_words.py \
        Resources/dictionaries/ja.sqlite /var/lib/mecab/dic/ipadic-utf8 /opt/slowka \
    && cp -r Resources/dictionaries /opt/slowka/
ENV MECABRC=/opt/slowka/mecabrc

FROM build AS test
RUN swift test
RUN swift test --package-path server

FROM build AS program
RUN swift build --package-path server -c release --static-swift-stdlib --product slowka-server \
    && products="$(swift build --package-path server -c release --static-swift-stdlib --show-bin-path)" \
    && cp -r "$products/slowka-server" "$products/SlowkaServer_SlowkaServer.bundle" /opt/slowka/ \
    && strip /opt/slowka/slowka-server \
    && chmod -R a+rX /opt/slowka

FROM program AS package
COPY server/alwaysdata/start /package/program/
ARG SLOWKA_VERSION=local
RUN cd /package/program \
    && mv /opt/slowka/slowka-server /opt/slowka/dictionaries /opt/slowka/hiragana.dic . \
    && cp -rL /var/lib/mecab/dic/ipadic-utf8 ipadic \
    && printf 'dicdir = ipadic\nuserdic = hiragana.dic\n' > mecabrc \
    && mkdir lib \
    && mv /opt/slowka/SlowkaServer_SlowkaServer.bundle lib/ \
    && cp -L $(ldd slowka-server | grep -o '/[^ ]*') lib/ \
    && mv lib/ld-linux* lib/loader \
    && echo "$SLOWKA_VERSION" > version

FROM ubuntu:24.04 AS tried
COPY server/alwaysdata/try-package.sh /
COPY --from=package /package /package
RUN /try-package.sh /package

FROM scratch AS alwaysdata
COPY --from=tried /package /

FROM ubuntu:24.04
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates libcurl4t64 libmecab2 libsqlite3-0 libstdc++6 mecab-ipadic-utf8 sqlite3 tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system slowka \
    && install -d -o slowka -m 700 /data
COPY --from=program /opt/slowka /opt/slowka
ENV MECABRC=/opt/slowka/mecabrc TZ=Europe/Warsaw
USER slowka
VOLUME /data
EXPOSE 4280
ENTRYPOINT ["/opt/slowka/slowka-server", "--data", "/data", "--dictionaries", "/opt/slowka/dictionaries"]
CMD ["serve", "--host", "0.0.0.0"]
