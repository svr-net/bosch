# The Emscripten version must be the one NativeAOT-LLVM is tested with
FROM emscripten/emsdk:3.1.56 AS build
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
FROM node:22-slim AS test
WORKDIR /app
COPY package.json ./
COPY js js
COPY test test
COPY --from=build /app/dist/MyLib.js /app/dist/MyLib.wasm dist/
RUN node test/test.mjs

FROM nginx:alpine AS examples
COPY --from=test /app/dist /app/js /usr/share/nginx/html/
COPY examples /usr/share/nginx/html/

FROM scratch
COPY --from=test /app/dist /app/js /
