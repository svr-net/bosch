# The library as WASM. The Emscripten version must be the one NativeAOT-LLVM is tested with
FROM emscripten/emsdk:3.1.56 AS wasm
COPY --from=mcr.microsoft.com/dotnet/sdk:10.0 /usr/share/dotnet /usr/share/dotnet
ENV PATH="/usr/share/dotnet:${PATH}" DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 DOTNET_NOLOGO=1
WORKDIR /app
COPY nuget.config ./
COPY src/MyLib.csproj src/
# Not "restore -r": that sets RuntimeIdentifiers, and the csproj conditions would not match
RUN dotnet restore src/MyLib.csproj -p:RuntimeIdentifier=browser-wasm
COPY src src
RUN dotnet publish src/MyLib.csproj -c Release -r browser-wasm --no-restore -o dist

# emsdk ships Node 16, which cannot load WASM exception handling
FROM node:22-slim AS js
WORKDIR /app
COPY package.json ./
COPY js js
COPY test/test.mjs test/
COPY --from=wasm /app/dist/MyLib.js /app/dist/MyLib.wasm dist/
RUN node test/test.mjs

# The library as native code, for the system it is built on
FROM mcr.microsoft.com/dotnet/sdk:10.0-aot AS native
WORKDIR /app
COPY nuget.config ./
COPY src src
RUN dotnet publish src/MyLib.csproj -c Release --use-current-runtime -o dist

FROM python:3.13-slim AS python
RUN pip install --no-cache-dir --root-user-action=ignore numpy
WORKDIR /app
COPY --from=native /app/dist/MyLib.so ./
COPY python ./
COPY test/test.py /test/
RUN PYTHONPATH=. python /test/test.py

FROM nginx:alpine AS examples
COPY --from=js /app/dist /app/js /usr/share/nginx/html/
COPY examples /usr/share/nginx/html/

FROM scratch
COPY --from=js /app/dist /app/js /js/
COPY --from=python /app/MyLib.so /app/bridge.py /python/
