# The solver is built, tested and run through this file only.
#
#   docker build --target app  -o out .   the solver, compiled ahead of time by Conforma: out/bosch, and
#                                         out/knowledge, the elements it goes by
#   docker build --target test -o out .   the tests, run by the build: out/test.txt
#   docker build --target dft  -t bosch-dft .   Quantum ESPRESSO with the pseudopotentials, the judge
#
# Conforma is taken from its repository at one commit and built as its own Dockerfile does.
FROM mirror.gcr.io/library/ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18 AS conforma
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends g++ cmake make \
 && rm -rf /var/lib/apt/lists/*
ADD https://github.com/svr-net/conforma.git#d5a5bcff0364fe45a4e53b1dbb4c38f8357f35dc /conforma
RUN cmake -S /conforma -B /build -DCMAKE_BUILD_TYPE=Release -DCONFORMA_TESTS=OFF > /dev/null \
 && cmake --build /build -j"$(nproc)" > /dev/null \
 && cmake --install /build --prefix /opt/conforma > /dev/null \
 && rm -rf /build

FROM conforma AS build
WORKDIR /bosch
COPY src/ src/
RUN /opt/conforma/bin/conforma build src/main.conforma -o /bosch/bosch

FROM scratch AS app
COPY --from=build /bosch/bosch /bosch
COPY knowledge/ /knowledge/

# Each test is a program that stops at the first thing that is not so. They are built side by side.
FROM conforma AS test-run
WORKDIR /bosch
COPY src/ src/
COPY tests/ tests/
COPY knowledge/ knowledge/
RUN mkdir /out && ls tests | sed "s/.conforma$//" | xargs -P 4 -I{} sh -c '/opt/conforma/bin/conforma build tests/{}.conforma -o /tmp/{} && /tmp/{} > /out/{}.txt' \
 && cat /out/*.txt

FROM scratch AS test
COPY --from=test-run /out/ /

# The judge: pw.x of Quantum ESPRESSO, from its source (Ubuntu's package stops at start with a buffer
# overflow, and is linked to the slow reference BLAS). One process, one thread: jobs run side by side.
FROM mirror.gcr.io/library/ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18 AS dft-build
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends gfortran gcc g++ cmake make git pkg-config \
      libopenblas-serial-dev libfftw3-dev libxc-dev \
 && rm -rf /var/lib/apt/lists/*
ADD --keep-git-dir=true https://gitlab.com/QEF/q-e.git#qe-7.4.1 /qe
RUN cmake -S /qe -B /build -DCMAKE_BUILD_TYPE=Release -DCMAKE_Fortran_FLAGS_RELEASE="-O3 -march=native -fallow-argument-mismatch" \
      -DQE_ENABLE_MPI=OFF -DQE_ENABLE_OPENMP=OFF -DQE_FFTW_VENDOR=FFTW3 -DQE_ENABLE_LIBXC=ON -DBLA_VENDOR=OpenBLAS > /configure.txt 2>&1 \
  || { tail -40 /configure.txt; exit 1; }
RUN cmake --build /build --target qe_pw_exe -j"$(nproc)" > /build.txt 2>&1 || { tail -40 /build.txt; exit 1; }

FROM mirror.gcr.io/library/ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18 AS dft
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends libgfortran5 libopenblas0-serial libfftw3-double3 libxc9 \
 && rm -rf /var/lib/apt/lists/*
# The GBRV pseudopotentials (Garrity, Bennett, Rabe and Vanderbilt), PBE, version 1.5.
ADD --checksum=sha256:4ebfeaa4c9d916c1ac2da6e89ec888fdffce096714f1956db01fea5ec9c9e4f0 https://www.physics.rutgers.edu/gbrv/all_pbe_UPF_v1.5.tar.gz /tmp/gbrv.tar.gz
RUN mkdir /pseudo && tar -xzf /tmp/gbrv.tar.gz -C /pseudo && rm /tmp/gbrv.tar.gz
COPY --from=dft-build /build/bin/pw.x /usr/local/bin/pw.x
