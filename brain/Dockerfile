ARG SYNAPTIC=14.7.0

# The Synaptic to validate. One that is not released yet: --build-context release=<folder with its tarball>
FROM scratch AS release
ARG SYNAPTIC
ADD https://github.com/svr-net/synaptic/releases/download/v${SYNAPTIC}/synaptic-${SYNAPTIC}-linux-x86_64.tar.gz /
ADD https://github.com/svr-net/synaptic/releases/download/v${SYNAPTIC}/synaptic-${SYNAPTIC}-linux-x86_64.tar.gz.sha256 /

FROM node:24-trixie-slim AS synaptic
COPY --from=release / /release/
RUN cd /release && sha256sum -c synaptic-*.sha256 \
 && mkdir /opt/synaptic && tar -xzf synaptic-*-linux-x86_64.tar.gz -C /opt/synaptic --strip-components=1
ENV PATH="/opt/synaptic/bin:${PATH}"
WORKDIR /brain

FROM synaptic AS native
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends g++ \
 && rm -rf /var/lib/apt/lists/*
COPY *.synaptic ./
RUN for file in *.synaptic; do synaptic fmt "$file" --check || exit 1; done
RUN synaptic check brain.synaptic --strict && synaptic build brain.synaptic -o brain

FROM emscripten/emsdk:7.0.5 AS wasm
COPY --from=synaptic /opt/synaptic /opt/synaptic
# Synaptic's own part, which takes a few minutes, once
RUN sh /opt/synaptic/lib/wasm/make.sh
WORKDIR /brain
COPY *.synaptic ./
RUN /opt/synaptic/bin/synaptic build --target wasm brain.synaptic -o brain

FROM synaptic
COPY --from=native /brain/brain ./
COPY --from=wasm /brain/brain.js /brain/brain.wasm ./
COPY *.synaptic brain.expected validate.sh ./
CMD ["sh", "validate.sh"]
