# Synaptic compiles for Linux on x86_64
FROM ubuntu:24.04 AS build
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends g++ \
 && rm -rf /var/lib/apt/lists/*
ADD --checksum=sha256:3c2cef310a64620de99296821d283f6038d41475f1e3f87abb414df562bcf553 \
  https://github.com/svr-net/synaptic/releases/download/v14.6.0/synaptic-14.6.0-linux-x86_64.tar.gz /tmp/synaptic.tar.gz
RUN mkdir /opt/synaptic && tar -xzf /tmp/synaptic.tar.gz -C /opt/synaptic --strip-components=1
ENV PATH="/opt/synaptic/bin:${PATH}"
WORKDIR /app
COPY *.synaptic ./
RUN for file in *.synaptic; do synaptic fmt "$file" --check || exit 1; done
RUN synaptic check brain.synaptic --strict && synaptic build brain.synaptic -o brain
# Stops the build when one of the experiments does not show what it is there to show
RUN ./brain

FROM ubuntu:24.04
COPY --from=build /app/brain /usr/local/bin/brain
CMD ["brain"]
